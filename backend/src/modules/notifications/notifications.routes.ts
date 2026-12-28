import { Router } from 'express';
import { z } from 'zod';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { NotificationsService } from './notifications.service';

const notificationIdParamsSchema = z.object({
  id: z.string().uuid('Invalid notification ID'),
});

export function createNotificationsRouter(
  service: NotificationsService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>
): Router {
  const router = Router();
  router.use(requireAuth);

  router.get('/', async (req, res, next) => {
    try {
      const items = await service.list(req.auth!.userId);
      sendSuccess(res, items);
    } catch (error) {
      next(error);
    }
  });

  router.post('/read-all', async (req, res, next) => {
    try {
      const result = await service.markAllRead(req.auth!.userId);
      sendSuccess(res, result);
    } catch (error) {
      next(error);
    }
  });

  router.patch(
    '/:id/read',
    validateRequest({ params: notificationIdParamsSchema }),
    async (req, res, next) => {
      try {
        const result = await service.markRead(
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
