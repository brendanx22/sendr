import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  changePasswordSchema,
  sessionIdParamsSchema,
  setPinSchema,
  updateProfileSchema,
  verifyPinSchema,
} from './users.schemas';
import { UsersService } from './users.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createUsersRouter(
  usersService: UsersService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>
): Router {
  const router = Router();

  router.use(requireAuth);

  router.get('/', async (req, res, next) => {
    try {
      const profile = await usersService.getMe(req.auth!.userId);
      sendSuccess(res, profile);
    } catch (error) {
      next(error);
    }
  });

  router.patch(
    '/',
    validateRequest({ body: updateProfileSchema }),
    async (req, res, next) => {
      try {
        const updated = await usersService.updateMe(
          req.auth!.userId,
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, updated);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get('/security', async (req, res, next) => {
    try {
      const security = await usersService.getSecurityOverview(
        req.auth!.userId,
        req.auth!.sessionId
      );
      sendSuccess(res, security);
    } catch (error) {
      next(error);
    }
  });

  router.delete(
    '/sessions/:id',
    validateRequest({ params: sessionIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await usersService.revokeSession(
          req.auth!.userId,
          String(req.params.id),
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/pin',
    validateRequest({ body: setPinSchema }),
    async (req, res, next) => {
      try {
        const result = await usersService.setPin(
          req.auth!.userId,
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
    '/pin/verify',
    validateRequest({ body: verifyPinSchema }),
    async (req, res, next) => {
      try {
        const result = await usersService.verifyPin(
          req.auth!.userId,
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
    '/change-password',
    validateRequest({ body: changePasswordSchema }),
    async (req, res, next) => {
      try {
        const result = await usersService.changePassword(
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

  return router;
}
