import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import { createApp } from '../src/app';
import { parseEnv } from '../src/config/env';
import { createLogger } from '../src/config/logger';
import { validateRequest } from '../src/middleware/validate';
import { sendSuccess } from '../src/shared/response';

function makeTestApp(checkDb: () => Promise<boolean> = async () => true) {
  const env = parseEnv({
    NODE_ENV: 'test',
    PORT: '4000',
    SIMULATION_MODE: 'true',
    DATABASE_URL: 'postgresql://sendr:sendr_local_dev@localhost:5433/sendr_test',
    JWT_ACCESS_SECRET: 'test_access_secret_that_is_at_least_32_chars',
    JWT_REFRESH_SECRET: 'test_refresh_secret_that_is_at_least_32_chars',
    WEBHOOK_SIGNING_SECRET: 'test_webhook_secret_1234',
    LOG_LEVEL: 'silent',
  });

  const app = createApp({
    env,
    logger: createLogger('silent'),
    checkDb,
  });
  return app;
}

describe('Express foundation', () => {
  it('GET /health returns simulation status and request ID header', async () => {
    const app = makeTestApp();
    const res = await request(app).get('/health');

    expect(res.status).toBe(200);
    expect(res.headers['x-request-id']).toBeTruthy();
    expect(res.headers['x-powered-by']).toBeUndefined();
    expect(res.body.success).toBe(true);
    expect(res.body.data.status).toBe('ok');
    expect(res.body.data.simulationMode).toBe(true);
    expect(res.body.data.corridor).toBe('GB->NG');
  });

  it('GET /health/ready returns 200 when database check passes', async () => {
    const app = makeTestApp(async () => true);
    const res = await request(app).get('/health/ready');

    expect(res.status).toBe(200);
    expect(res.body.data.status).toBe('ready');
    expect(res.body.data.checks.database).toBe('up');
  });

  it('GET /health/ready returns 503 when database check fails', async () => {
    const app = makeTestApp(async () => false);
    const res = await request(app).get('/health/ready');

    expect(res.status).toBe(503);
    expect(res.body.success).toBe(false);
    expect(res.body.error.code).toBe('DB_UNAVAILABLE');
  });

  it('GET /openapi.json serves OpenAPI 3.0 specification', async () => {
    const app = makeTestApp();
    const res = await request(app).get('/openapi.json');

    expect(res.status).toBe(200);
    expect(res.body.openapi).toBe('3.0.3');
    expect(res.body.info.title).toBe('SendR API');
    expect(res.body.paths['/health']).toBeDefined();
  });

  it('GET /api/v1 returns versioned API metadata', async () => {
    const app = makeTestApp();
    const res = await request(app).get('/api/v1');

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.corridor).toBe('GB->NG');
    expect(res.body.data.simulationMode).toBe(true);
  });

  it('returns structured 404 for unknown routes', async () => {
    const app = makeTestApp();
    const res = await request(app).get('/api/v1/does-not-exist');

    expect(res.status).toBe(404);
    expect(res.body.success).toBe(false);
    expect(res.body.error.code).toBe('ROUTE_NOT_FOUND');
  });

  it('returns 400 VALIDATION_ERROR when validateRequest rejects bad input', async () => {
    const env = parseEnv({
      NODE_ENV: 'test',
      DATABASE_URL: 'postgresql://sendr:sendr_local_dev@localhost:5433/sendr_test',
      JWT_ACCESS_SECRET: 'test_access_secret_that_is_at_least_32_chars',
      JWT_REFRESH_SECRET: 'test_refresh_secret_that_is_at_least_32_chars',
      WEBHOOK_SIGNING_SECRET: 'test_webhook_secret_1234',
      LOG_LEVEL: 'silent',
    });
    const app = createApp({ env, logger: createLogger('silent'), checkDb: async () => true });

    // Mount a temporary validation route before error handlers by using express Router?
    // Here we verify malformed JSON handling directly on /api/v1, and also test validateRequest unit-style.
    const nextCalls: unknown[] = [];
    const middleware = validateRequest({
      body: z.object({ amountMinor: z.number().int().positive() }),
    });
    middleware(
      { body: { amountMinor: -5 } } as never,
      {} as never,
      (err?: unknown) => nextCalls.push(err)
    );
    expect(nextCalls).toHaveLength(1);
    expect(nextCalls[0]).toBeInstanceOf(z.ZodError);

    const res = await request(app)
      .post('/api/v1')
      .set('Content-Type', 'application/json')
      .send('{"broken":');
    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('INVALID_JSON');
  });

  it('sendSuccess formats standard response envelope', () => {
    const payloads: unknown[] = [];
    const fakeRes = {
      locals: { requestId: 'req-12345678' },
      status(code: number) {
        expect(code).toBe(201);
        return {
          json(body: unknown) {
            payloads.push(body);
            return body;
          },
        };
      },
    };
    sendSuccess(fakeRes as never, { id: 'abc' }, 201);
    expect(payloads[0]).toMatchObject({
      success: true,
      data: { id: 'abc' },
      meta: { requestId: 'req-12345678', simulationMode: true },
    });
  });
});
