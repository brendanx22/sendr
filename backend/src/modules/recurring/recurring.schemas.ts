import { RecurringFrequency } from '@prisma/client';
import { z } from 'zod';

export const createRecurringSchema = z.object({
  beneficiaryId: z.string().uuid('Valid beneficiaryId is required'),
  sourceCurrency: z.enum(['GBP']).default('GBP'),
  destinationCurrency: z.enum(['NGN']).default('NGN'),
  sendAmountMinor: z
    .number()
    .int('sendAmountMinor must be an integer minor-unit amount')
    .positive('sendAmountMinor must be positive'),
  frequency: z.nativeEnum(RecurringFrequency),
  nextRunAt: z.coerce.date(),
  purpose: z.string().trim().min(2).max(80).default('Family support'),
});

export const updateRecurringSchema = z
  .object({
    beneficiaryId: z.string().uuid().optional(),
    sendAmountMinor: z.number().int().positive().optional(),
    frequency: z.nativeEnum(RecurringFrequency).optional(),
    nextRunAt: z.coerce.date().optional(),
    isActive: z.boolean().optional(),
    purpose: z.string().trim().min(2).max(80).optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'At least one field must be provided',
  });

export const recurringIdParamsSchema = z.object({
  id: z.string().uuid('Invalid recurring transfer ID'),
});

export type CreateRecurringInput = z.infer<typeof createRecurringSchema>;
export type UpdateRecurringInput = z.infer<typeof updateRecurringSchema>;
