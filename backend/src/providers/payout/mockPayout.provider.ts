import { randomUUID } from 'node:crypto';
import {
  InitiatePayoutInput,
  PayoutProvider,
  PayoutProviderResult,
} from './payout.provider';

/**
 * Simulated Nigerian payout partner adapter for pre-launch development.
 */
export class MockPayoutProvider implements PayoutProvider {
  public readonly name = 'mock_payout';

  async initiatePayout(
    input: InitiatePayoutInput
  ): Promise<PayoutProviderResult> {
    const providerRef = `mock_payout_${randomUUID()}`;

    if (input.executionMode === 'ASYNC') {
      return {
        provider: this.name,
        providerRef,
        status: 'PENDING',
      };
    }

    // QA hook matching the Flutter frontend: recipient name containing "Fail" fails payout.
    if (input.recipientName.toLowerCase().includes('fail')) {
      return {
        provider: this.name,
        providerRef,
        status: 'FAILED',
        failureReason: 'Simulated payout failure: recipient bank rejected transfer.',
      };
    }

    return {
      provider: this.name,
      providerRef,
      status: 'SUCCEEDED',
    };
  }

  async getPayoutStatus(providerRef: string): Promise<PayoutProviderResult> {
    return {
      provider: this.name,
      providerRef,
      status: 'PENDING',
    };
  }
}
