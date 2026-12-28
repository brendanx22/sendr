import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import {
  checkDatabaseConnection,
  disconnectPrisma,
  getPrisma,
} from '../src/config/prisma';
import { LedgerService } from '../src/modules/ledger/ledger.service';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const ledgerService = new LedgerService();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'fr') {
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

async function setupVerifiedCustomer() {
  const email = uniqueEmail('walletrec');
  const reg = await request(app).post('/api/v1/auth/register').send({
    firstName: 'Kemi',
    lastName: 'Adeyemi',
    email,
    password: 'StrongPassword123!',
    acceptTerms: true,
  });
  expect(reg.status).toBe(201);
  const accessToken = reg.body.data.accessToken as string;
  const userId = reg.body.data.user.id as string;

  const kyc = await request(app)
    .post('/api/v1/kyc/checks')
    .set('Authorization', `Bearer ${accessToken}`)
    .send({
      documentType: 'passport',
      scenario: 'APPROVE',
    });
  expect(kyc.status).toBe(201);

  const ben = await request(app)
    .post('/api/v1/beneficiaries')
    .set('Authorization', `Bearer ${accessToken}`)
    .send({
      fullName: 'Chinedu Okafor',
      bankCode: 'gtb',
      accountNumber: '0123456781',
      relationship: 'Family',
    });
  expect(ben.status).toBe(201);

  return {
    userId,
    accessToken,
    beneficiaryId: ben.body.data.id as string,
  };
}

describe('Funding Sources, Simulated Wallet & Recurring Transfers (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for funding/recurring tests.');
    }
    await prisma.$transaction(async (tx) => {
      await ledgerService.ensureSystemAccounts(tx);
    });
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
          await prisma.transfer.deleteMany({
            where: { id: { in: transferIds } },
          });
        }
        await prisma.recurringTransfer.deleteMany({
          where: { userId: { in: userIds } },
        });
        await prisma.fundingSource.deleteMany({
          where: { userId: { in: userIds } },
        });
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

  it('supports UK GBP bank & card funding sources CRUD and default switching', async () => {
    const { accessToken } = await setupVerifiedCustomer();

    const bankRes = await request(app)
      .post('/api/v1/funding-sources')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        type: 'BANK_ACCOUNT',
        label: 'Monzo Current',
        institution: 'Monzo Bank',
        currency: 'GBP',
        sortCode: '04-00-04',
        accountNumber: '12345678',
      });
    expect(bankRes.status).toBe(201);
    expect(bankRes.body.data.lastFour).toBe('5678');
    expect(bankRes.body.data.sortCodeMasked).toBe('••-••-04');
    expect(bankRes.body.data.isDefault).toBe(true);
    expect(bankRes.body.data.isSimulated).toBe(true);

    const cardRes = await request(app)
      .post('/api/v1/funding-sources')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        type: 'CARD',
        label: 'Barclays Debit',
        institution: 'Visa Debit',
        currency: 'GBP',
        lastFour: '4242',
        expiryMonth: 8,
        expiryYear: 2029,
      });
    expect(cardRes.status).toBe(201);
    expect(cardRes.body.data.isDefault).toBe(false);

    const setDefaultRes = await request(app)
      .patch(`/api/v1/funding-sources/${cardRes.body.data.id}/default`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(setDefaultRes.status).toBe(200);
    expect(setDefaultRes.body.data.isDefault).toBe(true);

    const listRes = await request(app)
      .get('/api/v1/funding-sources')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(listRes.status).toBe(200);
    expect(listRes.body.data.items).toHaveLength(2);
    expect(listRes.body.data.items[0].id).toBe(cardRes.body.data.id);

    const deleteRes = await request(app)
      .delete(`/api/v1/funding-sources/${cardRes.body.data.id}`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(deleteRes.status).toBe(200);

    const afterDelete = await request(app)
      .get('/api/v1/funding-sources')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(afterDelete.body.data.items).toHaveLength(1);
    expect(afterDelete.body.data.items[0].isDefault).toBe(true);
  });

  it('tracks simulated GBP wallet balance, top-up, atomic transfer debit, and 422 on insufficient funds', async () => {
    const { accessToken, beneficiaryId } = await setupVerifiedCustomer();

    const bal1 = await request(app)
      .get('/api/v1/wallet/balance')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(bal1.status).toBe(200);
    expect(bal1.body.data.isSimulated).toBe(true);
    const initialMinor = bal1.body.data.balances[0].balanceMinor as number;
    expect(initialMinor).toBe(1250558);

    const topUp = await request(app)
      .post('/api/v1/wallet/top-up')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ currency: 'GBP', amountMinor: 5000 });
    expect(topUp.status).toBe(200);
    expect(topUp.body.data.balances[0].balanceMinor).toBe(initialMinor + 5000);

    const quoteRes = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        sourceCurrency: 'GBP',
        destinationCurrency: 'NGN',
        sendAmountMinor: 10000,
      });
    expect(quoteRes.status).toBe(201);
    const quoteId = quoteRes.body.data.id as string;
    const totalToPayMinor = quoteRes.body.data.totalToPayMinor as number;

    const transferRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', `wallet-tx-${randomUUID()}`)
      .send({
        quoteId,
        beneficiaryId,
        paymentMethod: 'SIMULATED_WALLET',
        purpose: 'Family support',
      });
    expect(transferRes.status).toBe(201);
    expect(transferRes.body.data.status).toBe('PAID');

    const bal2 = await request(app)
      .get('/api/v1/wallet/balance')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(bal2.body.data.balances[0].balanceMinor).toBe(
      initialMinor + 5000 - totalToPayMinor
    );

    // Force user balance to 100 pence and verify 422 INSUFFICIENT_BALANCE
    const userMe = await request(app)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`);
    await prisma.user.update({
      where: { id: userMe.body.data.id as string },
      data: { simulatedBalanceMinor: 100n },
    });

    const q2 = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        sourceCurrency: 'GBP',
        destinationCurrency: 'NGN',
        sendAmountMinor: 5000,
      });
    expect(q2.status).toBe(201);

    const failTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', `wallet-fail-${randomUUID()}`)
      .send({
        quoteId: q2.body.data.id,
        beneficiaryId,
        paymentMethod: 'SIMULATED_WALLET',
        purpose: 'Family support',
      });
    expect(failTx.status).toBe(422);
    expect(failTx.body.error.code).toBe('INSUFFICIENT_BALANCE');
  });

  it('supports recurring transfers CRUD, corridor validation, and execution-time rate policy', async () => {
    const { accessToken, beneficiaryId } = await setupVerifiedCustomer();
    const otherCustomer = await setupVerifiedCustomer();

    const badAmount = await request(app)
      .post('/api/v1/recurring')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        beneficiaryId,
        sourceCurrency: 'GBP',
        destinationCurrency: 'NGN',
        sendAmountMinor: 50, // below £1.00 corridor min
        frequency: 'MONTHLY',
        nextRunAt: new Date(Date.now() + 86_400_000).toISOString(),
      });
    expect(badAmount.status).toBe(422);

    const created = await request(app)
      .post('/api/v1/recurring')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        beneficiaryId,
        sourceCurrency: 'GBP',
        destinationCurrency: 'NGN',
        sendAmountMinor: 25000,
        frequency: 'MONTHLY',
        nextRunAt: new Date(Date.now() + 86_400_000).toISOString(),
        purpose: 'Monthly upkeep',
      });
    expect(created.status).toBe(201);
    expect(created.body.data.sendAmountMinor).toBe(25000);
    expect(created.body.data.ratePolicy).toBe('LOCKED_AT_EXECUTION_ONLY');
    expect(created.body.data.isSimulated).toBe(true);

    const recurringId = created.body.data.id as string;

    // Cross-user update must return 404
    const crossUserPatch = await request(app)
      .patch(`/api/v1/recurring/${recurringId}`)
      .set('Authorization', `Bearer ${otherCustomer.accessToken}`)
      .send({ isActive: false });
    expect(crossUserPatch.status).toBe(404);

    const patched = await request(app)
      .patch(`/api/v1/recurring/${recurringId}`)
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        sendAmountMinor: 30000,
        frequency: 'WEEKLY',
        isActive: false,
      });
    expect(patched.status).toBe(200);
    expect(patched.body.data.sendAmountMinor).toBe(30000);
    expect(patched.body.data.frequency).toBe('WEEKLY');
    expect(patched.body.data.isActive).toBe(false);

    const list = await request(app)
      .get('/api/v1/recurring')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(list.status).toBe(200);
    expect(list.body.data.items).toHaveLength(1);

    const del = await request(app)
      .delete(`/api/v1/recurring/${recurringId}`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(del.status).toBe(200);

    const afterDel = await request(app)
      .get('/api/v1/recurring')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(afterDel.body.data.items).toHaveLength(0);
  });
});
