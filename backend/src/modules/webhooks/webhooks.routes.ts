import { Request, Router } from 'express';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import {
  webhookPayloadSchema,
  webhookProviderParamsSchema,
} from './webhooks.schemas';
import { WebhooksService } from './webhooks.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createWebhooksRouter(service: WebhooksService): Router {
  const router = Router();

  router.post(
    '/:provider',
    validateRequest({
      params: webhookProviderParamsSchema,
      body: webhookPayloadSchema,
    }),
    async (req, res, next) => {
      try {
        const rawBody = req.rawBody ?? Buffer.from(JSON.stringify(req.body));
        const result = await service.handleProviderEvent({
          provider: req.params.provider as 'mock_payment' | 'mock_payout',
          rawBody,
          timestampHeader: req.header('x-sendr-timestamp'),
          signatureHeader: req.header('x-sendr-signature'),
          payload: req.body,
          meta: extractMeta(req, res.locals.requestId as string | undefined),
        });
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  return router;
}
