import { Response } from 'express';

export interface SuccessEnvelope<T> {
  success: true;
  data: T;
  meta: {
    requestId?: string;
    simulationMode: boolean;
    timestamp: string;
  };
}

export function sendSuccess<T>(
  res: Response,
  data: T,
  statusCode = 200
): Response<SuccessEnvelope<T>> {
  const requestId = res.locals.requestId as string | undefined;
  return res.status(statusCode).json({
    success: true,
    data,
    meta: {
      requestId,
      simulationMode: true,
      timestamp: new Date().toISOString(),
    },
  });
}
