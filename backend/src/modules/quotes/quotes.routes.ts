import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  createQuoteSchema,
  quoteIdParamsSchema,
  quoteRateQuerySchema,
} from './quotes.schemas';
import { QuotesService } from './quotes.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createQuotesRouter(
  service: QuotesService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>,
  requireActiveAccount: ReturnType<
    typeof import('../../middleware/accountRestrictions').createRequireActiveAccount
  >
): Router {
  const router = Router();

  router.use(requireAuth);

  // Static /rate route before /:id
  router.get(
    '/rate',
    validateRequest({ query: quoteRateQuerySchema }),
    async (req, res, next) => {
      try {
        const sourceCurrency = String(req.query.sourceCurrency ?? 'GBP');
        const destinationCurrency = String(req.query.destinationCurrency ?? 'NGN');
        const result = await service.getRateAndLimits(req.auth!.userId, {
          sourceCurrency,
          destinationCurrency,
        });
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/',
    requireActiveAccount,
    validateRequest({ body: createQuoteSchema }),
    async (req, res, next) => {
      try {
        const result = await service.createQuote(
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
    validateRequest({ params: quoteIdParamsSchema }),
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

  return router;
}
