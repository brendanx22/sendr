import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { BadRequestError } from '../../shared/errors';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  createTransferSchema,
  listTransfersQuerySchema,
  transferIdParamsSchema,
} from './transfers.schemas';
import { TransfersService } from './transfers.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createTransfersRouter(
  service: TransfersService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireApprovedKyc: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireApprovedKyc
  >
): Router {
  const router = Router();
  router.use(requireAuth);

  router.post(
    '/',
    requireApprovedKyc,
    validateRequest({ body: createTransferSchema }),
    async (req, res, next) => {
      try {
        const headerKey = req.header('idempotency-key')?.trim();
        const bodyKey = req.body.idempotencyKey as string | undefined;
        const idempotencyKey = headerKey || bodyKey;

        if (!idempotencyKey || idempotencyKey.length < 8) {
          throw new BadRequestError(
            'An Idempotency-Key header or idempotencyKey body field (min 8 chars) is required.',
            'IDEMPOTENCY_KEY_REQUIRED'
          );
        }

        const result = await service.createTransfer(
          req.auth!.userId,
          idempotencyKey,
          req.body,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result.transfer, result.idempotentReplay ? 200 : 201);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get(
    '/',
    validateRequest({ query: listTransfersQuerySchema }),
    async (req, res, next) => {
      try {
        const limit = Number(req.query.limit ?? 25);
        const result = await service.list(req.auth!.userId, limit);
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get(
    '/:id',
    validateRequest({ params: transferIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.getById(
          req.auth!.userId,
          String(req.params.id)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get(
    '/:id/receipt',
    validateRequest({ params: transferIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.getReceipt(
          req.auth!.userId,
          String(req.params.id)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/:id/cancel',
    validateRequest({ params: transferIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.cancel(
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
