import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from '../src/config/prisma';
import { InMemoryMailer } from '../src/shared/mailer';

const prisma = getPrisma();
const mailer = new InMemoryMailer();
const createdEmails: string[] = [];

function uniqueEmail(prefix = 'user') {
  const email = `${prefix}+${randomUUID()}@sendr.test`;
  createdEmails.push(email);
  return email;
}

function extractTokenFromMail(text: string): string {
  const match = /: ([A-Za-z0-9_-]{20,})/.exec(text);
  if (!match) {
    throw new Error(`Could not extract token from mail text: ${text}`);
  }
  return match[1];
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

describe('Auth & Users API (PostgreSQL integration)', () => {
  beforeAll(async () => {
    const dbReady = await checkDatabaseConnection(prisma);
    if (!dbReady) {
      throw new Error('PostgreSQL is not reachable for integration tests.');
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

  it('registers, verifies email, reads/updates profile, sets & verifies PIN, and logs out', async () => {
    const email = uniqueEmail('happy');
    const regRes = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Adaeze',
      lastName: 'Nwosu',
      email,
      phone: `+44 7700-${Math.floor(100000 + Math.random() * 899999)}`,
      password: 'StrongPassword123!',
      countryIso: 'gb',
      acceptTerms: true,
    });

    expect(regRes.status).toBe(201);
    expect(regRes.body.data.user.email).toBe(email);
    expect(regRes.body.data.user.emailVerified).toBe(false);
    expect(regRes.body.data.user.passwordHash).toBeUndefined();
    const accessToken = regRes.body.data.accessToken as string;

    // Verification email captured
    const verifyMail = [...mailer.sent].reverse().find((m) => m.to === email);
    expect(verifyMail).toBeDefined();
    const verifyToken = extractTokenFromMail(verifyMail!.text);

    // Verify email
    const verifyRes = await request(app)
      .post('/api/v1/auth/verify-email')
      .send({ token: verifyToken });
    expect(verifyRes.status).toBe(200);
    expect(verifyRes.body.data.emailVerified).toBe(true);

    // Reject duplicate registration
    const dupRes = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Adaeze',
      lastName: 'Nwosu',
      email,
      password: 'StrongPassword123!',
      acceptTerms: true,
    });
    expect(dupRes.status).toBe(409);
    expect(dupRes.body.error.code).toBe('EMAIL_TAKEN');

    // Update profile (reject under-18 first)
    const underageRes = await request(app)
      .patch('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ dateOfBirth: '2015-01-01' });
    expect(underageRes.status).toBe(400);
    expect(underageRes.body.error.code).toBe('UNDER_MINIMUM_AGE');

    const updateRes = await request(app)
      .patch('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        dateOfBirth: '1994-06-15',
        nationalityIso: 'NG',
        gender: 'female',
        address: {
          line1: '10 Downing Street',
          city: 'London',
          postalCode: 'SW1A 2AA',
        },
      });
    expect(updateRes.status).toBe(200);
    expect(updateRes.body.data.emailVerified).toBe(true);
    expect(updateRes.body.data.detailsCompleted).toBe(true);

    // Reject weak PIN, accept strong PIN, verify PIN
    const weakPinRes = await request(app)
      .post('/api/v1/me/pin')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '123456' });
    expect(weakPinRes.status).toBe(400);
    expect(weakPinRes.body.error.code).toBe('WEAK_PIN');

    const setPinRes = await request(app)
      .post('/api/v1/me/pin')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '482913' });
    expect(setPinRes.status).toBe(200);
    expect(setPinRes.body.data.pinConfigured).toBe(true);

    const verifyPinRes = await request(app)
      .post('/api/v1/me/pin/verify')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '482913' });
    expect(verifyPinRes.status).toBe(200);
    expect(verifyPinRes.body.data.verified).toBe(true);

    // Security overview shows active session and audit trail
    const secRes = await request(app)
      .get('/api/v1/me/security')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(secRes.status).toBe(200);
    expect(secRes.body.data.activeSessions.length).toBeGreaterThanOrEqual(1);
    expect(secRes.body.data.pinConfigured).toBe(true);

    // Logout immediately invalidates access token
    const logoutRes = await request(app)
      .post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({});
    expect(logoutRes.status).toBe(200);

    const afterLogoutMe = await request(app)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`);
    expect(afterLogoutMe.status).toBe(401);

    // Log back in using email + configured 6-digit PIN
    const badPinLogin = await request(app)
      .post('/api/v1/auth/login-pin')
      .send({ email, pin: '999999' });
    expect(badPinLogin.status).toBe(401);

    const pinLoginRes = await request(app)
      .post('/api/v1/auth/login-pin')
      .send({ email, pin: '482913' });
    expect(pinLoginRes.status).toBe(200);
    expect(pinLoginRes.body.data.user.email).toBe(email);
    expect(pinLoginRes.body.data.accessToken).toBeTruthy();
  });

  it('rotates refresh tokens and revokes all sessions on refresh token reuse', async () => {
    const email = uniqueEmail('refresh');
    const regRes = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Tunde',
      lastName: 'Bello',
      email,
      password: 'StrongPassword123!',
      acceptTerms: true,
    });
    const refresh1 = regRes.body.data.refreshToken as string;

    const rotRes = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: refresh1 });
    expect(rotRes.status).toBe(200);
    const access2 = rotRes.body.data.accessToken as string;
    const refresh2 = rotRes.body.data.refreshToken as string;
    expect(refresh2).not.toBe(refresh1);

    // Replay old refresh1 -> triggers reuse detection and kills access2/refresh2
    const reuseRes = await request(app)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: refresh1 });
    expect(reuseRes.status).toBe(401);
    expect(reuseRes.body.error.code).toBe('TOKEN_REUSE_DETECTED');

    const meAfterReuse = await request(app)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${access2}`);
    expect(meAfterReuse.status).toBe(401);
  });

  it('locks login after 5 wrong password attempts and locks PIN after 5 wrong PINs', async () => {
    const email = uniqueEmail('lockout');
    const regRes = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Kemi',
      lastName: 'Adeyemi',
      email,
      password: 'CorrectPassword123!',
      acceptTerms: true,
    });
    const accessToken = regRes.body.data.accessToken as string;

    await request(app)
      .post('/api/v1/me/pin')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '739104' });

    for (let i = 0; i < 4; i++) {
      const badPin = await request(app)
        .post('/api/v1/me/pin/verify')
        .set('Authorization', `Bearer ${accessToken}`)
        .send({ pin: '111112' });
      expect(badPin.status).toBe(401);
    }
    const lockedPin = await request(app)
      .post('/api/v1/me/pin/verify')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ pin: '111112' });
    expect(lockedPin.status).toBe(429);
    expect(lockedPin.body.error.code).toBe('PIN_LOCKED');

    for (let i = 0; i < 4; i++) {
      const badLogin = await request(app)
        .post('/api/v1/auth/login')
        .send({ email, password: 'WrongPassword!' });
      expect(badLogin.status).toBe(401);
    }
    const lockedLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email, password: 'WrongPassword!' });
    expect(lockedLogin.status).toBe(429);
    expect(lockedLogin.body.error.code).toBe('LOGIN_LOCKED');

    // Even correct password is blocked while locked
    const correctWhileLocked = await request(app)
      .post('/api/v1/auth/login')
      .send({ email, password: 'CorrectPassword123!' });
    expect(correctWhileLocked.status).toBe(429);
  });

  it('supports non-enumerating forgot-password and password reset invalidating sessions', async () => {
    const email = uniqueEmail('reset');
    const regRes = await request(app).post('/api/v1/auth/register').send({
      firstName: 'Chidi',
      lastName: 'Eze',
      email,
      password: 'OldPassword123!',
      acceptTerms: true,
    });
    const oldAccess = regRes.body.data.accessToken as string;

    const unknownForgot = await request(app)
      .post('/api/v1/auth/forgot-password')
      .send({ email: 'nobody@sendr.test' });
    expect(unknownForgot.status).toBe(200);

    const forgotRes = await request(app)
      .post('/api/v1/auth/forgot-password')
      .send({ email });
    expect(forgotRes.status).toBe(200);

    const resetMail = [...mailer.sent]
      .reverse()
      .find((m) => m.to === email && m.subject.includes('Reset'));
    expect(resetMail).toBeDefined();
    const resetToken = extractTokenFromMail(resetMail!.text);

    const resetRes = await request(app)
      .post('/api/v1/auth/reset-password')
      .send({ token: resetToken, newPassword: 'NewStrongPassword456!' });
    expect(resetRes.status).toBe(200);

    // Old session revoked
    const oldSessionRes = await request(app)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${oldAccess}`);
    expect(oldSessionRes.status).toBe(401);

    // Login succeeds with new password
    const newLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email, password: 'NewStrongPassword456!' });
    expect(newLogin.status).toBe(200);

    // Signed-in password change rejects wrong current password and succeeds with valid one
    const freshAccess = newLogin.body.data.accessToken as string;
    const badChange = await request(app)
      .post('/api/v1/me/change-password')
      .set('Authorization', `Bearer ${freshAccess}`)
      .send({ currentPassword: 'WrongPassword!', newPassword: 'ChangedPassword789!' });
    expect(badChange.status).toBe(401);

    const goodChange = await request(app)
      .post('/api/v1/me/change-password')
      .set('Authorization', `Bearer ${freshAccess}`)
      .send({
        currentPassword: 'NewStrongPassword456!',
        newPassword: 'ChangedPassword789!',
      });
    expect(goodChange.status).toBe(200);
    expect(goodChange.body.data.passwordChanged).toBe(true);

    const changedLogin = await request(app)
      .post('/api/v1/auth/login')
      .send({ email, password: 'ChangedPassword789!' });
    expect(changedLogin.status).toBe(200);
  });
});
