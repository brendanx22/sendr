import { Prisma } from '@prisma/client';
import { NextFunction, Request, Response } from 'express';
import { Logger } from 'pino';
import { ZodError } from 'zod';
import { AppError, NotFoundError } from '../shared/errors';

export function notFoundHandler(req: Request, _res: Response, next: NextFunction): void {
  next(new NotFoundError(`Route not found: ${req.method} ${req.originalUrl}`, 'ROUTE_NOT_FOUND'));
}

export function createErrorHandler(logger: Logger, isProduction: boolean) {
  return (
    err: unknown,
    req: Request,
    res: Response,
    _next: NextFunction
  ): void => {
    const requestId = res.locals.requestId as string | undefined;

    if (err instanceof AppError) {
      if (err.statusCode >= 500) {
        logger.error({ err, requestId, path: req.originalUrl }, err.message);
      } else {
        logger.warn({ code: err.code, requestId, path: req.originalUrl }, err.message);
      }

      res.status(err.statusCode).json({
        success: false,
        error: {
          code: err.code,
          message: err.message,
          ...(err.details !== undefined ? { details: err.details } : {}),
        },
        meta: {
          requestId,
          simulationMode: true,
          timestamp: new Date().toISOString(),
        },
      });
      return;
    }

    if (err instanceof ZodError) {
      res.status(400).json({
        success: false,
        error: {
          code: 'VALIDATION_ERROR',
          message: 'Request validation failed',
          details: err.issues.map((issue) => ({
            path: issue.path.join('.'),
            message: issue.message,
          })),
        },
        meta: {
          requestId,
          simulationMode: true,
          timestamp: new Date().toISOString(),
        },
      });
      return;
    }

    if (err instanceof SyntaxError && 'body' in err) {
      res.status(400).json({
        success: false,
        error: {
          code: 'INVALID_JSON',
          message: 'Malformed JSON request body',
        },
        meta: {
          requestId,
          simulationMode: true,
          timestamp: new Date().toISOString(),
        },
      });
      return;
    }

    if (err instanceof Prisma.PrismaClientKnownRequestError) {
      if (err.code === 'P2002') {
        res.status(409).json({
          success: false,
          error: {
            code: 'UNIQUE_CONSTRAINT_VIOLATION',
            message: 'A record with this unique value already exists',
          },
          meta: {
            requestId,
            simulationMode: true,
            timestamp: new Date().toISOString(),
          },
        });
        return;
      }
      if (err.code === 'P2025') {
        res.status(404).json({
          success: false,
          error: {
            code: 'RECORD_NOT_FOUND',
            message: 'Requested record was not found',
          },
          meta: {
            requestId,
            simulationMode: true,
            timestamp: new Date().toISOString(),
          },
        });
        return;
      }
    }

    logger.error({ err, requestId, path: req.originalUrl }, 'Unhandled server error');

    res.status(500).json({
      success: false,
      error: {
        code: 'INTERNAL_SERVER_ERROR',
        message: isProduction
          ? 'An unexpected error occurred'
          : err instanceof Error
            ? err.message
            : 'An unexpected error occurred',
      },
      meta: {
        requestId,
        simulationMode: true,
        timestamp: new Date().toISOString(),
      },
    });
  };
}
