import { Beneficiary, PrismaClient } from '@prisma/client';
import { BankLookupProvider } from '../../providers/payout/bankLookup.provider';
import { recordAuditEvent } from '../../shared/audit';
import { ConflictError, NotFoundError } from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import {
  CreateBeneficiaryInput,
  ResolveAccountInput,
  UpdateBeneficiaryInput,
} from './beneficiaries.schemas';

function maskAccountNumber(accountNumber: string): string {
  if (accountNumber.length <= 4) return accountNumber;
  return `•••• ${accountNumber.slice(-4)}`;
}

function toBeneficiaryDto(b: Beneficiary) {
  return {
    id: b.id,
    fullName: b.fullName,
    verifiedName: b.verifiedName,
    countryCode: b.countryCode,
    payoutMethod: b.payoutMethod,
    bankCode: b.bankCode,
    bankName: b.bankName,
    accountNumber: b.accountNumber,
    maskedAccount: maskAccountNumber(b.accountNumber),
    relationship: b.relationship,
    isFavourite: b.isFavourite,
    createdAt: b.createdAt,
    updatedAt: b.updatedAt,
  };
}

export class BeneficiariesService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly bankLookup: BankLookupProvider
  ) {}

  async listBanks(countryCode: string) {
    const banks = await this.bankLookup.listBanks(countryCode);
    return {
      countryCode: countryCode.toUpperCase(),
      banks,
    };
  }

  async resolveAccount(input: ResolveAccountInput) {
    return this.bankLookup.resolveAccountName({
      countryCode: input.countryCode,
      bankCode: input.bankCode,
      accountNumber: input.accountNumber,
    });
  }

  async list(userId: string) {
    const items = await this.prisma.beneficiary.findMany({
      where: { userId, deletedAt: null },
      orderBy: [{ isFavourite: 'desc' }, { updatedAt: 'desc' }],
    });
    return items.map(toBeneficiaryDto);
  }

  async getById(userId: string, beneficiaryId: string) {
    const item = await this.prisma.beneficiary.findFirst({
      where: { id: beneficiaryId, userId, deletedAt: null },
    });
    if (!item) {
      throw new NotFoundError('Beneficiary not found', 'BENEFICIARY_NOT_FOUND');
    }
    return toBeneficiaryDto(item);
  }

  async create(userId: string, input: CreateBeneficiaryInput, meta: RequestMeta) {
    // Always verify NUBAN and bank code on the backend before saving.
    const resolved = await this.bankLookup.resolveAccountName({
      countryCode: input.countryCode,
      bankCode: input.bankCode,
      accountNumber: input.accountNumber,
    });

    const duplicate = await this.prisma.beneficiary.findFirst({
      where: {
        userId,
        bankCode: resolved.bankCode,
        accountNumber: resolved.accountNumber,
        deletedAt: null,
      },
      select: { id: true },
    });
    if (duplicate) {
      throw new ConflictError(
        'This recipient bank account is already saved.',
        'BENEFICIARY_ALREADY_EXISTS'
      );
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const beneficiary = await tx.beneficiary.create({
        data: {
          userId,
          fullName: input.fullName ?? resolved.accountName,
          verifiedName: resolved.accountName,
          countryCode: input.countryCode,
          payoutMethod: input.payoutMethod,
          bankCode: resolved.bankCode,
          bankName: resolved.bankName,
          accountNumber: resolved.accountNumber,
          relationship: input.relationship ?? null,
          isFavourite: input.isFavourite,
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'BENEFICIARY_CREATED',
        targetType: 'Beneficiary',
        targetId: beneficiary.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          bankCode: beneficiary.bankCode,
          countryCode: beneficiary.countryCode,
          maskedAccount: maskAccountNumber(beneficiary.accountNumber),
        },
      });

      return beneficiary;
    });

    return toBeneficiaryDto(created);
  }

  async update(
    userId: string,
    beneficiaryId: string,
    input: UpdateBeneficiaryInput,
    meta: RequestMeta
  ) {
    const existing = await this.prisma.beneficiary.findFirst({
      where: { id: beneficiaryId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError('Beneficiary not found', 'BENEFICIARY_NOT_FOUND');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const beneficiary = await tx.beneficiary.update({
        where: { id: beneficiaryId },
        data: {
          ...(input.fullName !== undefined ? { fullName: input.fullName } : {}),
          ...(input.relationship !== undefined
            ? { relationship: input.relationship }
            : {}),
          ...(input.isFavourite !== undefined
            ? { isFavourite: input.isFavourite }
            : {}),
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'BENEFICIARY_UPDATED',
        targetType: 'Beneficiary',
        targetId: beneficiary.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { updatedFields: Object.keys(input) },
      });

      return beneficiary;
    });

    return toBeneficiaryDto(updated);
  }

  async remove(userId: string, beneficiaryId: string, meta: RequestMeta) {
    const existing = await this.prisma.beneficiary.findFirst({
      where: { id: beneficiaryId, userId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundError('Beneficiary not found', 'BENEFICIARY_NOT_FOUND');
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.beneficiary.update({
        where: { id: beneficiaryId },
        data: { deletedAt: new Date() },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'BENEFICIARY_DELETED',
        targetType: 'Beneficiary',
        targetId: beneficiaryId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    return { deleted: true, id: beneficiaryId };
  }
}
