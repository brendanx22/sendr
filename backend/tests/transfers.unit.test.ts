import { TransferStatus } from '@prisma/client';
import { describe, expect, it } from 'vitest';
import {
  canTransitionTransfer,
  TERMINAL_TRANSFER_STATUSES,
} from '../src/modules/transfers/transferStateMachine';
import {
  signWebhookPayload,
  verifyWebhookSignature,
} from '../src/modules/webhooks/webhooks.service';
import { UnauthorizedError } from '../src/shared/errors';

describe('Transfer state machine & webhook security (unit)', () => {
  it('enforces valid state transitions and blocks illegal jumps to PAID', () => {
    expect(canTransitionTransfer(TransferStatus.DRAFT, TransferStatus.QUOTED)).toBe(true);
    expect(
      canTransitionTransfer(TransferStatus.PAYOUT_PENDING, TransferStatus.PAID)
    ).toBe(true);

    // Frontend/shortcut jumps to PAID must always be rejected
    expect(canTransitionTransfer(TransferStatus.DRAFT, TransferStatus.PAID)).toBe(false);
    expect(canTransitionTransfer(TransferStatus.QUOTED, TransferStatus.PAID)).toBe(false);
    expect(canTransitionTransfer(TransferStatus.FUNDED, TransferStatus.PAID)).toBe(false);
    expect(
      canTransitionTransfer(TransferStatus.MANUAL_REVIEW, TransferStatus.PAID)
    ).toBe(false);

    // Terminal states have no outgoing transitions
    for (const status of TERMINAL_TRANSFER_STATUSES) {
      expect(canTransitionTransfer(status, TransferStatus.REFUNDED)).toBe(false);
    }
  });

  it('verifies HMAC-SHA256 webhook signatures and rejects tampering or replay windows', () => {
    const secret = 'test_webhook_secret_1234';
    const rawBody = Buffer.from(
      JSON.stringify({ eventId: 'evt_1', eventType: 'payout.succeeded', providerRef: 'p_1' })
    );
    const now = 1_700_000_000;
    const sig = signWebhookPayload(rawBody, now, secret);

    expect(
      verifyWebhookSignature({
        rawBody,
        timestampHeader: String(now),
        signatureHeader: sig,
        secret,
        nowSeconds: now + 30,
      })
    ).toEqual({ valid: true, timestamp: now });

    // Tampered payload
    expect(() =>
      verifyWebhookSignature({
        rawBody: Buffer.from('{"tampered":true}'),
        timestampHeader: String(now),
        signatureHeader: sig,
        secret,
        nowSeconds: now + 30,
      })
    ).toThrow(UnauthorizedError);

    // Stale timestamp (> 300s)
    expect(() =>
      verifyWebhookSignature({
        rawBody,
        timestampHeader: String(now - 600),
        signatureHeader: signWebhookPayload(rawBody, now - 600, secret),
        secret,
        nowSeconds: now,
      })
    ).toThrow(UnauthorizedError);
  });
});
