import { Prisma, PrismaClient } from '@prisma/client';

type DbClient = PrismaClient | Prisma.TransactionClient;

export interface AuditInput {
  actorUserId?: string | null;
  actorRole?: string | null;
  action: string;
  targetType: string;
  targetId?: string | null;
  ipAddress?: string | null;
  requestId?: string | null;
  metadata?: Prisma.InputJsonValue;
}

export async function recordAuditEvent(
  db: DbClient,
  input: AuditInput
): Promise<void> {
  await db.auditEvent.create({
    data: {
      actorUserId: input.actorUserId ?? null,
      actorRole: input.actorRole ?? null,
      action: input.action,
      targetType: input.targetType,
      targetId: input.targetId ?? null,
      ipAddress: input.ipAddress ?? null,
      requestId: input.requestId ?? null,
      metadata: input.metadata,
    },
  });
}
