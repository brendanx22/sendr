import { BadRequestError } from '../../shared/errors';
import { SupportedCurrency } from '../../shared/money';
import { formatRationalRate, FxProvider, FxRateQuote } from './fx.provider';

export const MOCK_RATE_DISCLAIMER =
  'Simulated mock exchange rate for pre-launch testing only. Not a live market or settlement rate.';

/**
 * Mock GBP -> NGN exchange-rate provider for pre-launch testing.
 * Uses exact rational integer ratios (no IEEE-754 floats).
 */
export class MockFxProvider implements FxProvider {
  private readonly rateNum: bigint;
  private readonly rateDen: bigint;

  constructor(rateNum = 19_052_500n, rateDen = 10_000n) {
    if (rateNum <= 0n || rateDen <= 0n) {
      throw new Error('Mock FX rate numerator and denominator must be positive');
    }
    this.rateNum = rateNum;
    this.rateDen = rateDen;
  }

  async getRate(
    sourceCurrency: SupportedCurrency,
    destinationCurrency: SupportedCurrency
  ): Promise<FxRateQuote> {
    if (sourceCurrency !== 'GBP' || destinationCurrency !== 'NGN') {
      throw new BadRequestError(
        `Unsupported currency corridor: ${sourceCurrency} -> ${destinationCurrency}`,
        'UNSUPPORTED_CORRIDOR'
      );
    }

    return {
      sourceCurrency,
      destinationCurrency,
      rateNum: this.rateNum,
      rateDen: this.rateDen,
      rateDecimal: formatRationalRate(this.rateNum, this.rateDen, 4),
      rateSource: 'mock_gbp_ngn_reference',
      isSimulated: true,
      disclaimer: MOCK_RATE_DISCLAIMER,
      fetchedAt: new Date(),
    };
  }
}
