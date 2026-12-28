import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  kycCheckIdParamsSchema,
  simulateKycResolutionSchema,
  submitKycSchema,
} from './kyc.schemas';
import { KycService } from './kyc.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createKycRouter(
  kycService: KycService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>
): Router {
  const router = Router();

  router.use(requireAuth);

  router.get('/status', async (req, res, next) => {
    try {
      const result = await kycService.getStatus(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.get('/checks', async (req, res, next) => {
    try {
      const result = await kycService.listChecks(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/checks',
    validateRequest({ body: submitKycSchema }),
    async (req, res, next) => {
      try {
        const result = await kycService.submitCheck(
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

  router.post(
    '/checks/:id/simulate-resolve',
    validateRequest({
      params: kycCheckIdParamsSchema,
      body: simulateKycResolutionSchema,
    }),
    async (req, res, next) => {
      try {
        const result = await kycService.simulateResolution(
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

  return router;
}
