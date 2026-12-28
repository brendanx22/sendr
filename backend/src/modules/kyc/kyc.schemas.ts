import { z } from 'zod';

export const submitKycSchema = z.object({
  documentType: z.enum([
    'passport',
    'driving_licence',
    'national_id',
    'drivers_licence',
  ]),
  documentNumber: z.string().trim().min(4).max(40).optional(),
  scenario: z
    .enum(['AUTO', 'APPROVE', 'PENDING', 'REJECT', 'REQUIRES_REVIEW', 'EXPIRED'])
    .optional()
    .default('AUTO'),
});

export const kycCheckIdParamsSchema = z.object({
  id: z.string().uuid('Invalid identity check ID'),
});

export const simulateKycResolutionSchema = z.object({
  status: z.enum(['APPROVED', 'REJECTED', 'REQUIRES_REVIEW', 'EXPIRED']),
  reason: z.string().trim().max(240).optional(),
});

export type SubmitKycInput = z.infer<typeof submitKycSchema>;
export type SimulateKycResolutionInput = z.infer<typeof simulateKycResolutionSchema>;
