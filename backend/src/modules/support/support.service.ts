import { PrismaClient, SupportCase } from '@prisma/client';
import { recordAuditEvent } from '../../shared/audit';
import { NotFoundError } from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import { CreateSupportCaseInput } from './support.schemas';

function toSupportCaseDto(c: SupportCase) {
  return {
    id: c.id,
    userId: c.userId,
    transferId: c.transferId,
    subject: c.subject,
    message: c.message,
    status: c.status,
    assignedToId: c.assignedToId,
    createdAt: c.createdAt,
    updatedAt: c.updatedAt,
  };
}

export class SupportService {
  constructor(private readonly prisma: PrismaClient) {}

  async create(userId: string, input: CreateSupportCaseInput, meta: RequestMeta) {
    if (input.transferId) {
      const transfer = await this.prisma.transfer.findFirst({
        where: { id: input.transferId, userId },
        select: { id: true },
      });
      if (!transfer) {
        throw new NotFoundError('Referenced transfer not found', 'TRANSFER_NOT_FOUND');
      }
    }

    const created = await this.prisma.$transaction(async (tx) => {
      const supportCase = await tx.supportCase.create({
        data: {
          userId,
          transferId: input.transferId ?? null,
          subject: input.subject,
          message: input.message,
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'SUPPORT_CASE_CREATED',
        targetType: 'SupportCase',
        targetId: supportCase.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { transferId: input.transferId ?? null },
      });

      return supportCase;
    });

    return toSupportCaseDto(created);
  }

  async listForUser(userId: string) {
    const items = await this.prisma.supportCase.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
    });
    return items.map(toSupportCaseDto);
  }

  async getByIdForUser(userId: string, caseId: string) {
    const item = await this.prisma.supportCase.findFirst({
      where: { id: caseId, userId },
    });
    if (!item) {
      throw new NotFoundError('Support case not found', 'SUPPORT_CASE_NOT_FOUND');
    }
    return toSupportCaseDto(item);
  }
}
