import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  createSupportCaseSchema,
  supportCaseIdParamsSchema,
} from './support.schemas';
import { SupportService } from './support.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createSupportRouter(
  service: SupportService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>
): Router {
  const router = Router();
  router.use(requireAuth);

  router.post(
    '/',
    validateRequest({ body: createSupportCaseSchema }),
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

  router.get('/', async (req, res, next) => {
    try {
      const items = await service.listForUser(req.auth!.userId);
      sendSuccess(res, items);
    } catch (error) {
      next(error);
    }
  });

  router.get(
    '/:id',
    validateRequest({ params: supportCaseIdParamsSchema }),
    async (req, res, next) => {
      try {
        const item = await service.getByIdForUser(
          req.auth!.userId,
          String(req.params.id)
        );
        sendSuccess(res, item);
      } catch (error) {
        next(error);
      }
    }
  );

  return router;
}
