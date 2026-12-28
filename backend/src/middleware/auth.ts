import { AccountStatus, PrismaClient, UserRole } from '@prisma/client';
import { NextFunction, Request, Response } from 'express';
import { ForbiddenError, UnauthorizedError } from '../shared/errors';
import { verifyAccessToken } from '../shared/jwt';

export interface AuthContext {
  userId: string;
  sessionId: string;
  role: UserRole;
  email: string;
}

declare global {
  namespace Express {
    interface Request {
      auth?: AuthContext;
    }
  }
}

export function createRequireAuth(prisma: PrismaClient, accessSecret: string) {
  return async (req: Request, _res: Response, next: NextFunction): Promise<void> => {
    try {
      const header = req.header('authorization');
      if (!header || !header.startsWith('Bearer ')) {
        throw new UnauthorizedError('Missing or invalid Authorization header');
      }

      const token = header.slice('Bearer '.length).trim();
      if (!token) {
        throw new UnauthorizedError('Missing access token');
      }

      const payload = verifyAccessToken(token, accessSecret);

      const session = await prisma.session.findUnique({
        where: { id: payload.sid },
        include: {
          user: {
            select: {
              id: true,
              email: true,
              role: true,
              accountStatus: true,
            },
          },
        },
      });

      if (
        !session ||
        session.userId !== payload.sub ||
        session.revokedAt !== null ||
        session.expiresAt <= new Date()
      ) {
        throw new UnauthorizedError('Session is invalid or expired', 'SESSION_EXPIRED');
      }

      if (session.user.accountStatus === AccountStatus.SUSPENDED) {
        throw new ForbiddenError('Account is suspended', 'ACCOUNT_SUSPENDED');
      }

      req.auth = {
        userId: session.user.id,
        sessionId: session.id,
        role: session.user.role,
        email: session.user.email,
      };
      next();
    } catch (error) {
      next(error);
    }
  };
}

export function requireRole(...allowedRoles: UserRole[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.auth) {
      next(new UnauthorizedError());
      return;
    }
    if (!allowedRoles.includes(req.auth.role)) {
      next(new ForbiddenError('Insufficient permissions', 'FORBIDDEN_ROLE'));
      return;
    }
    next();
  };
}
