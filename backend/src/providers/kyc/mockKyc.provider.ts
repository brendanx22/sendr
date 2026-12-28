import { randomUUID } from 'node:crypto';
import { KycStatus } from '@prisma/client';
import { KycProvider, KycProviderResult, KycSubmissionInput } from './kyc.provider';

/**
 * Simulated identity verification adapter for pre-launch development.
 *
 * IMPORTANT: This mock provider does NOT perform real KYC, AML, PEP, or
 * sanctions screening and must never be represented as regulatory compliance.
 */
export class MockKycProvider implements KycProvider {
  public readonly name = 'mock_kyc';

  async submitCheck(input: KycSubmissionInput): Promise<KycProviderResult> {
    const providerRef = `mock_kyc_${randomUUID()}`;
    const last = input.lastName.trim().toLowerCase();
    const scenario = input.scenario ?? 'AUTO';

    let status: KycStatus = KycStatus.APPROVED;
    let rejectionReason: string | undefined;

    if (scenario === 'REJECT' || (scenario === 'AUTO' && last === 'reject')) {
      status = KycStatus.REJECTED;
      rejectionReason = 'Simulated rejection: document image was unreadable.';
    } else if (
      scenario === 'REQUIRES_REVIEW' ||
      (scenario === 'AUTO' && (last === 'more' || last === 'review'))
    ) {
      status = KycStatus.REQUIRES_REVIEW;
      rejectionReason = 'Simulated review: additional supporting information required.';
    } else if (scenario === 'EXPIRED' || (scenario === 'AUTO' && last === 'expired')) {
      status = KycStatus.EXPIRED;
      rejectionReason = 'Simulated expiry: verification window has expired.';
    } else if (scenario === 'PENDING' || (scenario === 'AUTO' && last === 'pending')) {
      status = KycStatus.PENDING;
    }

    const expiresAt =
      status === KycStatus.APPROVED
        ? new Date(Date.now() + 365 * 24 * 60 * 60_000)
        : undefined;

    return {
      provider: this.name,
      providerRef,
      status,
      rejectionReason,
      expiresAt,
      metadata: {
        simulated: true,
        disclaimer: 'Mock verification only — not real KYC/AML compliance',
        documentType: input.documentType,
        countryIso: input.countryIso,
      },
    };
  }
}
