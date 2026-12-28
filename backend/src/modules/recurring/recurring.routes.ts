import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  createRecurringSchema,
  recurringIdParamsSchema,
  updateRecurringSchema,
} from './recurring.schemas';
import { RecurringService } from './recurring.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createRecurringRouter(
  service: RecurringService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireActiveAccount: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireActiveAccount
  >
): Router {
  const router = Router();
  router.use(requireAuth);

  router.get('/', async (req, res, next) => {
    try {
      const result = await service.list(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/',
    requireActiveAccount,
    validateRequest({ body: createRecurringSchema }),
    async (req, res, next) => {
      try {
        const result = await service.create(
          req.auth!.userId,
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result, 201);
      } catch (error) {
        next(error);
      }
    }
  );

  router.patch(
    '/:id',
    requireActiveAccount,
    validateRequest({
      params: recurringIdParamsSchema,
      body: updateRecurringSchema,
    }),
    async (req, res, next) => {
      try {
        const result = await service.update(
          req.auth!.userId,
          String(req.params.id),
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.delete(
    '/:id',
    requireActiveAccount,
    validateRequest({ params: recurringIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.delete(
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

  return router;
}
