import { randomUUID } from 'node:crypto';
import { NextFunction, Request, Response } from 'express';

const REQUEST_ID_HEADER = 'x-request-id';

export function requestContext(
  req: Request,
  res: Response,
  next: NextFunction
): void {
  const incoming = req.header(REQUEST_ID_HEADER);
  const requestId =
    incoming && /^[A-Za-z0-9_-]{8,64}$/.test(incoming)
      ? incoming
      : randomUUID();

  res.locals.requestId = requestId;
  res.setHeader(REQUEST_ID_HEADER, requestId);
  next();
}
