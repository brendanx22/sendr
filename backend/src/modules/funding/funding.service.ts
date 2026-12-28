import { FundingSource, FundingSourceType, PrismaClient } from '@prisma/client';
import { recordAuditEvent } from '../../shared/audit';
import { NotFoundError } from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import {
  CreateFundingSourceInput,
  TopUpWalletInput,
} from './funding.schemas';

function toSafeInt(value: bigint): number {
  const num = Number(value);
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Integer minor unit overflow: ${value.toString()}`);
  }
  return num;
}

function maskSortCode(digits: string): string {
  return `••-••-${digits.slice(4, 6)}`;
}

export function toFundingSourceDto(source: FundingSource) {
  return {
    id: source.id,
    type: source.type,
    label: source.label,
    institution: source.institution,
    currency: source.currency,
    lastFour: source.lastFour,
    sortCodeMasked: source.sortCodeMasked,
    expiryMonth: source.expiryMonth,
    expiryYear: source.expiryYear,
    isDefault: source.isDefault,
    isSimulated: source.isSimulated,
    createdAt: source.createdAt,
  };
}

export class FundingService {
  constructor(private readonly prisma: PrismaClient) {}

  async listFundingSources(userId: string) {
    const items = await this.prisma.fundingSource.findMany({
      where: { userId, deletedAt: null },
      orderBy: [{ isDefault: 'desc' }, { createdAt: 'desc' }],
    });
    return {
      isSimulated: true,
      items: items.map(toFundingSourceDto),
    };
  }

  async createFundingSource(
    userId: string,
    input: CreateFundingSourceInput,
    meta: RequestMeta
  ) {
    const existingCount = await this.prisma.fundingSource.count({
      where: { userId, deletedAt: null },
    });
    const shouldBeDefault = input.isDefault || existingCount === 0;

    const created = await this.prisma.$transaction(async (tx) => {
      if (shouldBeDefault) {
        await tx.fundingSource.updateMany({
          where: { userId, deletedAt: null, isDefault: true },
          data: { isDefault: false },
        });
      }

      const source = await tx.fundingSource.create({
        data:
          input.type === FundingSourceType.BANK_ACCOUNT
            ? {
                userId,
                type: FundingSourceType.BANK_ACCOUNT,
                label: input.label,
                institution: input.institution,
                currency: input.currency,
                lastFour: input.accountNumber.slice(-4),
                sortCodeMasked: maskSortCode(input.sortCode),
                isDefault: shouldBeDefault,
                isSimulated: true,
              }
            : {
                userId,
                type: FundingSourceType.CARD,
                label: input.label,
                institution: input.institution ?? null,
                currency: input.currency,
                lastFour: input.lastFour,
                expiryMonth: input.expiryMonth,
                expiryYear: input.expiryYear,
                isDefault: shouldBeDefault,
                isSimulated: true,
              },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'FUNDING_SOURCE_CREATED',
        targetType: 'FundingSource',
        targetId: source.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          type: source.type,
          currency: source.currency,
          lastFour: source.lastFour,
          simulated: true,
        },
      });

      return source;
    });

    return toFundingSourceDto(created);
  }

  async setDefaultFundingSource(
    userId: string,
    sourceId: string,
    meta: RequestMeta
  ) {
    const existing = await this.prisma.fundingSource.findFirst({
      where: { id: sourceId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError(
        'Funding source not found',
        'FUNDING_SOURCE_NOT_FOUND'
      );
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      await tx.fundingSource.updateMany({
        where: { userId, deletedAt: null, isDefault: true },
        data: { isDefault: false },
      });
      const result = await tx.fundingSource.update({
        where: { id: sourceId },
        data: { isDefault: true },
      });
      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'FUNDING_SOURCE_DEFAULT_SET',
        targetType: 'FundingSource',
        targetId: sourceId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
      return result;
    });

    return toFundingSourceDto(updated);
  }

  async deleteFundingSource(
    userId: string,
    sourceId: string,
    meta: RequestMeta
  ) {
    const existing = await this.prisma.fundingSource.findFirst({
      where: { id: sourceId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError(
        'Funding source not found',
        'FUNDING_SOURCE_NOT_FOUND'
      );
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.fundingSource.update({
        where: { id: sourceId },
        data: { deletedAt: new Date(), isDefault: false },
      });

      if (existing.isDefault) {
        const replacement = await tx.fundingSource.findFirst({
          where: { userId, deletedAt: null },
          orderBy: { createdAt: 'desc' },
        });
        if (replacement) {
          await tx.fundingSource.update({
            where: { id: replacement.id },
            data: { isDefault: true },
          });
        }
      }

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'FUNDING_SOURCE_DELETED',
        targetType: 'FundingSource',
        targetId: sourceId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { deleted: true, id: sourceId };
  }

  async getWalletBalance(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, simulatedBalanceMinor: true },
    });
    if (!user) {
      throw new NotFoundError('User not found', 'USER_NOT_FOUND');
    }

    return {
      isSimulated: true,
      simulationNotice:
        'Simulated test balance for sandbox transfers only. Not e-money or real funds.',
      balances: [
        {
          currency: 'GBP',
          balanceMinor: toSafeInt(user.simulatedBalanceMinor),
        },
      ],
    };
  }

  async topUpSimulatedWallet(
    userId: string,
    input: TopUpWalletInput,
    meta: RequestMeta
  ) {
    const updatedUser = await this.prisma.$transaction(async (tx) => {
      const user = await tx.user.update({
        where: { id: userId },
        data: {
          simulatedBalanceMinor: { increment: BigInt(input.amountMinor) },
        },
        select: { id: true, simulatedBalanceMinor: true },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'SIMULATED_WALLET_TOP_UP',
        targetType: 'User',
        targetId: userId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          currency: input.currency,
          amountMinor: input.amountMinor,
          newBalanceMinor: toSafeInt(user.simulatedBalanceMinor),
          simulated: true,
        },
      });

      return user;
    });

    return {
      isSimulated: true,
      simulationNotice:
        'Simulated test top-up applied. No real money was collected.',
      balances: [
        {
          currency: input.currency,
          balanceMinor: toSafeInt(updatedUser.simulatedBalanceMinor),
        },
      ],
    };
  }
}
