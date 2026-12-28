import { AccountStatus, KycStatus, PrismaClient } from '@prisma/client';
import { NextFunction, Request, Response } from 'express';
import { ForbiddenError, UnauthorizedError } from '../shared/errors';

/**
 * Enforces that the authenticated customer's account is ACTIVE (not RESTRICTED
 * or SUSPENDED) before performing transactional or write-sensitive actions.
 */
export function createRequireActiveAccount(prisma: PrismaClient) {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      if (!req.auth) {
        throw new UnauthorizedError();
      }
      const user = await prisma.user.findUnique({
        where: { id: req.auth.userId },
        select: { accountStatus: true },
      });
      if (!user) {
        throw new UnauthorizedError();
      }
      if (user.accountStatus === AccountStatus.SUSPENDED) {
        throw new ForbiddenError('Account is suspended', 'ACCOUNT_SUSPENDED');
      }
      if (user.accountStatus === AccountStatus.RESTRICTED) {
        throw new ForbiddenError(
          'Your account is currently restricted. Please contact support.',
          'ACCOUNT_RESTRICTED'
        );
      }
      next();
    } catch (error) {
      next(error);
    }
  };
}

/**
 * Enforces that the authenticated customer has APPROVED identity verification
 * and an ACTIVE account.
 */
export function createRequireApprovedKyc(prisma: PrismaClient) {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      if (!req.auth) {
        throw new UnauthorizedError();
      }
      const user = await prisma.user.findUnique({
        where: { id: req.auth.userId },
        select: { accountStatus: true, kycStatus: true },
      });
      if (!user) {
        throw new UnauthorizedError();
      }
      if (user.accountStatus !== AccountStatus.ACTIVE) {
        throw new ForbiddenError(
          'Your account is not active for this action.',
          'ACCOUNT_RESTRICTED'
        );
      }
      if (user.kycStatus !== KycStatus.APPROVED) {
        throw new ForbiddenError(
          'Identity verification must be approved before proceeding.',
          'KYC_REQUIRED'
        );
      }
      next();
    } catch (error) {
      next(error);
    }
  };
}
