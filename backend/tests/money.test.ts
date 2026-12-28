import { describe, expect, it } from 'vitest';
import {
  computeBasisPointsFee,
  convertMinorUnits,
  divideRoundHalfUp,
} from '../src/shared/money';

describe('Minor-unit money arithmetic', () => {
  it('rounds half-up without floating point drift', () => {
    expect(divideRoundHalfUp(5n, 2n)).toBe(3n);
    expect(divideRoundHalfUp(4n, 2n)).toBe(2n);
    expect(divideRoundHalfUp(1n, 2n)).toBe(1n);
    expect(divideRoundHalfUp(1n, 3n)).toBe(0n);
  });

  it('computes basis-points fees accurately in pence', () => {
    // 1.49% (149 bps) of £100.00 (10,000 pence) = 149 pence
    expect(computeBasisPointsFee(10_000n, 149)).toBe(149n);
    // 1.49% of £50.00 (5,000 pence) = 74.5 -> rounds half-up to 75 pence
    expect(computeBasisPointsFee(5_000n, 149)).toBe(75n);
  });

  it('converts GBP pence to NGN kobo via rational rate', () => {
    // £50.00 (5,000 pence) at 1 GBP = 1,905.2500 NGN (19052500 / 10000)
    // Expected NGN: 50 * 1905.25 = 95,262.50 NGN = 9,526,250 kobo
    const ngnKobo = convertMinorUnits({
      amountMinor: 5_000n,
      sourceCurrency: 'GBP',
      targetCurrency: 'NGN',
      rateNum: 19_052_500n,
      rateDen: 10_000n,
    });
    expect(ngnKobo).toBe(9_526_250n);
  });
});
