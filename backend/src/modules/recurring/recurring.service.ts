import { Prisma, PrismaClient } from '@prisma/client';
import { findCorridor } from '../../config/corridors';
import { recordAuditEvent } from '../../shared/audit';
import {
  BadRequestError,
  NotFoundError,
  UnprocessableEntityError,
} from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import {
  CreateRecurringInput,
  UpdateRecurringInput,
} from './recurring.schemas';

function toSafeInt(value: bigint): number {
  const num = Number(value);
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Integer minor unit overflow: ${value.toString()}`);
  }
  return num;
}

function maskAccountNumber(accountNumber: string): string {
  if (accountNumber.length <= 4) return accountNumber;
  return `•••• ${accountNumber.slice(-4)}`;
}

type RecurringWithBeneficiary = Prisma.RecurringTransferGetPayload<{
  include: { beneficiary: true };
}>;

export function toRecurringDto(item: RecurringWithBeneficiary) {
  return {
    id: item.id,
    beneficiaryId: item.beneficiaryId,
    sourceCurrency: item.sourceCurrency,
    destinationCurrency: item.destinationCurrency,
    sendAmountMinor: toSafeInt(item.sendAmountMinor),
    frequency: item.frequency,
    nextRunAt: item.nextRunAt,
    isActive: item.isActive,
    isSimulated: item.isSimulated,
    purpose: item.purpose,
    ratePolicy: 'LOCKED_AT_EXECUTION_ONLY' as const,
    rateDisclaimer:
      'Exchange rates and fees are calculated at the time of each scheduled execution, not when the schedule is created.',
    beneficiary: {
      id: item.beneficiary.id,
      fullName: item.beneficiary.fullName,
      bankCode: item.beneficiary.bankCode,
      bankName: item.beneficiary.bankName,
      maskedAccount: maskAccountNumber(item.beneficiary.accountNumber),
      countryCode: item.beneficiary.countryCode,
    },
    createdAt: item.createdAt,
    updatedAt: item.updatedAt,
  };
}

export class RecurringService {
  constructor(private readonly prisma: PrismaClient) {}

  private assertAmountWithinCorridor(
    sourceCurrency: string,
    destinationCurrency: string,
    sendAmountMinor: bigint
  ): void {
    const corridor = findCorridor(sourceCurrency, destinationCurrency);
    if (!corridor || !corridor.isLive) {
      throw new BadRequestError('Corridor is not live', 'CORRIDOR_NOT_LIVE');
    }
    if (sendAmountMinor < corridor.minSendMinor) {
      throw new UnprocessableEntityError(
        `Minimum recurring transfer amount is ${corridor.minSendMinor.toString()} pence.`,
        'AMOUNT_BELOW_MINIMUM'
      );
    }
    if (sendAmountMinor > corridor.maxSendPerTransferMinor) {
      throw new UnprocessableEntityError(
        `Maximum recurring transfer amount is ${corridor.maxSendPerTransferMinor.toString()} pence.`,
        'AMOUNT_ABOVE_MAXIMUM'
      );
    }
  }

  async list(userId: string) {
    const items = await this.prisma.recurringTransfer.findMany({
      where: { userId, deletedAt: null },
      include: { beneficiary: true },
      orderBy: { createdAt: 'desc' },
    });

    return {
      isSimulated: true,
      ratePolicy: 'LOCKED_AT_EXECUTION_ONLY',
      items: items.map(toRecurringDto),
    };
  }

  async create(
    userId: string,
    input: CreateRecurringInput,
    meta: RequestMeta
  ) {
    const sendAmountMinor = BigInt(input.sendAmountMinor);
    this.assertAmountWithinCorridor(
      input.sourceCurrency,
      input.destinationCurrency,
      sendAmountMinor
    );

    const beneficiary = await this.prisma.beneficiary.findFirst({
      where: { id: input.beneficiaryId, userId, deletedAt: null },
    });
    if (!beneficiary) {
      throw new NotFoundError('Beneficiary not found', 'BENEFICIARY_NOT_FOUND');
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const record = await tx.recurringTransfer.create({
        data: {
          userId,
          beneficiaryId: beneficiary.id,
          sourceCurrency: input.sourceCurrency,
          destinationCurrency: input.destinationCurrency,
          sendAmountMinor,
          frequency: input.frequency,
          nextRunAt: input.nextRunAt,
          purpose: input.purpose,
          isActive: true,
          isSimulated: true,
        },
        include: { beneficiary: true },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'RECURRING_TRANSFER_CREATED',
        targetType: 'RecurringTransfer',
        targetId: record.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          beneficiaryId: beneficiary.id,
          sendAmountMinor: input.sendAmountMinor,
          frequency: input.frequency,
          simulated: true,
        },
      });

      return record;
    });

    return toRecurringDto(created);
  }

  async update(
    userId: string,
    recurringId: string,
    input: UpdateRecurringInput,
    meta: RequestMeta
  ) {
    const existing = await this.prisma.recurringTransfer.findFirst({
      where: { id: recurringId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError(
        'Recurring transfer not found',
        'RECURRING_TRANSFER_NOT_FOUND'
      );
    }

    if (input.sendAmountMinor !== undefined) {
      this.assertAmountWithinCorridor(
        existing.sourceCurrency,
        existing.destinationCurrency,
        BigInt(input.sendAmountMinor)
      );
    }

    if (input.beneficiaryId !== undefined) {
      const beneficiary = await this.prisma.beneficiary.findFirst({
        where: { id: input.beneficiaryId, userId, deletedAt: null },
      });
      if (!beneficiary) {
        throw new NotFoundError(
          'Beneficiary not found',
          'BENEFICIARY_NOT_FOUND'
        );
      }
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const record = await tx.recurringTransfer.update({
        where: { id: recurringId },
        data: {
          ...(input.beneficiaryId !== undefined
            ? { beneficiaryId: input.beneficiaryId }
            : {}),
          ...(input.sendAmountMinor !== undefined
            ? { sendAmountMinor: BigInt(input.sendAmountMinor) }
            : {}),
          ...(input.frequency !== undefined
            ? { frequency: input.frequency }
            : {}),
          ...(input.nextRunAt !== undefined
            ? { nextRunAt: input.nextRunAt }
            : {}),
          ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
          ...(input.purpose !== undefined ? { purpose: input.purpose } : {}),
        },
        include: { beneficiary: true },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'RECURRING_TRANSFER_UPDATED',
        targetType: 'RecurringTransfer',
        targetId: recurringId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          isActive: record.isActive,
          frequency: record.frequency,
          sendAmountMinor: toSafeInt(record.sendAmountMinor),
        },
      });

      return record;
    });

    return toRecurringDto(updated);
  }

  async delete(userId: string, recurringId: string, meta: RequestMeta) {
    const existing = await this.prisma.recurringTransfer.findFirst({
      where: { id: recurringId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError(
        'Recurring transfer not found',
        'RECURRING_TRANSFER_NOT_FOUND'
      );
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.recurringTransfer.update({
        where: { id: recurringId },
        data: { deletedAt: new Date(), isActive: false },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'RECURRING_TRANSFER_DELETED',
        targetType: 'RecurringTransfer',
        targetId: recurringId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { deleted: true, id: recurringId };
  }
}
