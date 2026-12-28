import {
  AccountStatus,
  IdentityCheck,
  KycStatus,
  NotificationChannel,
  Prisma,
  PrismaClient,
} from '@prisma/client';
import { KycProvider } from '../../providers/kyc/kyc.provider';
import { recordAuditEvent } from '../../shared/audit';
import {
  BadRequestError,
  ConflictError,
  ForbiddenError,
  NotFoundError,
} from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import { SimulateKycResolutionInput, SubmitKycInput } from './kyc.schemas';

const KYC_DISCLAIMER =
  'Simulated verification only. Does not constitute real KYC/AML compliance or regulatory approval.';

function toCheckDto(check: IdentityCheck) {
  return {
    id: check.id,
    provider: check.provider,
    providerRef: check.providerRef,
    status: check.status,
    documentType: check.documentType,
    rejectionReason: check.rejectionReason,
    submittedAt: check.submittedAt,
    resolvedAt: check.resolvedAt,
    expiresAt: check.expiresAt,
    isSimulated: true,
  };
}

export class KycService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly kycProvider: KycProvider,
    private readonly simulationMode: boolean
  ) {}

  async getStatus(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        kycStatus: true,
        accountStatus: true,
      },
    });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    const latestCheck = await this.prisma.identityCheck.findFirst({
      where: { userId },
      orderBy: { submittedAt: 'desc' },
    });

    return {
      kycStatus: user.kycStatus,
      accountStatus: user.accountStatus,
      isSimulated: true,
      disclaimer: KYC_DISCLAIMER,
      latestCheck: latestCheck ? toCheckDto(latestCheck) : null,
    };
  }

  async listChecks(userId: string) {
    const checks = await this.prisma.identityCheck.findMany({
      where: { userId },
      orderBy: { submittedAt: 'desc' },
    });
    return {
      checks: checks.map(toCheckDto),
      isSimulated: true,
      disclaimer: KYC_DISCLAIMER,
    };
  }

  async submitCheck(userId: string, input: SubmitKycInput, meta: RequestMeta) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) {
      throw new NotFoundError('User not found');
    }
    if (user.accountStatus !== AccountStatus.ACTIVE) {
      throw new ForbiddenError(
        'Cannot submit identity verification while account is restricted or suspended.',
        'ACCOUNT_RESTRICTED'
      );
    }
    if (user.kycStatus === KycStatus.PENDING) {
      throw new ConflictError(
        'An identity verification check is already pending.',
        'KYC_ALREADY_PENDING'
      );
    }
    if (user.kycStatus === KycStatus.APPROVED) {
      throw new ConflictError(
        'Identity verification is already approved.',
        'KYC_ALREADY_APPROVED'
      );
    }

    const providerResult = await this.kycProvider.submitCheck({
      userId: user.id,
      firstName: user.firstName,
      lastName: user.lastName,
      countryIso: user.countryIso,
      documentType: input.documentType,
      documentNumber: input.documentNumber,
      scenario: input.scenario,
    });

    const now = new Date();
    const resolvedAt =
      providerResult.status === KycStatus.PENDING ? null : now;

    const check = await this.prisma.$transaction(async (tx) => {
      const created = await tx.identityCheck.create({
        data: {
          userId: user.id,
          provider: providerResult.provider,
          providerRef: providerResult.providerRef,
          status: providerResult.status,
          documentType: input.documentType,
          rejectionReason: providerResult.rejectionReason ?? null,
          metadata: providerResult.metadata as Prisma.InputJsonValue,
          submittedAt: now,
          resolvedAt,
          expiresAt: providerResult.expiresAt ?? null,
        },
      });

      await tx.user.update({
        where: { id: user.id },
        data: { kycStatus: providerResult.status },
      });

      await tx.notification.create({
        data: {
          userId: user.id,
          type: 'KYC_UPDATE',
          title: `Identity verification ${providerResult.status.toLowerCase().replace('_', ' ')}`,
          message:
            providerResult.status === KycStatus.APPROVED
              ? 'Your simulated identity verification is approved (Test Mode).'
              : providerResult.rejectionReason ??
                'Your simulated identity check has been submitted.',
          channel: NotificationChannel.IN_APP,
          metadata: { checkId: created.id, status: providerResult.status, simulated: true },
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: user.id,
        actorRole: user.role,
        action: 'KYC_SUBMITTED',
        targetType: 'IdentityCheck',
        targetId: created.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          provider: providerResult.provider,
          status: providerResult.status,
          simulated: true,
        },
      });

      return created;
    });

    return {
      kycStatus: check.status,
      check: toCheckDto(check),
      isSimulated: true,
      disclaimer: KYC_DISCLAIMER,
    };
  }

  async simulateResolution(
    userId: string,
    checkId: string,
    input: SimulateKycResolutionInput,
    meta: RequestMeta
  ) {
    if (!this.simulationMode) {
      throw new ForbiddenError('Simulation endpoints are disabled');
    }

    const existing = await this.prisma.identityCheck.findUnique({
      where: { id: checkId },
      include: { user: true },
    });
    if (!existing || existing.userId !== userId) {
      throw new NotFoundError('Identity check not found', 'KYC_CHECK_NOT_FOUND');
    }
    if (existing.status !== KycStatus.PENDING) {
      throw new BadRequestError(
        `Only PENDING checks can be resolved (current: ${existing.status})`,
        'INVALID_KYC_TRANSITION'
      );
    }

    const nextStatus = input.status as KycStatus;
    const now = new Date();
    const expiresAt =
      nextStatus === KycStatus.APPROVED
        ? new Date(now.getTime() + 365 * 24 * 60 * 60_000)
        : existing.expiresAt;

    const updated = await this.prisma.$transaction(async (tx) => {
      const check = await tx.identityCheck.update({
        where: { id: checkId },
        data: {
          status: nextStatus,
          rejectionReason:
            nextStatus === KycStatus.APPROVED
              ? null
              : input.reason ?? `Simulated status set to ${nextStatus}`,
          resolvedAt: now,
          expiresAt,
        },
      });

      await tx.user.update({
        where: { id: userId },
        data: { kycStatus: nextStatus },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        actorRole: existing.user.role,
        action: 'KYC_SIMULATED_RESOLUTION',
        targetType: 'IdentityCheck',
        targetId: check.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { status: nextStatus, simulated: true },
      });

      return check;
    });

    return {
      kycStatus: updated.status,
      check: toCheckDto(updated),
      isSimulated: true,
      disclaimer: KYC_DISCLAIMER,
    };
  }
}
