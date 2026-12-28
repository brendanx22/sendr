import { KycStatus } from '@prisma/client';
import { computeBasisPointsFee, SupportedCurrency } from '../shared/money';

export interface CorridorFeeConfig {
  flatMinor: bigint;
  basisPoints: number;
  minFeeMinor: bigint;
  maxFeeMinor: bigint;
}

export interface CorridorDefinition {
  id: string;
  sendCountry: 'GB';
  receiveCountry: 'NG';
  sendCurrency: SupportedCurrency;
  receiveCurrency: SupportedCurrency;
  isLive: boolean;
  minSendMinor: bigint;
  maxSendPerTransferMinor: bigint;
  dailyLimitMinor: {
    basic: bigint;
    full: bigint;
  };
  sourceOfFundsThresholdMinor: bigint;
  quoteTtlMs: number;
  fee: CorridorFeeConfig;
}

export const GB_TO_NG_CORRIDOR: CorridorDefinition = {
  id: 'GB_NG',
  sendCountry: 'GB',
  receiveCountry: 'NG',
  sendCurrency: 'GBP',
  receiveCurrency: 'NGN',
  isLive: true,
  minSendMinor: 100n, // £1.00
  maxSendPerTransferMinor: 500_000n, // £5,000.00
  dailyLimitMinor: {
    basic: 100_000n, // £1,000.00
    full: 1_000_000n, // £10,000.00
  },
  sourceOfFundsThresholdMinor: 100_000n, // £1,000.00
  quoteTtlMs: 10 * 60_000, // 10 minutes
  fee: {
    flatMinor: 99n, // £0.99
    basisPoints: 149, // 1.49%
    minFeeMinor: 99n, // £0.99
    maxFeeMinor: 1_999n, // £19.99
  },
};

export function findCorridor(
  sourceCurrency: string,
  destinationCurrency: string
): CorridorDefinition | null {
  const src = sourceCurrency.toUpperCase();
  const dst = destinationCurrency.toUpperCase();
  if (src === 'GBP' && dst === 'NGN') {
    return GB_TO_NG_CORRIDOR;
  }
  return null;
}

export function dailyLimitForKycStatus(
  corridor: CorridorDefinition,
  kycStatus: KycStatus
): bigint {
  return kycStatus === KycStatus.APPROVED
    ? corridor.dailyLimitMinor.full
    : corridor.dailyLimitMinor.basic;
}

export function computeCorridorFee(
  amountMinor: bigint,
  feeConfig: CorridorFeeConfig
): bigint {
  let fee = computeBasisPointsFee(amountMinor, feeConfig.basisPoints) + feeConfig.flatMinor;
  if (fee < feeConfig.minFeeMinor) {
    fee = feeConfig.minFeeMinor;
  }
  if (fee > feeConfig.maxFeeMinor) {
    fee = feeConfig.maxFeeMinor;
  }
  return fee;
}
