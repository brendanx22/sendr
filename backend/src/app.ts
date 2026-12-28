import path from 'node:path';
import { PrismaClient } from '@prisma/client';
import cors from 'cors';
import express, { Express } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { Logger } from 'pino';
import pinoHttp from 'pino-http';
import swaggerUi from 'swagger-ui-express';
import { Env } from './config/env';
import { buildOpenApiSpec } from './docs/openapi';
import { createRequireActiveAccount, createRequireApprovedKyc } from './middleware/accountRestrictions';
import { createRequireAuth } from './middleware/auth';
import { createErrorHandler, notFoundHandler } from './middleware/errorHandler';
import { requestContext } from './middleware/requestContext';
import { createAdminRouter } from './modules/admin/admin.routes';
import { AdminService } from './modules/admin/admin.service';
import { createAuthRouter } from './modules/auth/auth.routes';
import { AuthService } from './modules/auth/auth.service';
import { createBeneficiariesRouter } from './modules/beneficiaries/beneficiaries.routes';
import { BeneficiariesService } from './modules/beneficiaries/beneficiaries.service';
import {
  createFundingSourcesRouter,
  createWalletRouter,
} from './modules/funding/funding.routes';
import { FundingService } from './modules/funding/funding.service';
import { createHealthRouter } from './modules/health/health.routes';
import { createKycRouter } from './modules/kyc/kyc.routes';
import { KycService } from './modules/kyc/kyc.service';
import { LedgerService } from './modules/ledger/ledger.service';
import { ReconciliationService } from './modules/ledger/reconciliation.service';
import { createNotificationsRouter } from './modules/notifications/notifications.routes';
import { NotificationsService } from './modules/notifications/notifications.service';
import { createQuotesRouter } from './modules/quotes/quotes.routes';
import { QuotesService } from './modules/quotes/quotes.service';
import { createRecurringRouter } from './modules/recurring/recurring.routes';
import { RecurringService } from './modules/recurring/recurring.service';
import { createSupportRouter } from './modules/support/support.routes';
import { SupportService } from './modules/support/support.service';
import { createTransfersRouter } from './modules/transfers/transfers.routes';
import { TransfersService } from './modules/transfers/transfers.service';
import { createUsersRouter } from './modules/users/users.routes';
import { UsersService } from './modules/users/users.service';
import { createWebhooksRouter } from './modules/webhooks/webhooks.routes';
import { WebhooksService } from './modules/webhooks/webhooks.service';
import { FxProvider } from './providers/fx/fx.provider';
import { MockFxProvider } from './providers/fx/mockFx.provider';
import { KycProvider } from './providers/kyc/kyc.provider';
import { MockKycProvider } from './providers/kyc/mockKyc.provider';
import { PaymentProvider } from './providers/payments/payment.provider';
import { MockPaymentProvider } from './providers/payments/mockPayment.provider';
import { BankLookupProvider } from './providers/payout/bankLookup.provider';
import { MockBankLookupProvider } from './providers/payout/mockBankLookup.provider';
import { PayoutProvider } from './providers/payout/payout.provider';
import { MockPayoutProvider } from './providers/payout/mockPayout.provider';
import { Mailer, SmtpMailer } from './shared/mailer';
import { sendSuccess } from './shared/response';

declare global {
  namespace Express {
    interface Request {
      rawBody?: Buffer;
    }
  }
}

export interface AppDependencies {
  env: Env;
  logger: Logger;
  checkDb: () => Promise<boolean>;
  prisma?: PrismaClient;
  mailer?: Mailer;
  kycProvider?: KycProvider;
  bankLookupProvider?: BankLookupProvider;
  fxProvider?: FxProvider;
  paymentProvider?: PaymentProvider;
  payoutProvider?: PayoutProvider;
}

export function createApp(deps: AppDependencies): Express {
  const { env, logger, checkDb, prisma } = deps;
  const app = express();

  app.disable('x-powered-by');
  app.set('trust proxy', 1);

  app.use(requestContext);
  app.use(
    helmet({
      // Allow Swagger UI assets to render cleanly on /docs in development
      contentSecurityPolicy: env.NODE_ENV === 'production',
    })
  );

  const allowedOrigins = env.CORS_ORIGIN.split(',')
    .map((o) => o.trim())
    .filter(Boolean);

  app.use(
    cors({
      origin: allowedOrigins.length > 0 ? allowedOrigins : false,
      credentials: true,
    })
  );

  app.use(
    rateLimit({
      windowMs: env.RATE_LIMIT_WINDOW_MS,
      max: env.RATE_LIMIT_MAX,
      standardHeaders: true,
      legacyHeaders: false,
      skip: () => env.NODE_ENV === 'test',
      message: {
        success: false,
        error: {
          code: 'RATE_LIMITED',
          message: 'Too many requests, please try again later.',
        },
      },
    })
  );

  app.use(
    express.json({
      limit: '1mb',
      verify: (req, _res, buf) => {
        (req as express.Request).rawBody = buf;
      },
    })
  );
  app.use(express.urlencoded({ extended: false, limit: '1mb' }));

  app.use(
    pinoHttp({
      logger,
      customProps: (_req, res) => ({
        requestId: res.locals.requestId,
      }),
      autoLogging: env.NODE_ENV !== 'test',
    })
  );

  // Health & Readiness
  app.use('/health', createHealthRouter({ checkDb, simulationMode: env.SIMULATION_MODE }));

  // OpenAPI / Swagger documentation
  const openApiSpec = buildOpenApiSpec(env.API_PREFIX);
  app.get('/openapi.json', (_req, res) => {
    res.json(openApiSpec);
  });
  app.use('/docs', swaggerUi.serve, swaggerUi.setup(openApiSpec));

  // Versioned API root
  app.get(env.API_PREFIX, (_req, res) => {
    sendSuccess(res, {
      name: env.APP_NAME,
      version: '0.1.0',
      corridor: 'GB->NG',
      simulationMode: env.SIMULATION_MODE,
      docsUrl: '/docs',
    });
  });

  if (prisma) {
    const mailer = deps.mailer ?? new SmtpMailer(env, logger);
    const kycProvider = deps.kycProvider ?? new MockKycProvider();
    const bankLookupProvider = deps.bankLookupProvider ?? new MockBankLookupProvider();
    const fxProvider = deps.fxProvider ?? new MockFxProvider();
    const paymentProvider = deps.paymentProvider ?? new MockPaymentProvider();
    const payoutProvider = deps.payoutProvider ?? new MockPayoutProvider();

    const requireAuth = createRequireAuth(prisma, env.JWT_ACCESS_SECRET);
    const requireActiveAccount = createRequireActiveAccount(prisma);
    const requireApprovedKyc = createRequireApprovedKyc(prisma);

    const authService = new AuthService(prisma, env, mailer);
    const usersService = new UsersService(prisma);
    const kycService = new KycService(prisma, kycProvider, env.SIMULATION_MODE);
    const beneficiariesService = new BeneficiariesService(prisma, bankLookupProvider);
    const quotesService = new QuotesService(prisma, fxProvider);
    const ledgerService = new LedgerService();
    const notificationsService = new NotificationsService(prisma, mailer, logger);
    const transfersService = new TransfersService(
      prisma,
      quotesService,
      usersService,
      ledgerService,
      paymentProvider,
      payoutProvider,
      notificationsService
    );
    const webhooksService = new WebhooksService(
      prisma,
      transfersService,
      env.WEBHOOK_SIGNING_SECRET
    );
    const supportService = new SupportService(prisma);
    const fundingService = new FundingService(prisma);
    const recurringService = new RecurringService(prisma);
    const adminService = new AdminService(prisma, transfersService);
    const reconciliationService = new ReconciliationService(prisma, env.SIMULATION_MODE);

    app.use(
      `${env.API_PREFIX}/auth`,
      createAuthRouter(authService, requireAuth, env.NODE_ENV !== 'test')
    );
    app.use(`${env.API_PREFIX}/me`, createUsersRouter(usersService, requireAuth));
    app.use(`${env.API_PREFIX}/kyc`, createKycRouter(kycService, requireAuth));
    app.use(
      `${env.API_PREFIX}/beneficiaries`,
      createBeneficiariesRouter(
        beneficiariesService,
        requireAuth,
        requireActiveAccount
      )
    );
    app.use(
      `${env.API_PREFIX}/funding-sources`,
      createFundingSourcesRouter(
        fundingService,
        requireAuth,
        requireActiveAccount
      )
    );
    app.use(
      `${env.API_PREFIX}/wallet`,
      createWalletRouter(fundingService, requireAuth, requireActiveAccount)
    );
    app.use(
      `${env.API_PREFIX}/recurring`,
      createRecurringRouter(recurringService, requireAuth, requireActiveAccount)
    );
    app.use(
      `${env.API_PREFIX}/quotes`,
      createQuotesRouter(quotesService, requireAuth, requireActiveAccount)
    );
    app.use(
      `${env.API_PREFIX}/transfers`,
      createTransfersRouter(transfersService, requireAuth, requireApprovedKyc)
    );
    app.use(
      `${env.API_PREFIX}/notifications`,
      createNotificationsRouter(notificationsService, requireAuth)
    );
    app.use(
      `${env.API_PREFIX}/webhooks`,
      createWebhooksRouter(webhooksService)
    );
    app.use(
      `${env.API_PREFIX}/support`,
      createSupportRouter(supportService, requireAuth)
    );
    app.use(
      `${env.API_PREFIX}/admin`,
      createAdminRouter(adminService, reconciliationService, requireAuth)
    );
  }

  // Lightweight internal operations console (tokens kept in JS memory only)
  const publicDir = path.resolve(__dirname, '../public');
  app.get('/admin', (_req, res) => {
    res.sendFile(path.join(publicDir, 'admin.html'));
  });
  app.get('/admin/admin.js', (_req, res) => {
    res.sendFile(path.join(publicDir, 'admin.js'));
  });

  app.use(notFoundHandler);
  app.use(createErrorHandler(logger, env.NODE_ENV === 'production'));

  return app;
}
