/**
 * Integer minor-unit money utilities.
 *
 * Financial amounts must never use IEEE-754 floating-point arithmetic.
 * - GBP is stored in pence (100 pence = £1.00, 2 minor-unit digits).
 * - NGN is stored in kobo (100 kobo = ₦1.00, 2 minor-unit digits).
 */

export const SUPPORTED_CURRENCIES = {
  GBP: { code: 'GBP', minorUnitDigits: 2, symbol: '£' },
  NGN: { code: 'NGN', minorUnitDigits: 2, symbol: '₦' },
} as const;

export type SupportedCurrency = keyof typeof SUPPORTED_CURRENCIES;

export function isSupportedCurrency(code: string): code is SupportedCurrency {
  return code in SUPPORTED_CURRENCIES;
}

export function assertSameCurrency(a: SupportedCurrency, b: SupportedCurrency): void {
  if (a !== b) {
    throw new Error(`Currency mismatch: ${a} vs ${b}`);
  }
}

export function pow10BigInt(digits: number): bigint {
  return 10n ** BigInt(digits);
}

/**
 * Half-up integer division for non-negative numerator and positive denominator.
 */
export function divideRoundHalfUp(numerator: bigint, denominator: bigint): bigint {
  if (denominator <= 0n) {
    throw new Error('Denominator must be positive');
  }
  if (numerator < 0n) {
    return -divideRoundHalfUp(-numerator, denominator);
  }
  return (2n * numerator + denominator) / (2n * denominator);
}

/**
 * Computes basis-points percentage (e.g. 149 bps = 1.49%) with round-half-up.
 */
export function computeBasisPointsFee(
  amountMinor: bigint,
  basisPoints: number
): bigint {
  if (amountMinor < 0n) {
    throw new Error('Amount cannot be negative');
  }
  if (!Number.isInteger(basisPoints) || basisPoints < 0) {
    throw new Error('Basis points must be a non-negative integer');
  }
  return divideRoundHalfUp(amountMinor * BigInt(basisPoints), 10_000n);
}

/**
 * Converts a source minor-unit amount using a rational exchange rate
 * (rateNum / rateDen in target-major per source-major units), rounding half-up
 * to target minor units.
 */
export function convertMinorUnits(params: {
  amountMinor: bigint;
  sourceCurrency: SupportedCurrency;
  targetCurrency: SupportedCurrency;
  rateNum: bigint;
  rateDen: bigint;
}): bigint {
  const { amountMinor, sourceCurrency, targetCurrency, rateNum, rateDen } = params;
  if (amountMinor < 0n) {
    throw new Error('Amount cannot be negative');
  }
  if (rateNum <= 0n || rateDen <= 0n) {
    throw new Error('Exchange rate numerator and denominator must be positive');
  }
  if (sourceCurrency === targetCurrency) {
    return amountMinor;
  }

  const sourceScale = pow10BigInt(SUPPORTED_CURRENCIES[sourceCurrency].minorUnitDigits);
  const targetScale = pow10BigInt(SUPPORTED_CURRENCIES[targetCurrency].minorUnitDigits);

  const numerator = amountMinor * rateNum * targetScale;
  const denominator = sourceScale * rateDen;
  return divideRoundHalfUp(numerator, denominator);
}
