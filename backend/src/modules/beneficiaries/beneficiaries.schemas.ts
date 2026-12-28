import { z } from 'zod';

const countryCodeSchema = z
  .string()
  .trim()
  .length(2, 'Use 2-letter ISO country code')
  .transform((v) => v.toUpperCase())
  .default('NG');

const nubanSchema = z
  .string()
  .trim()
  .regex(/^\d{10}$/, 'Account number must be a 10-digit Nigerian NUBAN');

export const banksQuerySchema = z.object({
  country: countryCodeSchema,
});

export const resolveAccountSchema = z.object({
  countryCode: countryCodeSchema,
  bankCode: z.string().trim().min(2).max(32).transform((v) => v.toLowerCase()),
  accountNumber: nubanSchema,
});

export const createBeneficiarySchema = z.object({
  countryCode: countryCodeSchema,
  payoutMethod: z.enum(['BANK']).default('BANK'),
  bankCode: z.string().trim().min(2).max(32).transform((v) => v.toLowerCase()),
  accountNumber: nubanSchema,
  fullName: z.string().trim().min(2).max(120).optional(),
  relationship: z
    .enum(['Family', 'Friend', 'Business', 'Other'])
    .optional(),
  isFavourite: z.boolean().optional().default(false),
});

export const updateBeneficiarySchema = z
  .object({
    fullName: z.string().trim().min(2).max(120).optional(),
    relationship: z
      .enum(['Family', 'Friend', 'Business', 'Other'])
      .nullable()
      .optional(),
    isFavourite: z.boolean().optional(),
  })
  .refine((obj) => Object.keys(obj).length > 0, {
    message: 'At least one permitted field must be provided',
  });

export const beneficiaryIdParamsSchema = z.object({
  id: z.string().uuid('Invalid beneficiary ID'),
});

export type ResolveAccountInput = z.infer<typeof resolveAccountSchema>;
export type CreateBeneficiaryInput = z.infer<typeof createBeneficiarySchema>;
export type UpdateBeneficiaryInput = z.infer<typeof updateBeneficiarySchema>;
