import {
  AccountStatus,
  ConsentType,
  PrismaClient,
  User,
  VerificationTokenType,
} from '@prisma/client';
import { Env } from '../../config/env';
import { recordAuditEvent } from '../../shared/audit';
import {
  generateSecureToken,
  hashSecret,
  sha256Hex,
  verifySecret,
} from '../../shared/crypto';
import {
  BadRequestError,
  ConflictError,
  ForbiddenError,
  TooManyRequestsError,
  UnauthorizedError,
} from '../../shared/errors';
import { parseDurationToMs, signAccessToken } from '../../shared/jwt';
import { Mailer } from '../../shared/mailer';
import {
  ForgotPasswordInput,
  LoginInput,
  LoginPinInput,
  LogoutInput,
  RefreshInput,
  RegisterInput,
  ResetPasswordInput,
  VerifyEmailInput,
} from './auth.schemas';

const MAX_LOGIN_ATTEMPTS = 5;
const LOGIN_LOCKOUT_MS = 5 * 60_000;
const EMAIL_VERIFY_TTL_MS = 24 * 60 * 60_000;
const PASSWORD_RESET_TTL_MS = 30 * 60_000;
const DUMMY_SCRYPT_HASH =
  'scrypt$00000000000000000000000000000000$' + '0'.repeat(128);

export interface RequestMeta {
  ipAddress?: string;
  userAgent?: string;
  requestId?: string;
}

export interface SafeUserSummary {
  id: string;
  email: string;
  phone: string | null;
  firstName: string;
  lastName: string;
  countryIso: string;
  role: string;
  accountStatus: string;
  kycStatus: string;
  emailVerified: boolean;
  pinConfigured: boolean;
  detailsCompleted: boolean;
  createdAt: Date;
}

export function toSafeUserSummary(user: User): SafeUserSummary {
  return {
    id: user.id,
    email: user.email,
    phone: user.phone,
    firstName: user.firstName,
    lastName: user.lastName,
    countryIso: user.countryIso,
    role: user.role,
    accountStatus: user.accountStatus,
    kycStatus: user.kycStatus,
    emailVerified: user.emailVerifiedAt !== null,
    pinConfigured: user.pinHash !== null,
    detailsCompleted: user.detailsCompletedAt !== null,
    createdAt: user.createdAt,
  };
}

export class AuthService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly env: Env,
    private readonly mailer: Mailer
  ) {}

  private async createSessionTokens(
    user: User,
    meta: RequestMeta
  ): Promise<{ accessToken: string; refreshToken: string; expiresIn: string }> {
    const refreshToken = generateSecureToken(48);
    const refreshTokenHash = sha256Hex(refreshToken);
    const expiresAt = new Date(
      Date.now() + parseDurationToMs(this.env.JWT_REFRESH_TTL)
    );

    const session = await this.prisma.session.create({
      data: {
        userId: user.id,
        refreshTokenHash,
        userAgent: meta.userAgent ?? null,
        ipAddress: meta.ipAddress ?? null,
        expiresAt,
      },
    });

    const accessToken = signAccessToken(
      {
        sub: user.id,
        sid: session.id,
        role: user.role,
        email: user.email,
      },
      this.env.JWT_ACCESS_SECRET,
      this.env.JWT_ACCESS_TTL
    );

    return {
      accessToken,
      refreshToken,
      expiresIn: this.env.JWT_ACCESS_TTL,
    };
  }

  async register(input: RegisterInput, meta: RequestMeta) {
    const email = input.email.toLowerCase();
    const existingEmail = await this.prisma.user.findUnique({
      where: { email },
      select: { id: true },
    });
    if (existingEmail) {
      throw new ConflictError('An account with this email already exists', 'EMAIL_TAKEN');
    }

    if (input.phone) {
      const existingPhone = await this.prisma.user.findUnique({
        where: { phone: input.phone },
        select: { id: true },
      });
      if (existingPhone) {
        throw new ConflictError(
          'An account with this phone number already exists',
          'PHONE_TAKEN'
        );
      }
    }

    const passwordHash = await hashSecret(input.password);
    const rawVerifyToken = generateSecureToken(32);
    const verifyTokenHash = sha256Hex(rawVerifyToken);

    const result = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          email,
          phone: input.phone ?? null,
          passwordHash,
          firstName: input.firstName,
          lastName: input.lastName,
          countryIso: input.countryIso,
        },
      });

      const consents: Array<{
        userId: string;
        type: ConsentType;
        version: string;
        ipAddress: string | null;
      }> = [
        {
          userId: user.id,
          type: ConsentType.TERMS,
          version: '2026-10',
          ipAddress: meta.ipAddress ?? null,
        },
        {
          userId: user.id,
          type: ConsentType.PRIVACY,
          version: '2026-10',
          ipAddress: meta.ipAddress ?? null,
        },
      ];
      if (input.acknowledgeSimulation) {
        consents.push({
          userId: user.id,
          type: ConsentType.SIMULATION_ACKNOWLEDGEMENT,
          version: 'pre-launch-sim',
          ipAddress: meta.ipAddress ?? null,
        });
      }

      await tx.consent.createMany({ data: consents });

      await tx.verificationToken.create({
        data: {
          userId: user.id,
          type: VerificationTokenType.EMAIL_VERIFY,
          tokenHash: verifyTokenHash,
          expiresAt: new Date(Date.now() + EMAIL_VERIFY_TTL_MS),
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: user.id,
        actorRole: user.role,
        action: 'USER_REGISTERED',
        targetType: 'User',
        targetId: user.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { countryIso: user.countryIso },
      });

      return user;
    });

    await this.mailer.sendMail({
      to: result.email,
      subject: 'Verify your SendR email (Test Mode)',
      text: `Welcome to SendR, ${result.firstName}.\n\nUse this verification token to verify your email: ${rawVerifyToken}\n\nNote: SendR is running in pre-launch simulation mode.`,
    });

    const tokens = await this.createSessionTokens(result, meta);
    return {
      user: toSafeUserSummary(result),
      ...tokens,
    };
  }

  async login(input: LoginInput, meta: RequestMeta) {
    const email = input.email.toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user) {
      // Perform dummy scrypt work to reduce user-enumeration timing signals.
      await verifySecret(input.password, DUMMY_SCRYPT_HASH);
      throw new UnauthorizedError('Invalid email or password', 'INVALID_CREDENTIALS');
    }

    if (user.accountStatus === AccountStatus.SUSPENDED) {
      throw new ForbiddenError('Account is suspended', 'ACCOUNT_SUSPENDED');
    }

    const now = new Date();
    if (user.loginLockedUntil && user.loginLockedUntil > now) {
      throw new TooManyRequestsError(
        'Too many failed login attempts. Please try again later.',
        'LOGIN_LOCKED'
      );
    }

    const passwordValid = await verifySecret(input.password, user.passwordHash);
    if (!passwordValid) {
      const nextAttempts = user.failedLoginAttempts + 1;
      const shouldLock = nextAttempts >= MAX_LOGIN_ATTEMPTS;

      await this.prisma.$transaction(async (tx) => {
        await tx.user.update({
          where: { id: user.id },
          data: {
            failedLoginAttempts: shouldLock ? 0 : nextAttempts,
            loginLockedUntil: shouldLock
              ? new Date(Date.now() + LOGIN_LOCKOUT_MS)
              : null,
          },
        });
        await recordAuditEvent(tx, {
          actorUserId: user.id,
          actorRole: user.role,
          action: shouldLock ? 'USER_LOGIN_LOCKED' : 'USER_LOGIN_FAILED',
          targetType: 'User',
          targetId: user.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });

      if (shouldLock) {
        throw new TooManyRequestsError(
          'Too many failed login attempts. Please try again later.',
          'LOGIN_LOCKED'
        );
      }
      throw new UnauthorizedError('Invalid email or password', 'INVALID_CREDENTIALS');
    }

    const updatedUser = await this.prisma.$transaction(async (tx) => {
      const cleanUser = await tx.user.update({
        where: { id: user.id },
        data: {
          failedLoginAttempts: 0,
          loginLockedUntil: null,
        },
      });
      await recordAuditEvent(tx, {
        actorUserId: user.id,
        actorRole: user.role,
        action: 'USER_LOGIN',
        targetType: 'User',
        targetId: user.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
      return cleanUser;
    });

    const tokens = await this.createSessionTokens(updatedUser, meta);
    return {
      user: toSafeUserSummary(updatedUser),
      ...tokens,
    };
  }

  async loginWithPin(input: LoginPinInput, meta: RequestMeta) {
    const email = input.email.toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });

    if (!user || !user.pinHash) {
      await verifySecret(input.pin, DUMMY_SCRYPT_HASH);
      throw new UnauthorizedError(
        'Invalid email or PIN, or PIN sign-in has not been set up.',
        'INVALID_CREDENTIALS'
      );
    }

    if (user.accountStatus === AccountStatus.SUSPENDED) {
      throw new ForbiddenError('Account is suspended', 'ACCOUNT_SUSPENDED');
    }

    const now = new Date();
    if (
      (user.pinLockedUntil && user.pinLockedUntil > now) ||
      (user.loginLockedUntil && user.loginLockedUntil > now)
    ) {
      throw new TooManyRequestsError(
        'Too many failed PIN attempts. Please try again later.',
        'PIN_LOCKED'
      );
    }

    const pinValid = await verifySecret(input.pin, user.pinHash);
    if (!pinValid) {
      const nextAttempts = user.pinFailedAttempts + 1;
      const shouldLock = nextAttempts >= MAX_LOGIN_ATTEMPTS;

      await this.prisma.$transaction(async (tx) => {
        await tx.user.update({
          where: { id: user.id },
          data: {
            pinFailedAttempts: shouldLock ? 0 : nextAttempts,
            pinLockedUntil: shouldLock
              ? new Date(Date.now() + LOGIN_LOCKOUT_MS)
              : null,
          },
        });
        await recordAuditEvent(tx, {
          actorUserId: user.id,
          actorRole: user.role,
          action: shouldLock ? 'USER_LOGIN_PIN_LOCKED' : 'USER_LOGIN_PIN_FAILED',
          targetType: 'User',
          targetId: user.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });

      if (shouldLock) {
        throw new TooManyRequestsError(
          'Too many failed PIN attempts. Please try again later.',
          'PIN_LOCKED'
        );
      }
      throw new UnauthorizedError('Invalid email or PIN', 'INVALID_CREDENTIALS');
    }

    const updatedUser = await this.prisma.$transaction(async (tx) => {
      const cleanUser = await tx.user.update({
        where: { id: user.id },
        data: {
          pinFailedAttempts: 0,
          pinLockedUntil: null,
          failedLoginAttempts: 0,
          loginLockedUntil: null,
        },
      });
      await recordAuditEvent(tx, {
        actorUserId: user.id,
        actorRole: user.role,
        action: 'USER_LOGIN_PIN',
        targetType: 'User',
        targetId: user.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
      return cleanUser;
    });

    const tokens = await this.createSessionTokens(updatedUser, meta);
    return {
      user: toSafeUserSummary(updatedUser),
      ...tokens,
    };
  }

  async refresh(input: RefreshInput, meta: RequestMeta) {
    const tokenHash = sha256Hex(input.refreshToken);
    const existingSession = await this.prisma.session.findUnique({
      where: { refreshTokenHash: tokenHash },
      include: { user: true },
    });

    if (!existingSession) {
      throw new UnauthorizedError('Invalid refresh token', 'INVALID_REFRESH_TOKEN');
    }

    // Reuse detection: if a previously rotated/revoked refresh token is replayed,
    // revoke all active sessions for this user immediately.
    if (existingSession.revokedAt !== null) {
      await this.prisma.$transaction(async (tx) => {
        await tx.session.updateMany({
          where: { userId: existingSession.userId, revokedAt: null },
          data: { revokedAt: new Date() },
        });
        await recordAuditEvent(tx, {
          actorUserId: existingSession.userId,
          actorRole: existingSession.user.role,
          action: 'SESSION_REUSE_DETECTED',
          targetType: 'Session',
          targetId: existingSession.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });
      throw new UnauthorizedError('Refresh token has been revoked', 'TOKEN_REUSE_DETECTED');
    }

    if (existingSession.expiresAt <= new Date()) {
      throw new UnauthorizedError('Refresh token has expired', 'REFRESH_EXPIRED');
    }

    if (existingSession.user.accountStatus === AccountStatus.SUSPENDED) {
      throw new ForbiddenError('Account is suspended', 'ACCOUNT_SUSPENDED');
    }

    const newRefreshToken = generateSecureToken(48);
    const newRefreshHash = sha256Hex(newRefreshToken);
    const newExpiresAt = new Date(
      Date.now() + parseDurationToMs(this.env.JWT_REFRESH_TTL)
    );

    const nextSession = await this.prisma.$transaction(async (tx) => {
      await tx.session.update({
        where: { id: existingSession.id },
        data: { revokedAt: new Date() },
      });

      return tx.session.create({
        data: {
          userId: existingSession.userId,
          refreshTokenHash: newRefreshHash,
          userAgent: meta.userAgent ?? existingSession.userAgent,
          ipAddress: meta.ipAddress ?? existingSession.ipAddress,
          expiresAt: newExpiresAt,
        },
      });
    });

    const accessToken = signAccessToken(
      {
        sub: existingSession.user.id,
        sid: nextSession.id,
        role: existingSession.user.role,
        email: existingSession.user.email,
      },
      this.env.JWT_ACCESS_SECRET,
      this.env.JWT_ACCESS_TTL
    );

    return {
      accessToken,
      refreshToken: newRefreshToken,
      expiresIn: this.env.JWT_ACCESS_TTL,
    };
  }

  async logout(
    userId: string,
    sessionId: string,
    input: LogoutInput,
    meta: RequestMeta
  ) {
    const now = new Date();
    await this.prisma.$transaction(async (tx) => {
      if (input.allDevices) {
        await tx.session.updateMany({
          where: { userId, revokedAt: null },
          data: { revokedAt: now },
        });
      } else {
        await tx.session.updateMany({
          where: { id: sessionId, userId, revokedAt: null },
          data: { revokedAt: now },
        });
      }
      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: input.allDevices ? 'USER_LOGOUT_ALL' : 'USER_LOGOUT',
        targetType: 'Session',
        targetId: sessionId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { loggedOut: true };
  }

  async verifyEmail(input: VerifyEmailInput, meta: RequestMeta) {
    const tokenHash = sha256Hex(input.token);
    const record = await this.prisma.verificationToken.findUnique({
      where: { tokenHash },
      include: { user: true },
    });

    if (
      !record ||
      record.type !== VerificationTokenType.EMAIL_VERIFY ||
      record.usedAt !== null ||
      record.expiresAt <= new Date()
    ) {
      throw new BadRequestError(
        'Invalid or expired email verification token',
        'INVALID_VERIFICATION_TOKEN'
      );
    }

    const now = new Date();
    await this.prisma.$transaction(async (tx) => {
      await tx.verificationToken.update({
        where: { id: record.id },
        data: { usedAt: now },
      });
      await tx.user.update({
        where: { id: record.userId },
        data: { emailVerifiedAt: record.user.emailVerifiedAt ?? now },
      });
      await recordAuditEvent(tx, {
        actorUserId: record.userId,
        actorRole: record.user.role,
        action: 'EMAIL_VERIFIED',
        targetType: 'User',
        targetId: record.userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { emailVerified: true };
  }

  async resendVerification(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new UnauthorizedError();
    }
    if (user.emailVerifiedAt !== null) {
      return { alreadyVerified: true };
    }

    const rawToken = generateSecureToken(32);
    const tokenHash = sha256Hex(rawToken);

    await this.prisma.$transaction(async (tx) => {
      await tx.verificationToken.updateMany({
        where: {
          userId: user.id,
          type: VerificationTokenType.EMAIL_VERIFY,
          usedAt: null,
        },
        data: { usedAt: new Date() },
      });
      await tx.verificationToken.create({
        data: {
          userId: user.id,
          type: VerificationTokenType.EMAIL_VERIFY,
          tokenHash,
          expiresAt: new Date(Date.now() + EMAIL_VERIFY_TTL_MS),
        },
      });
    });

    await this.mailer.sendMail({
      to: user.email,
      subject: 'Verify your SendR email (Test Mode)',
      text: `Use this verification token to verify your email: ${rawToken}`,
    });

    return { sent: true };
  }

  async forgotPassword(input: ForgotPasswordInput, meta: RequestMeta) {
    const email = input.email.toLowerCase();
    const user = await this.prisma.user.findUnique({ where: { email } });

    if (user && user.accountStatus !== AccountStatus.SUSPENDED) {
      const rawToken = generateSecureToken(32);
      const tokenHash = sha256Hex(rawToken);

      await this.prisma.$transaction(async (tx) => {
        await tx.verificationToken.updateMany({
          where: {
            userId: user.id,
            type: VerificationTokenType.PASSWORD_RESET,
            usedAt: null,
          },
          data: { usedAt: new Date() },
        });
        await tx.verificationToken.create({
          data: {
            userId: user.id,
            type: VerificationTokenType.PASSWORD_RESET,
            tokenHash,
            expiresAt: new Date(Date.now() + PASSWORD_RESET_TTL_MS),
          },
        });
        await recordAuditEvent(tx, {
          actorUserId: user.id,
          actorRole: user.role,
          action: 'PASSWORD_RESET_REQUESTED',
          targetType: 'User',
          targetId: user.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
      });

      await this.mailer.sendMail({
        to: user.email,
        subject: 'Reset your SendR password (Test Mode)',
        text: `Use this password reset token within 30 minutes: ${rawToken}`,
      });
    }

    return {
      message:
        'If an account exists for that email address, a password reset instruction has been sent.',
    };
  }

  async resetPassword(input: ResetPasswordInput, meta: RequestMeta) {
    const tokenHash = sha256Hex(input.token);
    const record = await this.prisma.verificationToken.findUnique({
      where: { tokenHash },
      include: { user: true },
    });

    if (
      !record ||
      record.type !== VerificationTokenType.PASSWORD_RESET ||
      record.usedAt !== null ||
      record.expiresAt <= new Date()
    ) {
      throw new BadRequestError(
        'Invalid or expired password reset token',
        'INVALID_RESET_TOKEN'
      );
    }

    const passwordHash = await hashSecret(input.newPassword);
    const now = new Date();

    await this.prisma.$transaction(async (tx) => {
      await tx.verificationToken.update({
        where: { id: record.id },
        data: { usedAt: now },
      });
      await tx.user.update({
        where: { id: record.userId },
        data: {
          passwordHash,
          failedLoginAttempts: 0,
          loginLockedUntil: null,
        },
      });
      // Invalidate all active sessions after a password reset.
      await tx.session.updateMany({
        where: { userId: record.userId, revokedAt: null },
        data: { revokedAt: now },
      });
      await recordAuditEvent(tx, {
        actorUserId: record.userId,
        actorRole: record.user.role,
        action: 'PASSWORD_RESET_COMPLETED',
        targetType: 'User',
        targetId: record.userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { passwordReset: true };
  }
}
