import { createApp } from './app';
import { getEnv } from './config/env';
import { createLogger } from './config/logger';
import { checkDatabaseConnection, disconnectPrisma, getPrisma } from './config/prisma';

async function bootstrap(): Promise<void> {
  const env = getEnv();
  const logger = createLogger(env.LOG_LEVEL);
  const prisma = getPrisma();

  const app = createApp({
    env,
    logger,
    prisma,
    checkDb: () => checkDatabaseConnection(prisma),
  });

  const server = app.listen(env.PORT, () => {
    logger.info(
      {
        port: env.PORT,
        env: env.NODE_ENV,
        simulationMode: env.SIMULATION_MODE,
        apiPrefix: env.API_PREFIX,
      },
      `${env.APP_NAME} listening on http://localhost:${env.PORT} (docs: /docs)`
    );
  });

  const shutdown = async (signal: string): Promise<void> => {
    logger.info({ signal }, 'Shutting down gracefully...');
    server.close(async () => {
      await disconnectPrisma();
      logger.info('Shutdown complete');
      process.exit(0);
    });
  };

  process.on('SIGINT', () => void shutdown('SIGINT'));
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
}

void bootstrap();
