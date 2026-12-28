import { randomUUID } from 'node:crypto';
import { AccountStatus } from '@prisma/client';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import { createRequireApprovedKyc } from '../src/middleware/accountRestrictions';
import { ForbiddenError } from '../src/shared/errors';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'p4') {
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

async function registerTestUser(firstName = 'Amara', lastName = 'Okafor') {
  const email = uniqueEmail('kycben');
  const res = await request(app).post('/api/v1/auth/register').send({
    firstName,
    lastName,
    email,
    password: 'StrongPassword123!',
    acceptTerms: true,
  });
  expect(res.status).toBe(201);
  return {
    userId: res.body.data.user.id as string,
    accessToken: res.body.data.accessToken as string,
  };
}

describe('Phase 4: KYC & Beneficiaries API (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for Phase 4 tests.');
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
        await prisma.auditEvent.deleteMany({
          where: { actorUserId: { in: userIds } },
        });
        await prisma.user.deleteMany({
          where: { id: { in: userIds } },
        });
      }
    }
    await disconnectPrisma();
  });

  it('supports all 6 KYC statuses and enforces simulation disclaimer', async () => {
    const { userId, accessToken } = await registerTestUser('Bola', 'Tester');

    // 1. NOT_STARTED initially
    const initial = await request(app)
      .get('/api/v1/kyc/status')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(initial.status).toBe(200);
    expect(initial.body.data.kycStatus).toBe('NOT_STARTED');
    expect(initial.body.data.isSimulated).toBe(true);
    expect(initial.body.data.disclaimer).toMatch(/Simulated verification/i);

    // requireApprovedKyc blocks before approval
    const kycGuard = createRequireApprovedKyc(prisma);
    const guardErrors: unknown[] = [];
    await kycGuard(
      { auth: { userId, sessionId: 's', role: 'CUSTOMER', email: 'x@y.com' } } as never,
      {} as never,
      (err?: unknown) => guardErrors.push(err)
    );
    expect(guardErrors[0]).toBeInstanceOf(ForbiddenError);

    // 2. REJECTED
    const rejected = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'passport', scenario: 'REJECT' });
    expect(rejected.status).toBe(201);
    expect(rejected.body.data.kycStatus).toBe('REJECTED');

    // 3. REQUIRES_REVIEW
    const review = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'driving_licence', scenario: 'REQUIRES_REVIEW' });
    expect(review.status).toBe(201);
    expect(review.body.data.kycStatus).toBe('REQUIRES_REVIEW');

    // 4. EXPIRED
    const expired = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'national_id', scenario: 'EXPIRED' });
    expect(expired.status).toBe(201);
    expect(expired.body.data.kycStatus).toBe('EXPIRED');

    // 5. PENDING -> blocks duplicate submission while pending -> resolve to APPROVED
    const pending = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'passport', scenario: 'PENDING' });
    expect(pending.status).toBe(201);
    expect(pending.body.data.kycStatus).toBe('PENDING');
    const pendingCheckId = pending.body.data.check.id as string;

    const dupWhilePending = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'passport', scenario: 'APPROVE' });
    expect(dupWhilePending.status).toBe(409);
    expect(dupWhilePending.body.error.code).toBe('KYC_ALREADY_PENDING');

    const resolved = await request(app)
      .post(`/api/v1/kyc/checks/${pendingCheckId}/simulate-resolve`)
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ status: 'APPROVED' });
    expect(resolved.status).toBe(200);
    expect(resolved.body.data.kycStatus).toBe('APPROVED');

    // History lists all 4 submitted checks
    const history = await request(app)
      .get('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(history.status).toBe(200);
    expect(history.body.data.checks).toHaveLength(4);

    // Guard now passes
    const passErrors: unknown[] = [];
    await kycGuard(
      { auth: { userId, sessionId: 's', role: 'CUSTOMER', email: 'x@y.com' } } as never,
      {} as never,
      (err?: unknown) => passErrors.push(err)
    );
    expect(passErrors[0]).toBeUndefined();
  });

  it('validates Nigerian NUBANs, manages beneficiary CRUD, and enforces ownership & restrictions', async () => {
    const userA = await registerTestUser('Chidi', 'Nwosu');
    const userB = await registerTestUser('Sadiq', 'Bello');

    // List NG banks
    const banksRes = await request(app)
      .get('/api/v1/beneficiaries/banks?country=NG')
      .set('Authorization', `Bearer ${userA.accessToken}`);
    expect(banksRes.status).toBe(200);
    expect(banksRes.body.data.banks.length).toBeGreaterThanOrEqual(6);

    // Resolve valid NUBAN
    const resolveOk = await request(app)
      .post('/api/v1/beneficiaries/resolve-account')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ bankCode: 'gtb', accountNumber: '0123456781' });
    expect(resolveOk.status).toBe(200);
    expect(resolveOk.body.data.bankName).toBe('GTBank');
    expect(resolveOk.body.data.verified).toBe(true);

    // All-zero NUBAN -> 404 ACCOUNT_NOT_FOUND
    const resolveMissing = await request(app)
      .post('/api/v1/beneficiaries/resolve-account')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ bankCode: 'gtb', accountNumber: '0000000000' });
    expect(resolveMissing.status).toBe(404);
    expect(resolveMissing.body.error.code).toBe('ACCOUNT_NOT_FOUND');

    // Invalid NUBAN length -> 400 VALIDATION_ERROR
    const badNuban = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ bankCode: 'gtb', accountNumber: '12345' });
    expect(badNuban.status).toBe(400);
    expect(badNuban.body.error.code).toBe('VALIDATION_ERROR');

    // Unsupported bank code -> 400 INVALID_BANK_CODE
    const badBank = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ bankCode: 'unknown_bank', accountNumber: '0123456781' });
    expect(badBank.status).toBe(400);
    expect(badBank.body.error.code).toBe('INVALID_BANK_CODE');

    // Create beneficiary
    const createRes = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({
        bankCode: 'gtb',
        accountNumber: '0123456781',
        relationship: 'Family',
        isFavourite: true,
      });
    expect(createRes.status).toBe(201);
    const beneficiaryId = createRes.body.data.id as string;
    expect(createRes.body.data.maskedAccount).toBe('•••• 6781');
    expect(createRes.body.data.isFavourite).toBe(true);

    // Duplicate beneficiary -> 409
    const dupRes = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({
        bankCode: 'gtb',
        accountNumber: '0123456781',
      });
    expect(dupRes.status).toBe(409);
    expect(dupRes.body.error.code).toBe('BENEFICIARY_ALREADY_EXISTS');

    // Ownership isolation: userB cannot read/update/delete userA's beneficiary
    const bGet = await request(app)
      .get(`/api/v1/beneficiaries/${beneficiaryId}`)
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bGet.status).toBe(404);

    const bPatch = await request(app)
      .patch(`/api/v1/beneficiaries/${beneficiaryId}`)
      .set('Authorization', `Bearer ${userB.accessToken}`)
      .send({ isFavourite: false });
    expect(bPatch.status).toBe(404);

    // Update permitted fields as owner
    const patchRes = await request(app)
      .patch(`/api/v1/beneficiaries/${beneficiaryId}`)
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ relationship: 'Friend', isFavourite: false });
    expect(patchRes.status).toBe(200);
    expect(patchRes.body.data.relationship).toBe('Friend');
    expect(patchRes.body.data.isFavourite).toBe(false);

    // Account restriction blocks restricted customer from creating beneficiaries
    await prisma.user.update({
      where: { id: userA.userId },
      data: { accountStatus: AccountStatus.RESTRICTED },
    });
    const restrictedCreate = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ bankCode: 'zenith', accountNumber: '9876543210' });
    expect(restrictedCreate.status).toBe(403);
    expect(restrictedCreate.body.error.code).toBe('ACCOUNT_RESTRICTED');

    // Restore ACTIVE and soft-delete beneficiary
    await prisma.user.update({
      where: { id: userA.userId },
      data: { accountStatus: AccountStatus.ACTIVE },
    });
    const delRes = await request(app)
      .delete(`/api/v1/beneficiaries/${beneficiaryId}`)
      .set('Authorization', `Bearer ${userA.accessToken}`);
    expect(delRes.status).toBe(200);
    expect(delRes.body.data.deleted).toBe(true);

    // List is now empty, while DB row remains soft-deleted
    const listAfter = await request(app)
      .get('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${userA.accessToken}`);
    expect(listAfter.status).toBe(200);
    expect(listAfter.body.data).toHaveLength(0);

    const dbRow = await prisma.beneficiary.findUnique({ where: { id: beneficiaryId } });
    expect(dbRow).not.toBeNull();
    expect(dbRow!.deletedAt).not.toBeNull();
  });
});
