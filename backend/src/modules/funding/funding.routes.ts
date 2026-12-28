import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  createFundingSourceSchema,
  fundingSourceIdParamsSchema,
  topUpWalletSchema,
} from './funding.schemas';
import { FundingService } from './funding.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createFundingSourcesRouter(
  service: FundingService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireActiveAccount: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireActiveAccount
  >
): Router {
  const router = Router();
  router.use(requireAuth);

  router.get('/', async (req, res, next) => {
    try {
      const result = await service.listFundingSources(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/',
    requireActiveAccount,
    validateRequest({ body: createFundingSourceSchema }),
    async (req, res, next) => {
      try {
        const result = await service.createFundingSource(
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
    '/:id/default',
    requireActiveAccount,
    validateRequest({ params: fundingSourceIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.setDefaultFundingSource(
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

  router.delete(
    '/:id',
    requireActiveAccount,
    validateRequest({ params: fundingSourceIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.deleteFundingSource(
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

export function createWalletRouter(
  service: FundingService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireActiveAccount: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireActiveAccount
  >
): Router {
  const router = Router();
  router.use(requireAuth);

  router.get('/balance', async (req, res, next) => {
    try {
      const result = await service.getWalletBalance(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/top-up',
    requireActiveAccount,
    validateRequest({ body: topUpWalletSchema }),
    async (req, res, next) => {
      try {
        const result = await service.topUpSimulatedWallet(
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

  return router;
}
