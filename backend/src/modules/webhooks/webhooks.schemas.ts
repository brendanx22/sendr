import { z } from 'zod';

export const webhookProviderParamsSchema = z.object({
  provider: z.enum(['mock_payment', 'mock_payout']),
});

export const webhookPayloadSchema = z.object({
  eventId: z.string().trim().min(4).max(128),
  eventType: z.enum([
    'funding.succeeded',
    'funding.failed',
    'payout.succeeded',
    'payout.failed',
  ]),
  providerRef: z.string().trim().min(4).max(128),
  failureReason: z.string().trim().max(240).optional(),
});

export type WebhookPayload = z.infer<typeof webhookPayloadSchema>;
