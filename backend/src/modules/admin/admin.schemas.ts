import { z } from 'zod';

export const uuidParamSchema = z.object({
  id: z.string().uuid('Invalid resource ID'),
});

export const kycCheckParamSchema = z.object({
  checkId: z.string().uuid('Invalid identity check ID'),
});

export const adminUsersQuerySchema = z.object({
  accountStatus: z.enum(['ACTIVE', 'RESTRICTED', 'SUSPENDED']).optional(),
  kycStatus: z
    .enum([
      'NOT_STARTED',
      'PENDING',
      'APPROVED',
      'REJECTED',
      'REQUIRES_REVIEW',
      'EXPIRED',
    ])
    .optional(),
  search: z.string().trim().max(100).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

export const updateUserStatusSchema = z.object({
  accountStatus: z.enum(['ACTIVE', 'RESTRICTED', 'SUSPENDED']),
  reason: z.string().trim().min(3, 'Reason is required').max(240),
});

export const adminTransfersQuerySchema = z.object({
  status: z
    .enum([
      'DRAFT',
      'QUOTED',
      'AWAITING_FUNDING',
      'FUNDING_PENDING',
      'FUNDED',
      'COMPLIANCE_REVIEW',
      'SETTLEMENT_PENDING',
      'PAYOUT_PENDING',
      'PAID',
      'EXPIRED',
      'CANCELLED',
      'REJECTED',
      'PAYOUT_FAILED',
      'REFUND_PENDING',
      'REFUNDED',
      'MANUAL_REVIEW',
    ])
    .optional(),
  userId: z.string().uuid().optional(),
  reference: z.string().trim().max(32).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

export const resolveRiskCaseSchema = z.object({
  decision: z.enum(['APPROVE_SETTLEMENT', 'REJECT_AND_REFUND']),
  notes: z.string().trim().min(3, 'Resolution notes are required').max(500),
});

export const kycDecisionSchema = z.object({
  decision: z.enum(['APPROVED', 'REJECTED', 'REQUIRES_REVIEW']),
  reason: z.string().trim().max(240).optional(),
});

export const adminSupportQuerySchema = z.object({
  status: z.enum(['OPEN', 'IN_REVIEW', 'RESOLVED', 'REJECTED', 'CLOSED']).optional(),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

export const updateSupportCaseSchema = z.object({
  status: z.enum(['OPEN', 'IN_REVIEW', 'RESOLVED', 'REJECTED', 'CLOSED']),
  assignToSelf: z.boolean().optional().default(true),
  notes: z.string().trim().max(500).optional(),
});

export const auditEventsQuerySchema = z.object({
  action: z.string().trim().max(80).optional(),
  actorUserId: z.string().uuid().optional(),
  targetType: z.string().trim().max(60).optional(),
  limit: z.coerce.number().int().min(1).max(200).default(50),
});
