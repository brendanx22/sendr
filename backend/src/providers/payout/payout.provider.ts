export interface InitiatePayoutInput {
  transferId: string;
  transferReference: string;
  amountMinor: bigint;
  currency: 'NGN';
  bankCode: string;
  bankName: string;
  accountNumber: string;
  recipientName: string;
  idempotencyKey: string;
  executionMode: 'AUTO' | 'ASYNC';
}

export interface PayoutProviderResult {
  provider: string;
  providerRef: string;
  status: 'PENDING' | 'SUCCEEDED' | 'FAILED';
  failureReason?: string;
}

export interface PayoutProvider {
  readonly name: string;
  initiatePayout(input: InitiatePayoutInput): Promise<PayoutProviderResult>;
  getPayoutStatus(providerRef: string): Promise<PayoutProviderResult>;
}
