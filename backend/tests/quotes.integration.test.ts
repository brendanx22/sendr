import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import { assertQuoteUsable } from '../src/modules/quotes/quotes.service';
import { UnprocessableEntityError } from '../src/shared/errors';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'quote') {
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

async function registerUser() {
  const email = uniqueEmail();
  const res = await request(app).post('/api/v1/auth/register').send({
    firstName: 'Ngozi',
    lastName: 'Eze',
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

describe('Phase 5: Quote Engine API (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const ready = await checkDatabaseConnection(prisma);
    if (!ready) {
      throw new Error('PostgreSQL is not reachable for Quote integration tests.');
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

  it('returns simulated rate/limits, creates minor-unit quote, enforces expiry and ownership', async () => {
    const userA = await registerUser();
    const userB = await registerUser();

    // 1. Get rate & limits (basic tier before KYC = £1,000 daily)
    const rateRes = await request(app)
      .get('/api/v1/quotes/rate')
      .set('Authorization', `Bearer ${userA.accessToken}`);
    expect(rateRes.status).toBe(200);
    expect(rateRes.body.data.isSimulated).toBe(true);
    expect(rateRes.body.data.disclaimer).toMatch(/Simulated mock/i);
    expect(rateRes.body.data.limits.dailyLimitMinor).toBe(100_000);
    expect(rateRes.body.data.limits.dailyRemainingMinor).toBe(100_000);

    // 2. Reject below minimum (£0.50 = 50 pence)
    const belowMin = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ sendAmountMinor: 50 });
    expect(belowMin.status).toBe(422);
    expect(belowMin.body.error.code).toBe('BELOW_MINIMUM_SEND');

    // 3. Reject above daily limit for basic KYC (£1,500 = 150,000 pence)
    const aboveDaily = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ sendAmountMinor: 150_000 });
    expect(aboveDaily.status).toBe(422);
    expect(aboveDaily.body.error.code).toBe('DAILY_LIMIT_EXCEEDED');

    // 4. Reject non-integer minor units
    const floatInput = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ sendAmountMinor: 50.25 });
    expect(floatInput.status).toBe(400);

    // 5. Create valid £50.00 (5,000 pence) quote
    const quoteRes = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ sendAmountMinor: 5_000, sourceCurrency: 'GBP', destinationCurrency: 'NGN' });
    expect(quoteRes.status).toBe(201);
    const quote = quoteRes.body.data;
    expect(quote.reference).toMatch(/^QT-[A-F0-9]{8}$/);
    expect(quote.sendAmountMinor).toBe(5_000);
    expect(quote.feeMinor).toBe(174); // £0.99 + 1.49% of £50 (75p)
    expect(quote.totalToPayMinor).toBe(5_174);
    expect(quote.receiveAmountMinor).toBe(9_526_250); // ₦95,262.50 at 1905.25
    expect(quote.isSimulated).toBe(true);
    expect(quote.isExpired).toBe(false);
    expect(quote.remainingSeconds).toBeGreaterThan(500);

    // 6. Cross-user isolation
    const bGet = await request(app)
      .get(`/api/v1/quotes/${quote.id}`)
      .set('Authorization', `Bearer ${userB.accessToken}`);
    expect(bGet.status).toBe(404);

    // 7. Expiry detection & assertQuoteUsable enforcement
    await prisma.quote.update({
      where: { id: quote.id },
      data: { expiresAt: new Date(Date.now() - 1000) },
    });
    const expiredGet = await request(app)
      .get(`/api/v1/quotes/${quote.id}`)
      .set('Authorization', `Bearer ${userA.accessToken}`);
    expect(expiredGet.status).toBe(200);
    expect(expiredGet.body.data.isExpired).toBe(true);
    expect(expiredGet.body.data.remainingSeconds).toBe(0);

    const dbQuote = await prisma.quote.findUnique({ where: { id: quote.id } });
    expect(() => assertQuoteUsable(dbQuote, userA.userId)).toThrowError(
      UnprocessableEntityError
    );

    // 8. Approving KYC raises daily limit to £10,000 (1,000,000 pence)
    await request(app)
      .post('/api/v1/kyc/checks')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ documentType: 'passport', scenario: 'APPROVE' });

    const approvedQuote = await request(app)
      .post('/api/v1/quotes')
      .set('Authorization', `Bearer ${userA.accessToken}`)
      .send({ sendAmountMinor: 150_000 });
    expect(approvedQuote.status).toBe(201);
    expect(approvedQuote.body.data.feeMinor).toBe(1_999); // capped at £19.99
  });
});
