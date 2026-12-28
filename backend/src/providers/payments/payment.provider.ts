import { SupportedCurrency } from '../../shared/money';

export interface InitiateFundingInput {
  transferId: string;
  transferReference: string;
  amountMinor: bigint;
  currency: SupportedCurrency;
  method: 'CARD' | 'BANK_TRANSFER' | 'SIMULATED_WALLET';
  idempotencyKey: string;
  executionMode: 'AUTO' | 'ASYNC';
}

export interface FundingProviderResult {
  provider: string;
  providerRef: string;
  status: 'PENDING' | 'SUCCEEDED' | 'FAILED';
  failureReason?: string;
}

export interface PaymentProvider {
  readonly name: string;
  initiateFunding(input: InitiateFundingInput): Promise<FundingProviderResult>;
}
