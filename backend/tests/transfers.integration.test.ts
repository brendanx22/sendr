import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import { LedgerService } from '../src/modules/ledger/ledger.service';
import { signWebhookPayload } from '../src/modules/webhooks/webhooks.service';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const ledgerService = new LedgerService();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'tx') {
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

async function setupVerifiedCustomer(options?: { approveKyc?: boolean; setPin?: boolean }) {
  const email = uniqueEmail();
  const reg = await request(app).post('/api/v1/auth/register').send({
    firstName: 'Folake',
    lastName: 'Adeyemi',
    email,
    password: 'StrongPassword123!',
    acceptTerms: true,
  });
  expect(reg.status).toBe(201);
  const accessToken = reg.body.data.accessToken as string;
  const userId = reg.body.data.user.id as string;

  if (options?.approveKyc !== false) {
    const kyc = await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ documentType: 'passport', scenario: 'APPROVE' });
    expect(kyc.status).toBe(201);
  }

  if (options?.setPin) {
    const pin = await request(app)
      .post('/api/v1/me/pin')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '482913' });
    expect(pin.status).toBe(200);
  }

  const ben = await request(app)
    .post('/api/v1/beneficiaries')
    .set('Authorization', `Bearer ${accessToken}`)
    .send({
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

describe('Phase 6: Transfers, Ledger & Webhooks (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for Transfer integration tests.');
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

  it('completes happy-path simulated transfer, prevents duplicate idempotency, creates receipt & balanced ledger', async () => {
    const { accessToken, beneficiaryId } = await setupVerifiedCustomer({ setPin: true });

    const quoteRes = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ sendAmountMinor: 5_000 });
    expect(quoteRes.status).toBe(201);
    const quoteId = quoteRes.body.data.id as string;

    const idemKey = `idem-${randomUUID()}`;

    // Wrong PIN fails without burning quote
    const wrongPinRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', idemKey)
      .send({
        quoteId,
        beneficiaryId,
        purpose: 'Family support',
        pin: '999999',
      });
    expect(wrongPinRes.status).toBe(401);

    // Correct PIN executes simulated transfer to PAID
    const txRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', idemKey)
      .send({
        quoteId,
        beneficiaryId,
        purpose: 'Family support',
        pin: '482913',
      });
    expect(txRes.status).toBe(201);
    const transfer = txRes.body.data;
    expect(transfer.status).toBe('PAID');
    expect(transfer.isSimulated).toBe(true);
    expect(transfer.sendAmountMinor).toBe(5_000);
    expect(transfer.feeMinor).toBe(174);
    expect(transfer.totalToPayMinor).toBe(5_174);
    expect(transfer.expectedPayoutMinor).toBe(9_526_250);
    expect(transfer.transitions.map((t: { toStatus: string }) => t.toStatus)).toEqual([
      'DRAFT',
      'QUOTED',
      'AWAITING_FUNDING',
      'FUNDING_PENDING',
      'FUNDED',
      'COMPLIANCE_REVIEW',
      'SETTLEMENT_PENDING',
      'PAYOUT_PENDING',
      'PAID',
    ]);

    // Duplicate retry with same idempotencyKey returns 200 and same transfer ID
    const replayRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', idemKey)
      .send({
        quoteId,
        beneficiaryId,
        purpose: 'Family support',
        pin: '482913',
      });
    expect(replayRes.status).toBe(200);
    expect(replayRes.body.data.id).toBe(transfer.id);

    // Different idempotencyKey reusing the already-consumed quote fails
    const reuseQuoteRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId,
        beneficiaryId,
        purpose: 'Family support',
        pin: '482913',
      });
    expect(reuseQuoteRes.status).toBe(422);
    expect(reuseQuoteRes.body.error.code).toBe('QUOTE_ALREADY_USED');

    // Receipt check
    const receiptRes = await request(app)
      .get(`/api/v1/transfers/${transfer.id}/receipt`)
      .set('Authorization', `Bearer ${accessToken}`);
    expect(receiptRes.status).toBe(200);
    expect(receiptRes.body.data.simulationNotice).toMatch(/SIMULATED TEST RECEIPT/);
    expect(receiptRes.body.data.amounts.expectedPayoutMinor).toBe(9_526_250);

    // Notification stored
    const notifRes = await request(app)
      .get('/api/v1/notifications')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(notifRes.status).toBe(200);
    expect(
      notifRes.body.data.some((n: { type: string }) => n.type === 'TRANSFER_PAID')
    ).toBe(true);

    // Double-entry ledger balanced for GBP and NGN
    const balanceCheck = await prisma.$transaction((tx) =>
      ledgerService.verifyTransferBalance(tx, transfer.id as string)
    );
    expect(balanceCheck.balanced).toBe(true);
    expect(balanceCheck.totalsByCurrency.GBP.debits).toBe(10_174n);
    expect(balanceCheck.totalsByCurrency.GBP.credits).toBe(10_174n);
    expect(balanceCheck.totalsByCurrency.NGN.debits).toBe(9_526_250n);
    expect(balanceCheck.totalsByCurrency.NGN.credits).toBe(9_526_250n);
  });

  it('blocks unapproved KYC, expired quotes, card declines, and holds MANUAL_REVIEW', async () => {
    // 1. Unapproved KYC blocked
    const unverified = await setupVerifiedCustomer({ approveKyc: false });
    const unverifiedQuote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${unverified.accessToken}`)
      .send({ sendAmountMinor: 5_000 });
    const blockedTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${unverified.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: unverifiedQuote.body.data.id,
        beneficiaryId: unverified.beneficiaryId,
        purpose: 'Family support',
      });
    expect(blockedTx.status).toBe(403);
    expect(blockedTx.body.error.code).toBe('KYC_REQUIRED');

    // 2. Expired quote rejected
    const customer = await setupVerifiedCustomer();
    const expiredQuote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_000 });
    await prisma.quote.update({
      where: { id: expiredQuote.body.data.id },
      data: { expiresAt: new Date(Date.now() - 5_000) },
    });
    const expiredTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: expiredQuote.body.data.id,
        beneficiaryId: customer.beneficiaryId,
        purpose: 'Family support',
      });
    expect(expiredTx.status).toBe(422);
    expect(expiredTx.body.error.code).toBe('QUOTE_EXPIRED');

    // 3. Card decline when totalToPayMinor ends in 13 (5039 + 174 = 5213)
    const declineQuote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_039 });
    expect(declineQuote.body.data.totalToPayMinor).toBe(5_213);
    const declinedTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: declineQuote.body.data.id,
        beneficiaryId: customer.beneficiaryId,
        purpose: 'Family support',
      });
    expect(declinedTx.status).toBe(201);
    expect(declinedTx.body.data.status).toBe('REJECTED');
    expect(declinedTx.body.data.fundingAttempts[0].status).toBe('FAILED');

    // 4. Compliance manual review halt (purpose = 'REVIEW')
    const reviewQuote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_000 });
    const reviewTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: reviewQuote.body.data.id,
        beneficiaryId: customer.beneficiaryId,
        purpose: 'REVIEW',
      });
    expect(reviewTx.status).toBe(201);
    expect(reviewTx.body.data.status).toBe('MANUAL_REVIEW');
    expect(reviewTx.body.data.payoutInstructions).toHaveLength(0);
  });

  it('triggers automatic refund & balanced reversal ledger when payout fails', async () => {
    const customer = await setupVerifiedCustomer();
    // Account ending in 9999 resolves to "Test Fail Recipient" -> triggers payout failure
    const failBen = await request(app)
      .post('/api/v1/beneficiaries')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ bankCode: 'zenith', accountNumber: '0123459999' });
    expect(failBen.status).toBe(201);
    expect(failBen.body.data.fullName).toContain('Fail');

    const quote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_000 });

    const txRes = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: quote.body.data.id,
        beneficiaryId: failBen.body.data.id,
        purpose: 'Family support',
      });
    expect(txRes.status).toBe(201);
    const transfer = txRes.body.data;
    expect(transfer.status).toBe('REFUNDED');
    expect(transfer.refunds).toHaveLength(1);
    expect(transfer.refunds[0].amountMinor).toBe(5_174);

    const balanceCheck = await prisma.$transaction((tx) =>
      ledgerService.verifyTransferBalance(tx, transfer.id as string)
    );
    expect(balanceCheck.balanced).toBe(true);
    expect(balanceCheck.totalsByCurrency.GBP.debits).toBe(10_348n);
    expect(balanceCheck.totalsByCurrency.GBP.credits).toBe(10_348n);
  });

  it('processes ASYNC transfers via signed webhooks and detects duplicate/invalid webhooks', async () => {
    const customer = await setupVerifiedCustomer();
    const quote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .send({ sendAmountMinor: 5_000 });

    const asyncTx = await request(app)
      .post('/api/v1/transfers')
      .set('Authorization', `Bearer ${customer.accessToken}`)
      .set('Idempotency-Key', `idem-${randomUUID()}`)
      .send({
        quoteId: quote.body.data.id,
        beneficiaryId: customer.beneficiaryId,
        purpose: 'Education',
        executionMode: 'ASYNC',
      });
    expect(asyncTx.status).toBe(201);
    expect(asyncTx.body.data.status).toBe('FUNDING_PENDING');
    const transferId = asyncTx.body.data.id as string;
    const fundingRef = asyncTx.body.data.fundingAttempts[0].providerRef as string;

    // 1. Invalid webhook signature rejected
    const badWebhook = await request(app)
      .post('/api/v1/webhooks/mock_payment')
      .set('X-Sendr-Timestamp', String(Math.floor(Date.now() / 1000)))
      .set('X-Sendr-Signature', '0'.repeat(64))
      .send({
        eventId: `evt_bad_${randomUUID()}`,
        eventType: 'funding.succeeded',
        providerRef: fundingRef,
      });
    expect(badWebhook.status).toBe(401);
    expect(badWebhook.body.error.code).toBe('INVALID_WEBHOOK_SIGNATURE');

    // 2. Signed funding.succeeded webhook advances to PAYOUT_PENDING
    const payEventBody = JSON.stringify({
      eventId: `evt_pay_${randomUUID()}`,
      eventType: 'funding.succeeded',
      providerRef: fundingRef,
    });
    const ts1 = Math.floor(Date.now() / 1000);
    const sig1 = signWebhookPayload(payEventBody, ts1, env.WEBHOOK_SIGNING_SECRET);

    const payHookRes = await request(app)
      .post('/api/v1/webhooks/mock_payment')
      .set('Content-Type', 'application/json')
      .set('X-Sendr-Timestamp', String(ts1))
      .set('X-Sendr-Signature', sig1)
      .send(payEventBody);
    expect(payHookRes.status).toBe(200);
    expect(payHookRes.body.data.processed).toBe(true);

    const midGet = await request(app)
      .get(`/api/v1/transfers/${transferId}`)
      .set('Authorization', `Bearer ${customer.accessToken}`);
    expect(midGet.body.data.status).toBe('PAYOUT_PENDING');
    const payoutRef = midGet.body.data.payoutInstructions[0].providerRef as string;

    // 3. Duplicate delivery of the exact same funding webhook is safely ignored
    const dupHookRes = await request(app)
      .post('/api/v1/webhooks/mock_payment')
      .set('Content-Type', 'application/json')
      .set('X-Sendr-Timestamp', String(ts1))
      .set('X-Sendr-Signature', sig1)
      .send(payEventBody);
    expect(dupHookRes.status).toBe(200);
    expect(dupHookRes.body.data.duplicate).toBe(true);
    expect(dupHookRes.body.data.processed).toBe(false);

    // 4. Signed payout.succeeded webhook completes transfer to PAID
    const payoutEventBody = JSON.stringify({
      eventId: `evt_payout_${randomUUID()}`,
      eventType: 'payout.succeeded',
      providerRef: payoutRef,
    });
    const ts2 = Math.floor(Date.now() / 1000);
    const sig2 = signWebhookPayload(payoutEventBody, ts2, env.WEBHOOK_SIGNING_SECRET);

    const payoutHookRes = await request(app)
      .post('/api/v1/webhooks/mock_payout')
      .set('Content-Type', 'application/json')
      .set('X-Sendr-Timestamp', String(ts2))
      .set('X-Sendr-Signature', sig2)
      .send(payoutEventBody);
    expect(payoutHookRes.status).toBe(200);
    expect(payoutHookRes.body.data.processed).toBe(true);

    const finalGet = await request(app)
      .get(`/api/v1/transfers/${transferId}`)
      .set('Authorization', `Bearer ${customer.accessToken}`);
    expect(finalGet.body.data.status).toBe('PAID');
  });
});
