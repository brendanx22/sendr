import {
  AccountStatus,
  CaseStatus,
  KycStatus,
  NotificationChannel,
  PrismaClient,
  TransferStatus,
  UserRole,
} from '@prisma/client';
import { recordAuditEvent } from '../../shared/audit';
import {
  BadRequestError,
  NotFoundError,
  UnprocessableEntityError,
} from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import { toSafeUserSummary } from '../auth/auth.service';
import { TransfersService } from '../transfers/transfers.service';

function toSafeInt(value: bigint): number {
  const num = Number(value);
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Integer minor unit overflow: ${value.toString()}`);
  }
  return num;
}

export class AdminService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly transfersService: TransfersService
  ) {}

  async listUsers(filters: {
    accountStatus?: AccountStatus;
    kycStatus?: KycStatus;
    search?: string;
    limit: number;
  }) {
    const users = await this.prisma.user.findMany({
      where: {
        ...(filters.accountStatus ? { accountStatus: filters.accountStatus } : {}),
        ...(filters.kycStatus ? { kycStatus: filters.kycStatus } : {}),
        ...(filters.search
          ? {
              OR: [
                { email: { contains: filters.search, mode: 'insensitive' } },
                { firstName: { contains: filters.search, mode: 'insensitive' } },
                { lastName: { contains: filters.search, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: filters.limit,
    });

    return users.map(toSafeUserSummary);
  }

  async updateUserStatus(
    adminUserId: string,
    adminRole: UserRole,
    targetUserId: string,
    accountStatus: AccountStatus,
    reason: string,
    meta: RequestMeta
  ) {
    if (adminUserId === targetUserId && accountStatus !== AccountStatus.ACTIVE) {
      throw new BadRequestError(
        'Administrators cannot restrict or suspend their own account.',
        'SELF_MODIFICATION_BLOCKED'
      );
    }

    const target = await this.prisma.user.findUnique({ where: { id: targetUserId } });
    if (!target) {
      throw new NotFoundError('User not found', 'USER_NOT_FOUND');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.update({
        where: { id: targetUserId },
        data: { accountStatus },
      });

      if (accountStatus === AccountStatus.SUSPENDED) {
        await tx.session.updateMany({
          where: { userId: targetUserId, revokedAt: null },
          data: { revokedAt: new Date() },
        });
      }

      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        actorRole: adminRole,
        action: 'ADMIN_USER_STATUS_UPDATED',
        targetType: 'User',
        targetId: targetUserId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          previousStatus: target.accountStatus,
          newStatus: accountStatus,
          reason,
        },
      });

      return user;
    });

    return toSafeUserSummary(updated);
  }

  async listTransfers(filters: {
    status?: TransferStatus;
    userId?: string;
    reference?: string;
    limit: number;
  }) {
    const items = await this.prisma.transfer.findMany({
      where: {
        ...(filters.status ? { status: filters.status } : {}),
        ...(filters.userId ? { userId: filters.userId } : {}),
        ...(filters.reference
          ? { reference: { contains: filters.reference, mode: 'insensitive' } }
          : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: filters.limit,
      include: {
        user: { select: { id: true, email: true, firstName: true, lastName: true } },
        beneficiary: { select: { id: true, fullName: true, bankName: true } },
      },
    });

    return items.map((t) => ({
      id: t.id,
      reference: t.reference,
      status: t.status,
      sourceCurrency: t.sourceCurrency,
      destinationCurrency: t.destinationCurrency,
      sendAmountMinor: toSafeInt(t.sendAmountMinor),
      feeMinor: toSafeInt(t.feeMinor),
      totalToPayMinor: toSafeInt(t.totalToPayMinor),
      expectedPayoutMinor: toSafeInt(t.expectedPayoutMinor),
      purpose: t.purpose,
      failureReason: t.failureReason,
      isSimulated: t.isSimulated,
      customer: t.user,
      beneficiary: t.beneficiary,
      createdAt: t.createdAt,
      completedAt: t.completedAt,
    }));
  }

  async getReviewQueues() {
    const [riskCases, kycChecks, exceptionTransfers] = await Promise.all([
      this.prisma.riskCase.findMany({
        where: { status: { in: [CaseStatus.OPEN, CaseStatus.IN_REVIEW] } },
        orderBy: { createdAt: 'asc' },
        include: {
          user: { select: { id: true, email: true, firstName: true, lastName: true } },
          transfer: {
            select: {
              id: true,
              reference: true,
              status: true,
              sendAmountMinor: true,
              sourceCurrency: true,
              purpose: true,
            },
          },
        },
      }),
      this.prisma.identityCheck.findMany({
        where: { status: { in: [KycStatus.PENDING, KycStatus.REQUIRES_REVIEW] } },
        orderBy: { submittedAt: 'asc' },
        include: {
          user: {
            select: {
              id: true,
              email: true,
              firstName: true,
              lastName: true,
              kycStatus: true,
            },
          },
        },
      }),
      this.prisma.transfer.findMany({
        where: {
          status: {
            in: [TransferStatus.MANUAL_REVIEW, TransferStatus.PAYOUT_FAILED],
          },
        },
        orderBy: { updatedAt: 'desc' },
        include: {
          user: { select: { id: true, email: true } },
        },
      }),
    ]);

    return {
      riskCases: riskCases.map((rc) => ({
        id: rc.id,
        reason: rc.reason,
        status: rc.status,
        user: rc.user,
        transfer: rc.transfer
          ? {
              ...rc.transfer,
              sendAmountMinor: toSafeInt(rc.transfer.sendAmountMinor),
            }
          : null,
        createdAt: rc.createdAt,
      })),
      kycReviewQueue: kycChecks,
      exceptionTransfers: exceptionTransfers.map((t) => ({
        id: t.id,
        reference: t.reference,
        status: t.status,
        sendAmountMinor: toSafeInt(t.sendAmountMinor),
        sourceCurrency: t.sourceCurrency,
        failureReason: t.failureReason,
        user: t.user,
        updatedAt: t.updatedAt,
      })),
    };
  }

  async resolveRiskCase(
    adminUserId: string,
    adminRole: UserRole,
    riskCaseId: string,
    decision: 'APPROVE_SETTLEMENT' | 'REJECT_AND_REFUND',
    notes: string,
    meta: RequestMeta
  ) {
    const riskCase = await this.prisma.riskCase.findUnique({
      where: { id: riskCaseId },
    });
    if (!riskCase) {
      throw new NotFoundError('Risk case not found', 'RISK_CASE_NOT_FOUND');
    }
    if (
      riskCase.status !== CaseStatus.OPEN &&
      riskCase.status !== CaseStatus.IN_REVIEW
    ) {
      throw new UnprocessableEntityError(
        `Risk case is already ${riskCase.status}`,
        'RISK_CASE_ALREADY_CLOSED'
      );
    }

    let transferResult: unknown = null;
    if (riskCase.transferId) {
      if (decision === 'APPROVE_SETTLEMENT') {
        transferResult = await this.transfersService.approveManualReview(
          riskCase.transferId,
          adminUserId,
          notes,
          meta
        );
      } else {
        transferResult = await this.transfersService.rejectAndRefundManualReview(
          riskCase.transferId,
          adminUserId,
          notes,
          meta
        );
      }
    }

    const updatedCase = await this.prisma.$transaction(async (tx) => {
      const nextStatus =
        decision === 'APPROVE_SETTLEMENT'
          ? CaseStatus.RESOLVED
          : CaseStatus.REJECTED;

      const updated = await tx.riskCase.update({
        where: { id: riskCaseId },
        data: {
          status: nextStatus,
          assignedToId: adminUserId,
          resolutionNotes: notes,
          resolvedAt: new Date(),
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        actorRole: adminRole,
        action: 'ADMIN_RISK_CASE_RESOLVED',
        targetType: 'RiskCase',
        targetId: riskCaseId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          decision,
          transferId: riskCase.transferId,
          notes,
        },
      });

      return updated;
    });

    return {
      riskCase: updatedCase,
      transfer: transferResult,
    };
  }

  async decideKycCheck(
    adminUserId: string,
    adminRole: UserRole,
    checkId: string,
    decision: 'APPROVED' | 'REJECTED' | 'REQUIRES_REVIEW',
    reason: string | undefined,
    meta: RequestMeta
  ) {
    const check = await this.prisma.identityCheck.findUnique({
      where: { id: checkId },
    });
    if (!check) {
      throw new NotFoundError('Identity check not found', 'KYC_CHECK_NOT_FOUND');
    }

    const nextStatus = decision as KycStatus;
    const now = new Date();
    const expiresAt =
      nextStatus === KycStatus.APPROVED
        ? new Date(now.getTime() + 365 * 24 * 60 * 60_000)
        : check.expiresAt;

    const updated = await this.prisma.$transaction(async (tx) => {
      const updatedCheck = await tx.identityCheck.update({
        where: { id: checkId },
        data: {
          status: nextStatus,
          rejectionReason:
            nextStatus === KycStatus.APPROVED
              ? null
              : reason ?? `Updated by compliance review (${nextStatus})`,
          resolvedAt: now,
          expiresAt,
        },
      });

      await tx.user.update({
        where: { id: check.userId },
        data: { kycStatus: nextStatus },
      });

      await tx.notification.create({
        data: {
          userId: check.userId,
          type: 'KYC_UPDATE',
          title: `Identity verification ${nextStatus.toLowerCase().replace('_', ' ')}`,
          message:
            nextStatus === KycStatus.APPROVED
              ? 'Your simulated identity verification has been approved.'
              : reason ?? `Your simulated identity check status is now ${nextStatus}.`,
          channel: NotificationChannel.IN_APP,
          metadata: { checkId, status: nextStatus, simulated: true },
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        actorRole: adminRole,
        action: 'ADMIN_KYC_DECISION',
        targetType: 'IdentityCheck',
        targetId: checkId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { userId: check.userId, decision, reason: reason ?? null },
      });

      return updatedCheck;
    });

    return updated;
  }

  async listSupportCases(filters: { status?: CaseStatus; limit: number }) {
    return this.prisma.supportCase.findMany({
      where: {
        ...(filters.status ? { status: filters.status } : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: filters.limit,
      include: {
        user: { select: { id: true, email: true, firstName: true, lastName: true } },
      },
    });
  }

  async updateSupportCase(
    adminUserId: string,
    adminRole: UserRole,
    caseId: string,
    input: { status: CaseStatus; assignToSelf: boolean; notes?: string },
    meta: RequestMeta
  ) {
    const existing = await this.prisma.supportCase.findUnique({
      where: { id: caseId },
    });
    if (!existing) {
      throw new NotFoundError('Support case not found', 'SUPPORT_CASE_NOT_FOUND');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const supportCase = await tx.supportCase.update({
        where: { id: caseId },
        data: {
          status: input.status,
          ...(input.assignToSelf ? { assignedToId: adminUserId } : {}),
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        actorRole: adminRole,
        action: 'ADMIN_SUPPORT_CASE_UPDATED',
        targetType: 'SupportCase',
        targetId: caseId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          previousStatus: existing.status,
          newStatus: input.status,
          notes: input.notes ?? null,
        },
      });

      return supportCase;
    });

    return updated;
  }

  async listAuditEvents(filters: {
    action?: string;
    actorUserId?: string;
    targetType?: string;
    limit: number;
  }) {
    return this.prisma.auditEvent.findMany({
      where: {
        ...(filters.action ? { action: filters.action } : {}),
        ...(filters.actorUserId ? { actorUserId: filters.actorUserId } : {}),
        ...(filters.targetType ? { targetType: filters.targetType } : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: filters.limit,
    });
  }
}
