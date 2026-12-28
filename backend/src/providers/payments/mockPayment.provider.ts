import { randomUUID } from 'node:crypto';
import {
  FundingProviderResult,
  InitiateFundingInput,
  PaymentProvider,
} from './payment.provider';

/**
 * Simulated UK customer funding adapter for pre-launch development.
 * Never collects or moves real customer funds.
 */
export class MockPaymentProvider implements PaymentProvider {
  public readonly name = 'mock_payment';

  async initiateFunding(
    input: InitiateFundingInput
  ): Promise<FundingProviderResult> {
    const providerRef = `mock_pay_${randomUUID()}`;

    // QA hook matching the Flutter frontend: total ending in 13 pence declines.
    if (input.amountMinor % 100n === 13n) {
      return {
        provider: this.name,
        providerRef,
        status: 'FAILED',
        failureReason: 'Simulated funding failure: card declined.',
      };
    }

    if (input.executionMode === 'ASYNC') {
      return {
        provider: this.name,
        providerRef,
        status: 'PENDING',
      };
    }

    return {
      provider: this.name,
      providerRef,
      status: 'SUCCEEDED',
    };
  }
}
