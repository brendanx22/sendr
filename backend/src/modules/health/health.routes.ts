import { Router } from 'express';
import { ServiceUnavailableError } from '../../shared/errors';
import { sendSuccess } from '../../shared/response';

export interface HealthDependencies {
  checkDb: () => Promise<boolean>;
  simulationMode: boolean;
}

export function createHealthRouter(deps: HealthDependencies): Router {
  const router = Router();

  router.get('/', (_req, res) => {
    sendSuccess(res, {
      status: 'ok',
      service: 'sendr-backend',
      simulationMode: deps.simulationMode,
      corridor: 'GB->NG',
      uptimeSeconds: Math.floor(process.uptime()),
    });
  });

  router.get('/ready', async (_req, res, next) => {
    try {
      const dbOk = await deps.checkDb();
      if (!dbOk) {
        throw new ServiceUnavailableError(
          'Database connection is not ready',
          'DB_UNAVAILABLE'
        );
      }

      sendSuccess(res, {
        status: 'ready',
        checks: {
          database: 'up',
        },
        simulationMode: deps.simulationMode,
      });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
