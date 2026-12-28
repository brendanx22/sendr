import { z } from 'zod';

export const createTransferSchema = z.object({
  quoteId: z.string().uuid('Valid quoteId is required'),
  beneficiaryId: z.string().uuid('Valid beneficiaryId is required'),
  paymentMethod: z
    .enum(['CARD', 'BANK_TRANSFER', 'SIMULATED_WALLET'])
    .default('CARD'),
  purpose: z.string().trim().min(2, 'Purpose of transfer is required').max(80),
  sourceOfFunds: z.string().trim().min(2).max(80).optional(),
  customerReference: z.string().trim().max(80).optional(),
  idempotencyKey: z
    .string()
    .trim()
    .min(8, 'idempotencyKey must be at least 8 characters')
    .max(128)
    .optional(),
  pin: z.string().regex(/^\d{6}$/, 'PIN must be 6 digits').optional(),
  executionMode: z.enum(['AUTO', 'ASYNC']).optional().default('AUTO'),
});

export const transferIdParamsSchema = z.object({
  id: z.string().uuid('Invalid transfer ID'),
});

export const listTransfersQuerySchema = z.object({
  limit: z.coerce.number().int().min(1).max(100).default(25),
});

export type CreateTransferInput = z.infer<typeof createTransferSchema>;
