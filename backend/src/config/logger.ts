import pino, { Logger } from 'pino';

export function createLogger(level = 'info'): Logger {
  return pino({
    level,
    redact: {
      paths: [
        'req.headers.authorization',
        'req.headers.cookie',
        '*.password',
        '*.passwordHash',
        '*.pin',
        '*.pinHash',
        '*.token',
        '*.refreshToken',
        '*.accessToken',
        '*.secret',
      ],
      censor: '[REDACTED]',
    },
    base: {
      service: 'sendr-backend',
    },
    timestamp: pino.stdTimeFunctions.isoTime,
  });
}
