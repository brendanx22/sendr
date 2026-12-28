import { z } from 'zod';

const passwordSchema = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(128, 'Password must be at most 128 characters');

const emailSchema = z.string().trim().email('Valid email is required').max(255);

const phoneSchema = z.preprocess(
  (value) => {
    if (typeof value !== 'string') return value;
    const cleaned = value.trim().replaceAll(/[\s\-().]/g, '');
    return cleaned === '' ? undefined : cleaned;
  },
  z
    .string()
    .regex(/^\+?[0-9]\d{6,14}$/, 'Enter a valid phone number (7–15 digits)')
    .optional()
);

export const registerSchema = z.object({
  firstName: z.string().trim().min(1, 'First name is required').max(60),
  lastName: z.string().trim().min(1, 'Last name is required').max(60),
  email: emailSchema,
  phone: phoneSchema,
  password: passwordSchema,
  countryIso: z
    .string()
    .trim()
    .length(2)
    .transform((v) => v.toUpperCase())
    .default('GB'),
  acceptTerms: z.literal(true, {
    errorMap: () => ({ message: 'You must accept the terms of service and privacy policy' }),
  }),
  acknowledgeSimulation: z.boolean().default(true),
});

export const loginSchema = z.object({
  email: emailSchema,
  password: z.string().min(1, 'Password is required').max(128),
});

export const loginPinSchema = z.object({
  email: emailSchema,
  pin: z.string().regex(/^\d{6}$/, 'PIN must be exactly 6 digits'),
});

export const refreshSchema = z.object({
  refreshToken: z.string().min(20, 'Valid refresh token is required'),
});

export const logoutSchema = z.object({
  allDevices: z.boolean().optional().default(false),
});

export const verifyEmailSchema = z.object({
  token: z.string().trim().min(20, 'Invalid verification token'),
});

export const forgotPasswordSchema = z.object({
  email: emailSchema,
});

export const resetPasswordSchema = z.object({
  token: z.string().trim().min(20, 'Invalid reset token'),
  newPassword: passwordSchema,
});

export type RegisterInput = z.infer<typeof registerSchema>;
export type LoginInput = z.infer<typeof loginSchema>;
export type LoginPinInput = z.infer<typeof loginPinSchema>;
export type RefreshInput = z.infer<typeof refreshSchema>;
export type LogoutInput = z.infer<typeof logoutSchema>;
export type VerifyEmailInput = z.infer<typeof verifyEmailSchema>;
export type ForgotPasswordInput = z.infer<typeof forgotPasswordSchema>;
export type ResetPasswordInput = z.infer<typeof resetPasswordSchema>;
