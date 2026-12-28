import { Prisma, Transfer, TransferStatus } from '@prisma/client';
import { UnprocessableEntityError } from '../../shared/errors';

const ALLOWED_TRANSITIONS: Record<TransferStatus, readonly TransferStatus[]> = {
  DRAFT: [TransferStatus.QUOTED, TransferStatus.CANCELLED, TransferStatus.EXPIRED],
  QUOTED: [
    TransferStatus.AWAITING_FUNDING,
    TransferStatus.CANCELLED,
    TransferStatus.EXPIRED,
  ],
  AWAITING_FUNDING: [
    TransferStatus.FUNDING_PENDING,
    TransferStatus.CANCELLED,
    TransferStatus.EXPIRED,
  ],
  FUNDING_PENDING: [
    TransferStatus.FUNDED,
    TransferStatus.REJECTED,
    TransferStatus.CANCELLED,
    TransferStatus.EXPIRED,
    TransferStatus.MANUAL_REVIEW,
  ],
  FUNDED: [
    TransferStatus.COMPLIANCE_REVIEW,
    TransferStatus.SETTLEMENT_PENDING,
    TransferStatus.MANUAL_REVIEW,
    TransferStatus.REFUND_PENDING,
  ],
  COMPLIANCE_REVIEW: [
    TransferStatus.SETTLEMENT_PENDING,
    TransferStatus.MANUAL_REVIEW,
    TransferStatus.REJECTED,
    TransferStatus.REFUND_PENDING,
  ],
  MANUAL_REVIEW: [
    TransferStatus.SETTLEMENT_PENDING,
    TransferStatus.REJECTED,
    TransferStatus.REFUND_PENDING,
    TransferStatus.CANCELLED,
  ],
  SETTLEMENT_PENDING: [
    TransferStatus.PAYOUT_PENDING,
    TransferStatus.MANUAL_REVIEW,
    TransferStatus.REFUND_PENDING,
  ],
  PAYOUT_PENDING: [
    TransferStatus.PAID,
    TransferStatus.PAYOUT_FAILED,
    TransferStatus.MANUAL_REVIEW,
  ],
  PAYOUT_FAILED: [
    TransferStatus.REFUND_PENDING,
    TransferStatus.MANUAL_REVIEW,
    TransferStatus.PAYOUT_PENDING,
  ],
  REFUND_PENDING: [TransferStatus.REFUNDED, TransferStatus.MANUAL_REVIEW],
  PAID: [],
  EXPIRED: [],
  CANCELLED: [],
  REJECTED: [],
  REFUNDED: [],
};

export const TERMINAL_TRANSFER_STATUSES: ReadonlySet<TransferStatus> = new Set([
  TransferStatus.PAID,
  TransferStatus.EXPIRED,
  TransferStatus.CANCELLED,
  TransferStatus.REJECTED,
  TransferStatus.REFUNDED,
]);

export function canTransitionTransfer(
  from: TransferStatus,
  to: TransferStatus
): boolean {
  return ALLOWED_TRANSITIONS[from].includes(to);
}

export function getAllowedTransitions(from: TransferStatus): readonly TransferStatus[] {
  return ALLOWED_TRANSITIONS[from];
}

export async function transitionTransferStatus(
  tx: Prisma.TransactionClient,
  params: {
    transfer: Transfer;
    toStatus: TransferStatus;
    reason?: string;
    failureReason?: string;
    actorType: 'SYSTEM' | 'USER' | 'ADMIN' | 'WEBHOOK';
    actorId?: string | null;
  }
): Promise<Transfer> {
  const { transfer, toStatus, reason, failureReason, actorType, actorId } = params;

  if (!canTransitionTransfer(transfer.status, toStatus)) {
    throw new UnprocessableEntityError(
      `Invalid transfer state transition from ${transfer.status} to ${toStatus}`,
      'INVALID_STATE_TRANSITION',
      { fromStatus: transfer.status, toStatus }
    );
  }

  const now = new Date();
  const isTerminal = TERMINAL_TRANSFER_STATUSES.has(toStatus);

  const updated = await tx.transfer.update({
    where: { id: transfer.id },
    data: {
      status: toStatus,
      ...(failureReason !== undefined ? { failureReason } : {}),
      ...(isTerminal && !transfer.completedAt ? { completedAt: now } : {}),
    },
  });

  await tx.transferStateTransition.create({
    data: {
      transferId: transfer.id,
      fromStatus: transfer.status,
      toStatus,
      reason: reason ?? null,
      actorType,
      actorId: actorId ?? null,
      createdAt: now,
    },
  });

  return updated;
}
