import { Request, Router } from 'express';
import rateLimit from 'express-rate-limit';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import {
  forgotPasswordSchema,
  loginPinSchema,
  loginSchema,
  logoutSchema,
  refreshSchema,
  registerSchema,
  resetPasswordSchema,
  verifyEmailSchema,
} from './auth.schemas';
import { AuthService, RequestMeta } from './auth.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createAuthRouter(
  authService: AuthService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  enableRateLimit = true
): Router {
  const router = Router();

  const authLimiter = rateLimit({
    windowMs: 15 * 60_000,
    max: 30,
    standardHeaders: true,
    legacyHeaders: false,
    skip: () => !enableRateLimit,
    message: {
      success: false,
      error: {
        code: 'AUTH_RATE_LIMITED',
        message: 'Too many authentication attempts. Please try again later.',
      },
    },
  });

  router.use(authLimiter);

  router.post(
    '/register',
    validateRequest({ body: registerSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.register(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result, 201);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/login',
    validateRequest({ body: loginSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.login(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/login-pin',
    validateRequest({ body: loginPinSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.loginWithPin(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/refresh',
    validateRequest({ body: refreshSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.refresh(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/logout',
    requireAuth,
    validateRequest({ body: logoutSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.logout(
          req.auth!.userId,
          req.auth!.sessionId,
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/verify-email',
    validateRequest({ body: verifyEmailSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.verifyEmail(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post('/resend-verification', requireAuth, async (req, res, next) => {
    try {
      const result = await authService.resendVerification(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/forgot-password',
    validateRequest({ body: forgotPasswordSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.forgotPassword(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/reset-password',
    validateRequest({ body: resetPasswordSchema }),
    async (req, res, next) => {
      try {
        const result = await authService.resetPassword(
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  return router;
}
