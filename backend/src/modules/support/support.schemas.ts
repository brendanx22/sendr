import { z } from 'zod';

export const createSupportCaseSchema = z.object({
  subject: z.string().trim().min(3, 'Subject is required').max(140),
  message: z.string().trim().min(5, 'Message is required').max(2000),
  transferId: z.string().uuid('Invalid transfer ID').optional(),
});

export const supportCaseIdParamsSchema = z.object({
  id: z.string().uuid('Invalid support case ID'),
});

export type CreateSupportCaseInput = z.infer<typeof createSupportCaseSchema>;
