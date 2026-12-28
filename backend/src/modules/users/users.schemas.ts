import { z } from 'zod';

const addressSchema = z.object({
  line1: z.string().trim().min(1).max(120),
  line2: z.string().trim().max(120).optional(),
  city: z.string().trim().min(1).max(80),
  region: z.string().trim().max(80).optional(),
  postalCode: z.string().trim().max(20).optional(),
});

export const updateProfileSchema = z
  .object({
    firstName: z.string().trim().min(1).max(60).optional(),
    lastName: z.string().trim().min(1).max(60).optional(),
    phone: z.preprocess(
      (value) => {
        if (typeof value !== 'string') return value;
        const cleaned = value.trim().replaceAll(/[\s\-().]/g, '');
        return cleaned === '' ? undefined : cleaned;
      },
      z
        .string()
        .regex(/^\+?[0-9]\d{6,14}$/, 'Enter a valid phone number (7–15 digits)')
        .optional()
    ),
    dateOfBirth: z
      .string()
      .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD date format')
      .optional(),
    nationalityIso: z
      .string()
      .trim()
      .length(2)
      .transform((v) => v.toUpperCase())
      .optional(),
    countryIso: z
      .string()
      .trim()
      .length(2)
      .transform((v) => v.toUpperCase())
      .optional(),
    gender: z.enum(['male', 'female', 'other']).optional(),
    address: addressSchema.optional(),
    markDetailsCompleted: z.boolean().optional(),
  })
  .refine((obj) => Object.keys(obj).length > 0, {
    message: 'At least one field must be provided for update',
  });

export const setPinSchema = z.object({
  pin: z.string().regex(/^\d{6}$/, 'PIN must be exactly 6 digits'),
});

export const verifyPinSchema = z.object({
  pin: z.string().regex(/^\d{6}$/, 'PIN must be exactly 6 digits'),
});

export const changePasswordSchema = z.object({
  currentPassword: z.string().min(1, 'Current password is required').max(128),
  newPassword: z
    .string()
    .min(8, 'New password must be at least 8 characters')
    .max(128, 'New password must be at most 128 characters'),
});

export const sessionIdParamsSchema = z.object({
  id: z.string().uuid('Invalid session ID'),
});

export type UpdateProfileInput = z.infer<typeof updateProfileSchema>;
export type SetPinInput = z.infer<typeof setPinSchema>;
export type VerifyPinInput = z.infer<typeof verifyPinSchema>;
export type ChangePasswordInput = z.infer<typeof changePasswordSchema>;
