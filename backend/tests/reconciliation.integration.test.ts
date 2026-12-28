import { randomUUID } from 'node:crypto';
import { LedgerDirection, UserRole } from '@prisma/client';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import {
  LEDGER_ACCOUNT_CODES,
} from '../src/modules/ledger/ledger.service';
import { ReconciliationService } from '../src/modules/ledger/reconciliation.service';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'rec') {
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

describe('Phase 8: Ledger Reconciliation & RBAC (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for Reconciliation tests.');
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

  it('reconciles balanced transfers and detects unbalanced ledger discrepancies', async () => {
    // Create customer & admin
    const custEmail = uniqueEmail('cust');
    const custReg = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Reconcile',
      lastName: 'Customer',
      email: custEmail,
      password: 'StrongPassword123!',
      acceptTerms: true,
    });
    const custToken = custReg.body.data.accessToken as string;

    await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${custToken}`)
      .send({ documentType: 'passport', scenario: 'APPROVE' });

    const ben = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${custToken}`)
      .send({ bankCode: 'gtb', accountNumber: '0123456781' });

    const quote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${custToken}`)
      .send({ sendAmountMinor: 5_000 });

    const txRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${custToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: quote.body.data.id,
        beneficiaryId: ben.body.data.id,
        purpose: 'Family support',
      });
    expect(txRes.status).toBe(201);
    const transferId = txRes.body.data.id as string;

    // Customer cannot access reconciliation endpoint
    const custRec = await request(app)
      .get('/api/v1/admin/reconciliation')
      .set('Authorization', `Bearer ${custToken}`);
    expect(custRec.status).toBe(403);

    // Promote an admin
    const adminEmail = uniqueEmail('admin');
    const adminReg = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Reconcile',
      lastName: 'Admin',
      email: adminEmail,
      password: 'StrongPassword123!',
      acceptTerms: true,
    });
    await prisma.user.update({
      where: { id: adminReg.body.data.user.id },
      data: { role: UserRole.ADMIN },
    });
    const adminLogin = await request(app).post('/api/v1/auth/login').send({
      email: adminEmail,
      password: 'StrongPassword123!',
    });
    const adminToken = adminLogin.body.data.accessToken as string;

    const cleanReport = await request(app)
      .get('/api/v1/admin/reconciliation')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(cleanReport.status).toBe(200);
    expect(cleanReport.body.data.globalBalanced).toBe(true);
    expect(cleanReport.body.data.discrepancies).toEqual([]);

    // Inject a one-sided ledger discrepancy to verify detector catches it
    const clearingAccount = await prisma.ledgerAccount.findUniqueOrThrow({
      where: { code: LEDGER_ACCOUNT_CODES.SIM_FUNDING_CLEARING_GBP },
    });
    const badEntry = await prisma.ledgerEntry.create({
      data: {
        transferId,
        accountId: clearingAccount.id,
        direction: LedgerDirection.DEBIT,
        amountMinor: 100n,
        currency: 'GBP',
        description: 'Injected test imbalance',
        idempotencyKey: `imbalance:${randomUUID()}`,
      },
    });

    try {
      const reconService = new ReconciliationService(prisma, true);
      const brokenReport = await reconService.runReconciliation();
      expect(brokenReport.globalBalanced).toBe(false);
      expect(
        brokenReport.discrepancies.some((d) => d.transferId === transferId)
      ).toBe(true);
    } finally {
      await prisma.ledgerEntry.delete({ where: { id: badEntry.id } });
    }
  });
});
