import { randomUUID } from 'node:crypto';
import { UserRole } from '@prisma/client';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import { LedgerService } from '../src/modules/ledger/ledger.service';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const ledgerService = new LedgerService();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'p7') {
  const email = `${prefix}+${randomUUID()}@sendr.test`;
  createdEmails.push(email);
  return email;
}

const env = parseEnv({
  NODE_ENV: 'test',
  PORT: '4000',
  SIMULATION_MODE: 'true',
  DATABASE_URL:
    process.env.DATABASE_URL ??
    'postgresql://sendr:sendr_local_dev@localhost:5433/sendr_dev?schema=public',
  JWT_ACCESS_SECRET: 'test_access_secret_that_is_at_least_32_chars',
  JWT_REFRESH_SECRET: 'test_refresh_secret_that_is_at_least_32_chars',
  JWT_ACCESS_TTL: '15m',
  JWT_REFRESH_TTL: '7d',
  WEBHOOK_SIGNING_SECRET: 'test_webhook_secret_1234',
  LOG_LEVEL: 'silent',
});

const app = createApp({
  env,
  logger: createLogger('silent'),
  prisma,
  mailer,
  checkDb: () => checkDatabaseConnection(prisma),
});

async function registerWithRole(role: UserRole) {
  const email = uniqueEmail(role.toLowerCase());
  const reg = await request(app).post('/api/v1/auth/register').send({
    firstName: role,
    lastName: 'User',
    email,
    password: 'StrongPassword123!',
    acceptTerms: true,
  });
  expect(reg.status).toBe(201);
  const userId = reg.body.data.user.id as string;

  if (role !== UserRole.CUSTOMER) {
    await prisma.user.update({ where: { id: userId }, data: { role } });
    const login = await request(app).post('/api/v1/auth/login').send({
      email,
      password: 'StrongPassword123!',
    });
    expect(login.status).toBe(200);
    return {
      userId,
      accessToken: login.body.data.accessToken as string,
    };
  }

  return {
    userId,
    accessToken: reg.body.data.accessToken as string,
  };
}

describe('Phase 7: Support & Administration API (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for Admin/Support integration tests.');
    }
  });

  afterAll(async () => {
    if (createdEmails.length > 0) {
      const users = await prisma.user.findMany({
        where: { email: { in: createdEmails } },
        select: { id: true },
      });
      const userIds = users.map((u) => u.id);
      if (userIds.length > 0) {
        const transfers = await prisma.transfer.findMany({
          where: { userId: { in: userIds } },
          select: { id: true },
        });
        const transferIds = transfers.map((t) => t.id);
        if (transferIds.length > 0) {
          await prisma.ledgerEntry.deleteMany({
            where: { transferId: { in: transferIds } },
          });
          await prisma.refund.deleteMany({
            where: { transferId: { in: transferIds } },
          });
          await prisma.riskCase.deleteMany({
            where: { transferId: { in: transferIds } },
          });
          await prisma.transfer.deleteMany({
            where: { id: { in: transferIds } },
          });
        }
        await prisma.beneficiary.deleteMany({ where: { userId: { in: userIds } } });
        await prisma.auditEvent.deleteMany({ where: { actorUserId: { in: userIds } } });
        await prisma.user.deleteMany({ where: { id: { in: userIds } } });
      }
    }
    await disconnectPrisma();
  });

  it('serves the internal Admin Ops console and blocks CUSTOMER role from all /admin endpoints', async () => {
    const customer = await registerWithRole(UserRole.CUSTOMER);

    const htmlRes = await request(app).get('/admin');
    expect(htmlRes.status).toBe(200);
    expect(htmlRes.text).toContain('SendR Operations');

    const jsRes = await request(app).get('/admin/admin.js');
    expect(jsRes.status).toBe(200);

    for (const path of [
      '/api/v1/admin/users',
      '/api/v1/admin/transfers',
      '/api/v1/admin/reviews',
      '/api/v1/admin/support',
      '/api/v1/admin/audit-events',
    ]) {
      const res = await request(app)
        .get(path)
        .set('Authorization', `Bearer ${customer.accessToken}`);
      expect(res.status).toBe(403);
      expect(res.body.error.code).toBe('FORBIDDEN_ROLE');
    }
  });

  it('manages support cases, manual review approvals/refunds, KYC decisions, account suspension, and audit logs', async () => {
    const customer = await registerWithRole(UserRole.CUSTOMER);
    const otherCustomer = await registerWithRole(UserRole.CUSTOMER);
    const compliance = await registerWithRole(UserRole.COMPLIANCE);
    const admin = await registerWithRole(UserRole.ADMIN);

    // 1. Customer submits PENDING KYC -> Compliance approves it via /admin/kyc/:checkId/decision
    const kycSubmit = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ documentType: 'passport', scenario: 'PENDING' });
    const checkId = kycSubmit.body.data.check.id as string;

    const kycQueue = await request(app)
      .get('/api/v1/admin/reviews')
      .set('Authorization', `Bearer ${compliance.accessToken}`);
    expect(kycQueue.status).toBe(200);
    expect(
      kycQueue.body.data.kycReviewQueue.some((k: { id: string }) => k.id === checkId)
    ).toBe(true);

    const kycDecide = await request(app)
      .post(`/api/v1/admin/kyc/${checkId}/decision`)
      .set('Authorization', `Bearer ${compliance.accessToken}`)
      .send({ decision: 'APPROVED' });
    expect(kycDecide.status).toBe(200);
    expect(kycDecide.body.data.status).toBe('APPROVED');

    // 2. Customer creates beneficiary and two transfers held for MANUAL_REVIEW
    const ben = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ bankCode: 'gtb', accountNumber: '0123456781' });
    const beneficiaryId = ben.body.data.id as string;

    const q1 = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_000 });
    const tx1Res = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({ quoteId: q1.body.data.id, beneficiaryId, purpose: 'REVIEW' });
    expect(tx1Res.body.data.status).toBe('MANUAL_REVIEW');

    const q2 = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 3_000 });
    const tx2Res = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({ quoteId: q2.body.data.id, beneficiaryId, purpose: 'REVIEW' });
    expect(tx2Res.body.data.status).toBe('MANUAL_REVIEW');

    const reviews = await request(app)
      .get('/api/v1/admin/reviews')
      .set('Authorization', `Bearer ${admin.accessToken}`);
    const rc1 = reviews.body.data.riskCases.find(
      (r: { transfer: { id: string } | null }) => r.transfer?.id === tx1Res.body.data.id
    );
    const rc2 = reviews.body.data.riskCases.find(
      (r: { transfer: { id: string } | null }) => r.transfer?.id === tx2Res.body.data.id
    );
    expect(rc1).toBeDefined();
    expect(rc2).toBeDefined();

    // Approve first manual review -> settles to PAID with balanced ledger
    const approveRes = await request(app)
      .post(`/api/v1/admin/reviews/${rc1.id}/resolve`)
      .set('Authorization', `Bearer ${compliance.accessToken}`)
      .send({ decision: 'APPROVE_SETTLEMENT', notes: 'Verified sender source' });
    expect(approveRes.status).toBe(200);
    expect(approveRes.body.data.transfer.status).toBe('PAID');

    // Reject & refund second manual review -> REFUNDED with balanced ledger
    const rejectRes = await request(app)
      .post(`/api/v1/admin/reviews/${rc2.id}/resolve`)
      .set('Authorization', `Bearer ${admin.accessToken}`)
      .send({ decision: 'REJECT_AND_REFUND', notes: 'High risk mismatch' });
    expect(rejectRes.status).toBe(200);
    expect(rejectRes.body.data.transfer.status).toBe('REFUNDED');

    const bal1 = await prisma.$transaction((tx) =>
      ledgerService.verifyTransferBalance(tx, tx1Res.body.data.id as string)
    );
    const bal2 = await prisma.$transaction((tx) =>
      ledgerService.verifyTransferBalance(tx, tx2Res.body.data.id as string)
    );
    expect(bal1.balanced).toBe(true);
    expect(bal2.balanced).toBe(true);

    // 3. Customer support case lifecycle & isolation
    const supportCreate = await request(app)
      .post('/api/v1/support')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({
        transferId: tx2Res.body.data.id,
        subject: 'Question about refunded transfer',
        message: 'When will the simulated refund show in my history?',
      });
    expect(supportCreate.status).toBe(201);
    const supportId = supportCreate.body.data.id as string;

    // Other customer cannot view it
    const otherSupport = await request(app)
      .get(`/api/v1/support/${supportId}`)
      .set('Authorization', `Bearer ${otherCustomer.accessToken}`);
    expect(otherSupport.status).toBe(404);

    // Admin views and resolves support case
    const adminSupportPatch = await request(app)
      .patch(`/api/v1/admin/support/${supportId}`)
      .set('Authorization', `Bearer ${admin.accessToken}`)
      .send({ status: 'RESOLVED', notes: 'Confirmed simulated refund completed.' });
    expect(adminSupportPatch.status).toBe(200);
    expect(adminSupportPatch.body.data.status).toBe('RESOLVED');

    // 4. COMPLIANCE cannot suspend users (ADMIN-only), ADMIN can suspend and revoke sessions
    const complianceSuspend = await request(app)
      .patch(`/api/v1/admin/users/${customer.userId}/status`)
      .set('Authorization', `Bearer ${compliance.accessToken}`)
      .send({ accountStatus: 'SUSPENDED', reason: 'Attempted unauthorized suspension' });
    expect(complianceSuspend.status).toBe(403);

    const adminSuspend = await request(app)
      .patch(`/api/v1/admin/users/${customer.userId}/status`)
      .set('Authorization', `Bearer ${admin.accessToken}`)
      .send({ accountStatus: 'SUSPENDED', reason: 'Compliance hold' });
    expect(adminSuspend.status).toBe(200);
    expect(adminSuspend.body.data.accountStatus).toBe('SUSPENDED');

    // Suspended customer's existing token is immediately rejected
    const suspendedMe = await request(app)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${customer.accessToken}`);
    expect([401, 403]).toContain(suspendedMe.status);

    // 5. Audit log contains recorded admin actions and user list hides secrets
    const auditRes = await request(app)
      .get('/api/v1/admin/audit-events?action=ADMIN_USER_STATUS_UPDATED')
      .set('Authorization', `Bearer ${admin.accessToken}`);
    expect(auditRes.status).toBe(200);
    expect(auditRes.body.data.length).toBeGreaterThanOrEqual(1);

    const usersRes = await request(app)
      .get('/api/v1/admin/users?limit=10')
      .set('Authorization', `Bearer ${admin.accessToken}`);
    expect(usersRes.status).toBe(200);
    expect(usersRes.body.data[0].passwordHash).toBeUndefined();
    expect(usersRes.body.data[0].pinHash).toBeUndefined();
  });
});
