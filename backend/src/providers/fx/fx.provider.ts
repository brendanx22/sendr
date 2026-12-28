import { SupportedCurrency } from '../../shared/money';

export interface FxRateQuote {
  sourceCurrency: SupportedCurrency;
  destinationCurrency: SupportedCurrency;
  /** Rational rate: destination major units per 1 source major unit = rateNum / rateDen */
  rateNum: bigint;
  rateDen: bigint;
  /** Exact fixed-scale decimal representation for DB/audit storage */
  rateDecimal: string;
  rateSource: string;
  isSimulated: boolean;
  disclaimer: string;
  fetchedAt: Date;
}

export interface FxProvider {
  getRate(
    sourceCurrency: SupportedCurrency,
    destinationCurrency: SupportedCurrency
  ): Promise<FxRateQuote>;
}

/**
 * Formats rateNum / rateDen cleanly to 4 decimal places using BigInt only.
 */
export function formatRationalRate(
  rateNum: bigint,
  rateDen: bigint,
  decimals = 4
): string {
  const scale = 10n ** BigInt(decimals);
  const scaled = (2n * rateNum * scale + rateDen) / (2n * rateDen);
  const whole = scaled / scale;
  const frac = (scaled % scale).toString().padStart(decimals, '0');
  return `${whole.toString()}.${frac}`;
}
