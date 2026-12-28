import { Prisma, PrismaClient, User } from '@prisma/client';
import { recordAuditEvent } from '../../shared/audit';
import { hashSecret, verifySecret } from '../../shared/crypto';
import {
  BadRequestError,
  ConflictError,
  NotFoundError,
  TooManyRequestsError,
  UnauthorizedError,
} from '../../shared/errors';
import { isWeakPin } from '../../shared/pin';
import { RequestMeta } from '../auth/auth.service';
import {
  ChangePasswordInput,
  SetPinInput,
  UpdateProfileInput,
  VerifyPinInput,
} from './users.schemas';

const MAX_PIN_ATTEMPTS = 5;
const PIN_LOCKOUT_MS = 30_000;
const MIN_AGE_YEARS = 18;

function isAtLeastAge(dob: Date, minYears: number, today = new Date()): boolean {
  let age = today.getUTCFullYear() - dob.getUTCFullYear();
  const monthDiff = today.getUTCMonth() - dob.getUTCMonth();
  if (monthDiff < 0 || (monthDiff === 0 && today.getUTCDate() < dob.getUTCDate())) {
    age--;
  }
  return age >= minYears;
}

export function toProfileDto(user: User) {
  return {
    id: user.id,
    email: user.email,
    phone: user.phone,
    firstName: user.firstName,
    lastName: user.lastName,
    dateOfBirth: user.dateOfBirth ? user.dateOfBirth.toISOString().slice(0, 10) : null,
    nationalityIso: user.nationalityIso,
    countryIso: user.countryIso,
    address: user.addressJson,
    gender: user.gender,
    detailsCompleted: user.detailsCompletedAt !== null,
    role: user.role,
    accountStatus: user.accountStatus,
    kycStatus: user.kycStatus,
    emailVerified: user.emailVerifiedAt !== null,
    pinConfigured: user.pinHash !== null,
    createdAt: user.createdAt,
    updatedAt: user.updatedAt,
  };
}

export class UsersService {
  constructor(private readonly prisma: PrismaClient) {}

  async getMe(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new NotFoundError('User not found');
    }
    return toProfileDto(user);
  }

  async updateMe(userId: string, input: UpdateProfileInput, meta: RequestMeta) {
    const current = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!current) {
      throw new NotFoundError('User not found');
    }

    let parsedDob: Date | undefined;
    if (input.dateOfBirth !== undefined) {
      parsedDob = new Date(`${input.dateOfBirth}T00:00:00.000Z`);
      if (Number.isNaN(parsedDob.getTime())) {
        throw new BadRequestError('Invalid date of birth', 'INVALID_DOB');
      }
      if (!isAtLeastAge(parsedDob, MIN_AGE_YEARS)) {
        throw new BadRequestError(
          `You must be ${MIN_AGE_YEARS} or older to use SendR.`,
          'UNDER_MINIMUM_AGE'
        );
      }
    }

    if (input.phone !== undefined && input.phone !== current.phone) {
      const existingPhone = await this.prisma.user.findUnique({
        where: { phone: input.phone },
        select: { id: true },
      });
      if (existingPhone) {
        throw new ConflictError('Phone number is already in use', 'PHONE_TAKEN');
      }
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const nextDob = parsedDob ?? current.dateOfBirth;
      const nextAddress =
        input.address !== undefined
          ? (input.address as Prisma.InputJsonValue)
          : current.addressJson ?? undefined;

      const shouldMarkComplete =
        input.markDetailsCompleted === true ||
        (nextDob !== null && nextAddress !== undefined && current.detailsCompletedAt === null);

      const user = await tx.user.update({
        where: { id: userId },
        data: {
          ...(input.firstName !== undefined ? { firstName: input.firstName } : {}),
          ...(input.lastName !== undefined ? { lastName: input.lastName } : {}),
          ...(input.phone !== undefined ? { phone: input.phone } : {}),
          ...(parsedDob !== undefined ? { dateOfBirth: parsedDob } : {}),
          ...(input.nationalityIso !== undefined
            ? { nationalityIso: input.nationalityIso }
            : {}),
          ...(input.countryIso !== undefined ? { countryIso: input.countryIso } : {}),
          ...(input.gender !== undefined ? { gender: input.gender } : {}),
          ...(input.address !== undefined
            ? { addressJson: input.address as Prisma.InputJsonValue }
            : {}),
          ...(shouldMarkComplete && current.detailsCompletedAt === null
            ? { detailsCompletedAt: new Date() }
            : {}),
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        actorRole: user.role,
        action: 'PROFILE_UPDATED',
        targetType: 'User',
        targetId: userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { updatedFields: Object.keys(input) },
      });

      return user;
    });

    return toProfileDto(updated);
  }

  async getSecurityOverview(userId: string, currentSessionId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    const [sessions, auditEvents] = await Promise.all([
      this.prisma.session.findMany({
        where: {
          userId,
          revokedAt: null,
          expiresAt: { gt: new Date() },
        },
        orderBy: { createdAt: 'desc' },
        select: {
          id: true,
          userAgent: true,
          ipAddress: true,
          createdAt: true,
          expiresAt: true,
        },
      }),
      this.prisma.auditEvent.findMany({
        where: { actorUserId: userId },
        orderBy: { createdAt: 'desc' },
        take: 20,
        select: {
          id: true,
          action: true,
          ipAddress: true,
          createdAt: true,
        },
      }),
    ]);

    return {
      emailVerified: user.emailVerifiedAt !== null,
      pinConfigured: user.pinHash !== null,
      pinLockedUntil:
        user.pinLockedUntil && user.pinLockedUntil > new Date()
          ? user.pinLockedUntil
          : null,
      activeSessions: sessions.map((s) => ({
        ...s,
        isCurrent: s.id === currentSessionId,
      })),
      recentSecurityEvents: auditEvents,
    };
  }

  async revokeSession(userId: string, targetSessionId: string, meta: RequestMeta) {
    const session = await this.prisma.session.findUnique({
      where: { id: targetSessionId },
    });

    if (!session || session.userId !== userId) {
      throw new NotFoundError('Session not found', 'SESSION_NOT_FOUND');
    }

    if (session.revokedAt === null) {
      await this.prisma.$transaction(async (tx) => {
        await tx.session.update({
          where: { id: targetSessionId },
          data: { revokedAt: new Date() },
        });
        await recordAuditEvent(tx, {
          actorUserId: userId,
          action: 'SESSION_REVOKED',
          targetType: 'Session',
          targetId: targetSessionId,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });
    }

    return { revoked: true, sessionId: targetSessionId };
  }

  async setPin(userId: string, input: SetPinInput, meta: RequestMeta) {
    if (isWeakPin(input.pin)) {
      throw new BadRequestError(
        "Choose a PIN that's harder to guess.",
        'WEAK_PIN'
      );
    }

    const pinHash = await hashSecret(input.pin);
    await this.prisma.$transaction(async (tx) => {
      await tx.user.update({
        where: { id: userId },
        data: {
          pinHash,
          pinFailedAttempts: 0,
          pinLockedUntil: null,
        },
      });
      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'PIN_CONFIGURED',
        targetType: 'User',
        targetId: userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { pinConfigured: true };
  }

  async verifyPin(userId: string, input: VerifyPinInput, meta: RequestMeta) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new NotFoundError('User not found');
    }
    if (!user.pinHash) {
      throw new BadRequestError('Transfer PIN has not been configured', 'PIN_NOT_SET');
    }

    const now = new Date();
    if (user.pinLockedUntil && user.pinLockedUntil > now) {
      throw new TooManyRequestsError(
        'PIN verification is temporarily locked. Try again later.',
        'PIN_LOCKED'
      );
    }

    const valid = await verifySecret(input.pin, user.pinHash);
    if (!valid) {
      const nextAttempts = user.pinFailedAttempts + 1;
      const shouldLock = nextAttempts >= MAX_PIN_ATTEMPTS;

      await this.prisma.$transaction(async (tx) => {
        await tx.user.update({
          where: { id: userId },
          data: {
            pinFailedAttempts: shouldLock ? 0 : nextAttempts,
            pinLockedUntil: shouldLock
              ? new Date(Date.now() + PIN_LOCKOUT_MS)
              : null,
          },
        });
        await recordAuditEvent(tx, {
          actorUserId: userId,
          action: shouldLock ? 'PIN_LOCKED' : 'PIN_VERIFY_FAILED',
          targetType: 'User',
          targetId: userId,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });

      if (shouldLock) {
        throw new TooManyRequestsError(
          'Too many failed PIN attempts. Try again in 30 seconds.',
          'PIN_LOCKED'
        );
      }

      throw new UnauthorizedError('Incorrect transfer PIN', 'INVALID_PIN');
    }

    if (user.pinFailedAttempts > 0 || user.pinLockedUntil !== null) {
      await this.prisma.user.update({
        where: { id: userId },
        data: { pinFailedAttempts: 0, pinLockedUntil: null },
      });
    }

    return { verified: true };
  }

  async changePassword(
    userId: string,
    currentSessionId: string,
    input: ChangePasswordInput,
    meta: RequestMeta
  ) {
    if (input.currentPassword === input.newPassword) {
      throw new BadRequestError(
        'New password must be different from your current password',
        'PASSWORD_UNCHANGED'
      );
    }

    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    const matches = await verifySecret(input.currentPassword, user.passwordHash);
    if (!matches) {
      throw new UnauthorizedError('Current password is incorrect', 'INVALID_CREDENTIALS');
    }

    const passwordHash = await hashSecret(input.newPassword);
    const now = new Date();

    await this.prisma.$transaction(async (tx) => {
      await tx.user.update({
        where: { id: userId },
        data: {
          passwordHash,
          failedLoginAttempts: 0,
          loginLockedUntil: null,
        },
      });
      // Revoke other sessions while keeping the caller's current session active.
      await tx.session.updateMany({
        where: { userId, id: { not: currentSessionId }, revokedAt: null },
        data: { revokedAt: now },
      });
      await recordAuditEvent(tx, {
        actorUserId: userId,
        actorRole: user.role,
        action: 'PASSWORD_CHANGED',
        targetType: 'User',
        targetId: userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { passwordChanged: true };
  }
}
