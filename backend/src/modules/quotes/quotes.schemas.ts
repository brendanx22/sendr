import { z } from 'zod';

const currencyCodeSchema = z
  .string()
  .trim()
  .length(3, 'Use 3-letter ISO currency code')
  .transform((v) => v.toUpperCase());

export const createQuoteSchema = z.object({
  sendAmountMinor: z
    .number()
    .int('sendAmountMinor must be an integer in minor units (pence)')
    .positive('sendAmountMinor must be greater than zero')
    .max(100_000_000, 'Requested amount exceeds maximum supported input'),
  sourceCurrency: currencyCodeSchema.default('GBP'),
  destinationCurrency: currencyCodeSchema.default('NGN'),
});

export const quoteRateQuerySchema = z.object({
  sourceCurrency: currencyCodeSchema.default('GBP'),
  destinationCurrency: currencyCodeSchema.default('NGN'),
});

export const quoteIdParamsSchema = z.object({
  id: z.string().uuid('Invalid quote ID'),
});

export type CreateQuoteInput = z.infer<typeof createQuoteSchema>;
export type QuoteRateQuery = z.infer<typeof quoteRateQuerySchema>;
