import { createHmac, timingSafeEqual } from 'node:crypto';
import { AttemptStatus, Prisma, PrismaClient, TransferStatus } from '@prisma/client';
import { NotFoundError, UnauthorizedError } from '../../shared/errors';
import { RequestMeta } from '../auth/auth.service';
import { TransfersService } from '../transfers/transfers.service';
import { transitionTransferStatus } from '../transfers/transferStateMachine';
import { WebhookPayload } from './webhooks.schemas';

const MAX_WEBHOOK_SKEW_SECONDS = 300;

export function signWebhookPayload(
  rawBody: Buffer | string,
  timestampSeconds: number,
  secret: string
): string {
  const bodyStr = Buffer.isBuffer(rawBody) ? rawBody.toString('utf8') : rawBody;
  return createHmac('sha256', secret)
    .update(`${timestampSeconds}.${bodyStr}`)
    .digest('hex');
}

export function verifyWebhookSignature(params: {
  rawBody: Buffer | string;
  timestampHeader?: string;
  signatureHeader?: string;
  secret: string;
  nowSeconds?: number;
}): { valid: true; timestamp: number } {
  const { rawBody, timestampHeader, signatureHeader, secret } = params;
  const nowSeconds = params.nowSeconds ?? Math.floor(Date.now() / 1000);

  if (!timestampHeader || !/^\d+$/.test(timestampHeader)) {
    throw new UnauthorizedError(
      'Missing or invalid webhook timestamp header',
      'INVALID_WEBHOOK_TIMESTAMP'
    );
  }
  const timestamp = Number(timestampHeader);
  if (Math.abs(nowSeconds - timestamp) > MAX_WEBHOOK_SKEW_SECONDS) {
    throw new UnauthorizedError(
      'Webhook timestamp outside acceptable replay window',
      'STALE_WEBHOOK_TIMESTAMP'
    );
  }

  if (!signatureHeader || !/^[a-f0-9]{64}$/i.test(signatureHeader)) {
    throw new UnauthorizedError(
      'Missing or malformed webhook signature',
      'INVALID_WEBHOOK_SIGNATURE'
    );
  }

  const expectedHex = signWebhookPayload(rawBody, timestamp, secret);
  const expectedBuf = Buffer.from(expectedHex, 'hex');
  const providedBuf = Buffer.from(signatureHeader.toLowerCase(), 'hex');

  if (
    expectedBuf.length !== providedBuf.length ||
    !timingSafeEqual(expectedBuf, providedBuf)
  ) {
    throw new UnauthorizedError(
      'Webhook signature verification failed',
      'INVALID_WEBHOOK_SIGNATURE'
    );
  }

  return { valid: true, timestamp };
}

export class WebhooksService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly transfersService: TransfersService,
    private readonly signingSecret: string
  ) {}

  async handleProviderEvent(params: {
    provider: 'mock_payment' | 'mock_payout';
    rawBody: Buffer;
    timestampHeader?: string;
    signatureHeader?: string;
    payload: WebhookPayload;
    meta: RequestMeta;
  }) {
    const {
      provider,
      rawBody,
      timestampHeader,
      signatureHeader,
      payload,
      meta,
    } = params;

    // 1. Verify HMAC signature and timestamp replay window before trusting payload.
    try {
      verifyWebhookSignature({
        rawBody,
        timestampHeader,
        signatureHeader,
        secret: this.signingSecret,
      });
    } catch (error) {
      await this.prisma.partnerEvent.create({
        data: {
          provider,
          externalEventId: `invalid:${payload.eventId}:${Date.now()}`,
          eventType: payload.eventType,
          payload: payload as unknown as Prisma.InputJsonValue,
          signatureValid: false,
          errorMessage: error instanceof Error ? error.message : 'Invalid signature',
        },
      });
      throw error;
    }

    // 2. Idempotent duplicate event detection using unique (provider, externalEventId).
    const existing = await this.prisma.partnerEvent.findUnique({
      where: {
        provider_externalEventId: {
          provider,
          externalEventId: payload.eventId,
        },
      },
    });
    if (existing && existing.processedAt !== null) {
      return {
        received: true,
        duplicate: true,
        processed: false,
        eventId: payload.eventId,
      };
    }

    const eventRecord =
      existing ??
      (await this.prisma.partnerEvent.create({
        data: {
          provider,
          externalEventId: payload.eventId,
          eventType: payload.eventType,
          payload: payload as unknown as Prisma.InputJsonValue,
          signatureValid: true,
        },
      }));

    try {
      await this.processVerifiedEvent(provider, payload, meta);

      await this.prisma.partnerEvent.update({
        where: { id: eventRecord.id },
        data: { processedAt: new Date(), errorMessage: null },
      });

      return {
        received: true,
        duplicate: false,
        processed: true,
        eventId: payload.eventId,
      };
    } catch (error) {
      await this.prisma.partnerEvent.update({
        where: { id: eventRecord.id },
        data: {
          errorMessage: error instanceof Error ? error.message : 'Processing failed',
        },
      });
      throw error;
    }
  }

  private async processVerifiedEvent(
    provider: 'mock_payment' | 'mock_payout',
    payload: WebhookPayload,
    meta: RequestMeta
  ): Promise<void> {
    if (provider === 'mock_payment') {
      const attempt = await this.prisma.fundingAttempt.findUnique({
        where: { providerRef: payload.providerRef },
        include: { transfer: true },
      });
      if (!attempt) {
        throw new NotFoundError(
          `Funding attempt not found for providerRef ${payload.providerRef}`,
          'PROVIDER_REF_NOT_FOUND'
        );
      }

      if (payload.eventType === 'funding.succeeded') {
        if (attempt.status !== AttemptStatus.SUCCEEDED) {
          await this.prisma.fundingAttempt.update({
            where: { id: attempt.id },
            data: { status: AttemptStatus.SUCCEEDED },
          });
        }
        await this.transfersService.progressFundedTransfer(
          attempt.transferId,
          'ASYNC',
          meta
        );
        return;
      }

      if (payload.eventType === 'funding.failed') {
        await this.prisma.$transaction(async (tx) => {
          await tx.fundingAttempt.update({
            where: { id: attempt.id },
            data: {
              status: AttemptStatus.FAILED,
              failureReason: payload.failureReason ?? 'Funding failed via webhook',
            },
          });
          const transfer = await tx.transfer.findUniqueOrThrow({
            where: { id: attempt.transferId },
          });
          if (transfer.status === TransferStatus.FUNDING_PENDING) {
            await transitionTransferStatus(tx, {
              transfer,
              toStatus: TransferStatus.REJECTED,
              reason: 'Funding failed webhook received',
              failureReason: payload.failureReason ?? 'Funding failed',
              actorType: 'WEBHOOK',
              actorId: payload.eventId,
            });
          }
        });
        return;
      }
    }

    if (provider === 'mock_payout') {
      const payout = await this.prisma.payoutInstruction.findUnique({
        where: { providerRef: payload.providerRef },
        include: {
          transfer: {
            include: { user: { select: { email: true } } },
          },
        },
      });
      if (!payout) {
        throw new NotFoundError(
          `Payout instruction not found for providerRef ${payload.providerRef}`,
          'PROVIDER_REF_NOT_FOUND'
        );
      }

      if (payload.eventType === 'payout.succeeded') {
        await this.prisma.payoutInstruction.update({
          where: { id: payout.id },
          data: { status: AttemptStatus.SUCCEEDED, confirmedAt: new Date() },
        });
        await this.transfersService.completePayoutPaid(
          payout.transferId,
          'WEBHOOK',
          payload.eventId,
          payout.transfer.user.email,
          payout.transfer.reference
        );
        return;
      }

      if (payload.eventType === 'payout.failed') {
        const reason = payload.failureReason ?? 'Payout rejected by Nigerian bank';
        await this.prisma.payoutInstruction.update({
          where: { id: payout.id },
          data: { status: AttemptStatus.FAILED, failureReason: reason },
        });
        await this.transfersService.handlePayoutFailedAndRefund(
          payout.transferId,
          reason,
          'WEBHOOK',
          payload.eventId,
          payout.transfer.user.email,
          payout.transfer.reference
        );
      }
    }
  }
}
