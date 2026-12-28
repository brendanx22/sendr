import { FundingSourceType } from '@prisma/client';
import { z } from 'zod';

const createBankSourceSchema = z.object({
  type: z.literal(FundingSourceType.BANK_ACCOUNT),
  label: z.string().trim().min(2).max(80),
  institution: z.string().trim().min(2).max(80),
  currency: z.enum(['GBP']).default('GBP'),
  sortCode: z
    .string()
    .trim()
    .transform((v) => v.replaceAll(/[\s-]/g, ''))
    .refine((v) => /^\d{6}$/.test(v), 'UK sort code must be 6 digits'),
  accountNumber: z
    .string()
    .trim()
    .regex(/^\d{8}$/, 'UK bank account number must be 8 digits'),
  isDefault: z.boolean().optional().default(false),
});

const createCardSourceSchema = z.object({
  type: z.literal(FundingSourceType.CARD),
  label: z.string().trim().min(2).max(80),
  institution: z.string().trim().min(2).max(80).optional(),
  currency: z.enum(['GBP']).default('GBP'),
  lastFour: z.string().trim().regex(/^\d{4}$/, 'Card lastFour must be 4 digits'),
  expiryMonth: z.coerce.number().int().min(1).max(12),
  expiryYear: z.coerce.number().int().min(2025).max(2050),
  isDefault: z.boolean().optional().default(false),
});

export const createFundingSourceSchema = z.discriminatedUnion('type', [
  createBankSourceSchema,
  createCardSourceSchema,
]);

export const fundingSourceIdParamsSchema = z.object({
  id: z.string().uuid('Invalid funding source ID'),
});

export const topUpWalletSchema = z.object({
  currency: z.enum(['GBP']).default('GBP'),
  amountMinor: z
    .number()
    .int('amountMinor must be an integer minor-unit amount')
    .min(100, 'Minimum simulated top-up is 100 pence (£1.00)')
    .max(1_000_000, 'Maximum single simulated top-up is £10,000.00'),
});

export type CreateFundingSourceInput = z.infer<typeof createFundingSourceSchema>;
export type TopUpWalletInput = z.infer<typeof topUpWalletSchema>;
