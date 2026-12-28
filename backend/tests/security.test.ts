import { UserRole } from '@prisma/client';
import { describe, expect, it } from 'vitest';
import { requireRole } from '../src/middleware/auth';
import { hashSecret, sha256Hex, verifySecret } from '../src/shared/crypto';
import { ForbiddenError } from '../src/shared/errors';
import { parseDurationToMs, signAccessToken, verifyAccessToken } from '../src/shared/jwt';
import { isWeakPin } from '../src/shared/pin';

describe('Security primitives', () => {
  it('hashes and verifies secrets with random salts via scrypt', async () => {
    const hashA = await hashSecret('StrongPass!2026');
    const hashB = await hashSecret('StrongPass!2026');
    expect(hashA).not.toBe(hashB);
    expect(await verifySecret('StrongPass!2026', hashA)).toBe(true);
    expect(await verifySecret('WrongPass!2026', hashA)).toBe(false);
  });

  it('produces deterministic SHA-256 digests for tokens', () => {
    expect(sha256Hex('abc')).toBe(sha256Hex('abc'));
    expect(sha256Hex('abc')).not.toBe(sha256Hex('abcd'));
  });

  it('signs and verifies JWT access tokens', () => {
    const secret = 'test_access_secret_that_is_at_least_32_chars';
    const token = signAccessToken(
      { sub: 'user-1', sid: 'sess-1', role: UserRole.CUSTOMER, email: 'a@b.com' },
      secret,
      '15m'
    );
    const decoded = verifyAccessToken(token, secret);
    expect(decoded.sub).toBe('user-1');
    expect(decoded.sid).toBe('sess-1');
    expect(decoded.role).toBe(UserRole.CUSTOMER);
    expect(() => verifyAccessToken(token, 'wrong_secret_that_is_at_least_32_chars')).toThrow();
  });

  it('parses duration strings accurately', () => {
    expect(parseDurationToMs('15m')).toBe(900_000);
    expect(parseDurationToMs('7d')).toBe(7 * 86_400_000);
  });

  it('rejects weak 6-digit PINs and accepts strong ones', () => {
    expect(isWeakPin('000000')).toBe(true);
    expect(isWeakPin('123456')).toBe(true);
    expect(isWeakPin('654321')).toBe(true);
    expect(isWeakPin('121212')).toBe(true);
    expect(isWeakPin('482913')).toBe(false);
  });

  it('requireRole blocks unauthorized roles', () => {
    const guard = requireRole(UserRole.ADMIN);
    const errors: unknown[] = [];
    guard(
      { auth: { userId: '1', sessionId: 's', role: UserRole.CUSTOMER, email: 'u@x.com' } } as never,
      {} as never,
      (err?: unknown) => errors.push(err)
    );
    expect(errors[0]).toBeInstanceOf(ForbiddenError);
  });
});
