import { KycStatus } from '@prisma/client';
import { describe, expect, it } from 'vitest';
import {
  computeCorridorFee,
  dailyLimitForKycStatus,
  findCorridor,
  GB_TO_NG_CORRIDOR,
} from '../src/config/corridors';
import { formatRationalRate } from '../src/providers/fx/fx.provider';
import { MockFxProvider } from '../src/providers/fx/mockFx.provider';

describe('Corridor config & Quote calculations (unit)', () => {
  it('resolves GB -> NG live corridor and rejects unsupported ones', () => {
    expect(findCorridor('gbp', 'ngn')?.id).toBe('GB_NG');
    expect(findCorridor('USD', 'NGN')).toBeNull();
  });

  it('computes flat + percentage fees with floor and cap in pence', () => {
    // £1.00 (100p): 1.49% = 1p + 99p = 100p
    expect(computeCorridorFee(100n, GB_TO_NG_CORRIDOR.fee)).toBe(100n);
    // £50.00 (5000p): 74.5p -> 75p + 99p = 174p
    expect(computeCorridorFee(5_000n, GB_TO_NG_CORRIDOR.fee)).toBe(174n);
    // £5,000.00 (500000p): 7450p + 99p = 7549p -> capped at maxFee 1999p (£19.99)
    expect(computeCorridorFee(500_000n, GB_TO_NG_CORRIDOR.fee)).toBe(1_999n);
    // Zero floor check
    expect(computeCorridorFee(0n, GB_TO_NG_CORRIDOR.fee)).toBe(99n);
  });

  it('applies KYC-tier daily limits', () => {
    expect(dailyLimitForKycStatus(GB_TO_NG_CORRIDOR, KycStatus.NOT_STARTED)).toBe(
      100_000n
    );
    expect(dailyLimitForKycStatus(GB_TO_NG_CORRIDOR, KycStatus.APPROVED)).toBe(
      1_000_000n
    );
  });

  it('formats rational FX rates without floating point error', () => {
    expect(formatRationalRate(19_052_500n, 10_000n, 4)).toBe('1905.2500');
    expect(formatRationalRate(19_052_500n, 10_000n, 2)).toBe('1905.25');
  });

  it('MockFxProvider explicitly marks rates as simulated', async () => {
    const fx = new MockFxProvider();
    const rate = await fx.getRate('GBP', 'NGN');
    expect(rate.isSimulated).toBe(true);
    expect(rate.rateSource).toBe('mock_gbp_ngn_reference');
    expect(rate.disclaimer).toMatch(/Simulated mock/i);
  });
});
