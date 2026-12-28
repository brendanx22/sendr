import { KycStatus } from '@prisma/client';

export interface KycSubmissionInput {
  userId: string;
  firstName: string;
  lastName: string;
  countryIso: string;
  documentType: string;
  documentNumber?: string;
  scenario?: 'AUTO' | 'APPROVE' | 'PENDING' | 'REJECT' | 'REQUIRES_REVIEW' | 'EXPIRED';
}

export interface KycProviderResult {
  provider: string;
  providerRef: string;
  status: KycStatus;
  rejectionReason?: string;
  expiresAt?: Date;
  metadata: Record<string, unknown>;
}

export interface KycProvider {
  readonly name: string;
  submitCheck(input: KycSubmissionInput): Promise<KycProviderResult>;
}
