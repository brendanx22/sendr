import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  banksQuerySchema,
  beneficiaryIdParamsSchema,
  createBeneficiarySchema,
  resolveAccountSchema,
  updateBeneficiarySchema,
} from './beneficiaries.schemas';
import { BeneficiariesService } from './beneficiaries.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createBeneficiariesRouter(
  service: BeneficiariesService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireActiveAccount: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireActiveAccount
  >
): Router {
  const router = Router();

  router.use(requireAuth);

  // Static paths must come before /:id
  router.get(
    '/banks',
    validateRequest({ query: banksQuerySchema }),
    async (req, res, next) => {
      try {
        const country = String(req.query.country ?? 'NG');
        const result = await service.listBanks(country);
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/resolve-account',
    requireActiveAccount,
    validateRequest({ body: resolveAccountSchema }),
    async (req, res, next) => {
      try {
        const result = await service.resolveAccount(req.body);
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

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
    validateRequest({ body: createBeneficiarySchema }),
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

  router.get(
    '/:id',
    validateRequest({ params: beneficiaryIdParamsSchema }),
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

  router.patch(
    '/:id',
    requireActiveAccount,
    validateRequest({
      params: beneficiaryIdParamsSchema,
      body: updateBeneficiarySchema,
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
    validateRequest({ params: beneficiaryIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.remove(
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
