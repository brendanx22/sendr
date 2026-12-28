import { AccountStatus, CaseStatus, KycStatus, TransferStatus, UserRole } from '@prisma/client';
import { Request, Router } from 'express';
import { requireRole } from '../../middleware/auth';
import { validateRequest } from '../../middleware/validate';
import { sendSuccess } from '../../shared/response';
import { RequestMeta } from '../auth/auth.service';
import { ReconciliationService } from '../ledger/reconciliation.service';
import {
  adminSupportQuerySchema,
  adminTransfersQuerySchema,
  adminUsersQuerySchema,
  auditEventsQuerySchema,
  kycCheckParamSchema,
  kycDecisionSchema,
  resolveRiskCaseSchema,
  updateSupportCaseSchema,
  updateUserStatusSchema,
  uuidParamSchema,
} from './admin.schemas';
import { AdminService } from './admin.service';

function extractMeta(req: Request, requestId?: string): RequestMeta {
  return {
    ipAddress: req.ip,
    userAgent: req.header('user-agent') ?? undefined,
    requestId,
  };
}

export function createAdminRouter(
  service: AdminService,
  reconciliationService: ReconciliationService,
  requireAuth: ReturnType<typeof import('../../middleware/auth').createRequireAuth>
): Router {
  const router = Router();

  router.use(requireAuth);
  router.use(requireRole(UserRole.ADMIN, UserRole.COMPLIANCE));

  router.get(
    '/users',
    validateRequest({ query: adminUsersQuerySchema }),
    async (req, res, next) => {
      try {
        const users = await service.listUsers({
          accountStatus: req.query.accountStatus as AccountStatus | undefined,
          kycStatus: req.query.kycStatus as KycStatus | undefined,
          search: req.query.search as string | undefined,
          limit: Number(req.query.limit ?? 50),
        });
        sendSuccess(res, users);
      } catch (error) {
        next(error);
      }
    }
  );

  router.patch(
    '/users/:id/status',
    requireRole(UserRole.ADMIN),
    validateRequest({ params: uuidParamSchema, body: updateUserStatusSchema }),
    async (req, res, next) => {
      try {
        const user = await service.updateUserStatus(
          req.auth!.userId,
          req.auth!.role,
          String(req.params.id),
          req.body.accountStatus,
          req.body.reason,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, user);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get(
    '/transfers',
    validateRequest({ query: adminTransfersQuerySchema }),
    async (req, res, next) => {
      try {
        const transfers = await service.listTransfers({
          status: req.query.status as TransferStatus | undefined,
          userId: req.query.userId as string | undefined,
          reference: req.query.reference as string | undefined,
          limit: Number(req.query.limit ?? 50),
        });
        sendSuccess(res, transfers);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get('/reviews', async (_req, res, next) => {
    try {
      const queues = await service.getReviewQueues();
      sendSuccess(res, queues);
    } catch (error) {
      next(error);
    }
  });

  router.post(
    '/reviews/:id/resolve',
    validateRequest({ params: uuidParamSchema, body: resolveRiskCaseSchema }),
    async (req, res, next) => {
      try {
        const result = await service.resolveRiskCase(
          req.auth!.userId,
          req.auth!.role,
          String(req.params.id),
          req.body.decision,
          req.body.notes,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.post(
    '/kyc/:checkId/decision',
    validateRequest({ params: kycCheckParamSchema, body: kycDecisionSchema }),
    async (req, res, next) => {
      try {
        const result = await service.decideKycCheck(
          req.auth!.userId,
          req.auth!.role,
          String(req.params.checkId),
          req.body.decision,
          req.body.reason,
          extractMeta(req, res.locals.requestId as string | undefined)
        );
        sendSuccess(res, result);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get(
    '/support',
    validateRequest({ query: adminSupportQuerySchema }),
    async (req, res, next) => {
      try {
        const cases = await service.listSupportCases({
          status: req.query.status as CaseStatus | undefined,
          limit: Number(req.query.limit ?? 50),
        });
        sendSuccess(res, cases);
      } catch (error) {
        next(error);
      }
    }
  );

  router.patch(
    '/support/:id',
    validateRequest({ params: uuidParamSchema, body: updateSupportCaseSchema }),
    async (req, res, next) => {
      try {
        const result = await service.updateSupportCase(
          req.auth!.userId,
          req.auth!.role,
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

  router.get(
    '/audit-events',
    validateRequest({ query: auditEventsQuerySchema }),
    async (req, res, next) => {
      try {
        const events = await service.listAuditEvents({
          action: req.query.action as string | undefined,
          actorUserId: req.query.actorUserId as string | undefined,
          targetType: req.query.targetType as string | undefined,
          limit: Number(req.query.limit ?? 50),
        });
        sendSuccess(res, events);
      } catch (error) {
        next(error);
      }
    }
  );

  router.get('/reconciliation', async (_req, res, next) => {
    try {
      const report = await reconciliationService.runReconciliation();
      sendSuccess(res, report);
    } catch (error) {
      next(error);
    }
  });

  return router;
}
