import { describe, expect, it } from 'vitest';
import { parseEnv } from '../src/config/env';

const baseRaw = {
  NODE_ENV: 'test',
  PORT: '4000',
  SIMULATION_MODE: 'true',
  DATABASE_URL: 'postgresql://sendr:sendr_local_dev@localhost:5433/sendr_test',
  JWT_ACCESS_SECRET: 'test_access_secret_that_is_at_least_32_chars',
  JWT_REFRESH_SECRET: 'test_refresh_secret_that_is_at_least_32_chars',
  WEBHOOK_SIGNING_SECRET: 'test_webhook_secret_1234',
};

describe('Environment configuration', () => {
  it('parses valid environment config', () => {
    const env = parseEnv(baseRaw);
    expect(env.PORT).toBe(4000);
    expect(env.SIMULATION_MODE).toBe(true);
  });

  it('blocks startup when SIMULATION_MODE is false', () => {
    expect(() =>
      parseEnv({
        ...baseRaw,
        SIMULATION_MODE: 'false',
      })
    ).toThrow(/SIMULATION_MODE=false is blocked/);
  });

  it('rejects short JWT secrets', () => {
    expect(() =>
      parseEnv({
        ...baseRaw,
        JWT_ACCESS_SECRET: 'too_short',
      })
    ).toThrow(/JWT_ACCESS_SECRET/);
  });
});
