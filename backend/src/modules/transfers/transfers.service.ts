import { randomBytes } from 'node:crypto';
import {
  AttemptStatus,
  CaseStatus,
  Prisma,
  PrismaClient,
  Transfer,
  TransferStatus,
} from '@prisma/client';
import { dailyLimitForKycStatus, findCorridor } from '../../config/corridors';
import { PaymentProvider } from '../../providers/payments/payment.provider';
import { PayoutProvider } from '../../providers/payout/payout.provider';
import { recordAuditEvent } from '../../shared/audit';
import {
  BadRequestError,
  NotFoundError,
  UnprocessableEntityError,
} from '../../shared/errors';
import { SupportedCurrency } from '../../shared/money';
import { RequestMeta } from '../auth/auth.service';
import { LedgerService } from '../ledger/ledger.service';
import { NotificationsService } from '../notifications/notifications.service';
import { assertQuoteUsable, QuotesService } from '../quotes/quotes.service';
import { UsersService } from '../users/users.service';
import { CreateTransferInput } from './transfers.schemas';
import { transitionTransferStatus } from './transferStateMachine';

const CANCELLABLE_STATUSES: ReadonlySet<TransferStatus> = new Set([
  TransferStatus.DRAFT,
  TransferStatus.QUOTED,
  TransferStatus.AWAITING_FUNDING,
  TransferStatus.FUNDING_PENDING,
]);

function toSafeInt(value: bigint): number {
  const num = Number(value);
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Integer minor unit overflow: ${value.toString()}`);
  }
  return num;
}

function generateTransferReference(): string {
  return `SR-${randomBytes(3).toString('hex').toUpperCase()}`;
}

function maskAccountNumber(accountNumber: string): string {
  if (accountNumber.length <= 4) return accountNumber;
  return `•••• ${accountNumber.slice(-4)}`;
}

type FullTransferRecord = Prisma.TransferGetPayload<{
  include: {
    beneficiary: true;
    transitions: true;
    fundingAttempts: true;
    payoutInstructions: true;
    refunds: true;
  };
}>;

export function toTransferDto(t: FullTransferRecord) {
  return {
    id: t.id,
    reference: t.reference,
    customerReference: t.customerReference,
    idempotencyKey: t.idempotencyKey,
    quoteId: t.quoteId,
    beneficiaryId: t.beneficiaryId,
    sourceCurrency: t.sourceCurrency,
    destinationCurrency: t.destinationCurrency,
    sendAmountMinor: toSafeInt(t.sendAmountMinor),
    feeMinor: toSafeInt(t.feeMinor),
    totalToPayMinor: toSafeInt(t.totalToPayMinor),
    exchangeRate: t.exchangeRate.toString(),
    expectedPayoutMinor: toSafeInt(t.expectedPayoutMinor),
    status: t.status,
    purpose: t.purpose,
    sourceOfFunds: t.sourceOfFunds,
    failureReason: t.failureReason,
    isSimulated: t.isSimulated,
    beneficiary: {
      id: t.beneficiary.id,
      fullName: t.beneficiary.fullName,
      bankCode: t.beneficiary.bankCode,
      bankName: t.beneficiary.bankName,
      maskedAccount: maskAccountNumber(t.beneficiary.accountNumber),
      countryCode: t.beneficiary.countryCode,
    },
    transitions: t.transitions.map((tr) => ({
      id: tr.id,
      fromStatus: tr.fromStatus,
      toStatus: tr.toStatus,
      reason: tr.reason,
      actorType: tr.actorType,
      createdAt: tr.createdAt,
    })),
    fundingAttempts: t.fundingAttempts.map((fa) => ({
      id: fa.id,
      provider: fa.provider,
      providerRef: fa.providerRef,
      method: fa.method,
      amountMinor: toSafeInt(fa.amountMinor),
      currency: fa.currency,
      status: fa.status,
      failureReason: fa.failureReason,
      createdAt: fa.createdAt,
    })),
    payoutInstructions: t.payoutInstructions.map((pi) => ({
      id: pi.id,
      provider: pi.provider,
      providerRef: pi.providerRef,
      amountMinor: toSafeInt(pi.amountMinor),
      currency: pi.currency,
      status: pi.status,
      failureReason: pi.failureReason,
      confirmedAt: pi.confirmedAt,
      createdAt: pi.createdAt,
    })),
    refunds: t.refunds.map((rf) => ({
      id: rf.id,
      amountMinor: toSafeInt(rf.amountMinor),
      currency: rf.currency,
      status: rf.status,
      reason: rf.reason,
      providerRef: rf.providerRef,
      completedAt: rf.completedAt,
      createdAt: rf.createdAt,
    })),
    createdAt: t.createdAt,
    updatedAt: t.updatedAt,
    completedAt: t.completedAt,
  };
}

export class TransfersService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly quotesService: QuotesService,
    private readonly usersService: UsersService,
    private readonly ledgerService: LedgerService,
    private readonly paymentProvider: PaymentProvider,
    private readonly payoutProvider: PayoutProvider,
    private readonly notifications: NotificationsService
  ) {}

  private async loadFullTransfer(transferId: string): Promise<FullTransferRecord> {
    const t = await this.prisma.transfer.findUnique({
      where: { id: transferId },
      include: {
        beneficiary: true,
        transitions: { orderBy: { createdAt: 'asc' } },
        fundingAttempts: { orderBy: { createdAt: 'asc' } },
        payoutInstructions: { orderBy: { createdAt: 'asc' } },
        refunds: { orderBy: { createdAt: 'asc' } },
      },
    });
    if (!t) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }
    return t;
  }

  async createTransfer(
    userId: string,
    idempotencyKey: string,
    input: CreateTransferInput,
    meta: RequestMeta
  ) {
    // 1. Idempotency check before mutating anything.
    const existing = await this.prisma.transfer.findUnique({
      where: { userId_idempotencyKey: { userId, idempotencyKey } },
    });
    if (existing) {
      const full = await this.loadFullTransfer(existing.id);
      return { transfer: toTransferDto(full), idempotentReplay: true };
    }

    const user = await this.prisma.user.findUnique({
      where: { id: userId },
    });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    // Enforce server-side 6-digit PIN if configured on the account.
    if (user.pinHash !== null) {
      if (!input.pin) {
        throw new BadRequestError(
          'Transfer PIN is required to confirm this transfer.',
          'PIN_REQUIRED'
        );
      }
      await this.usersService.verifyPin(userId, { pin: input.pin }, meta);
    }

    const [quote, beneficiary] = await Promise.all([
      this.prisma.quote.findUnique({ where: { id: input.quoteId } }),
      this.prisma.beneficiary.findFirst({
        where: { id: input.beneficiaryId, userId, deletedAt: null },
      }),
    ]);

    const now = new Date();
    const usableQuote = assertQuoteUsable(quote, userId, now);

    if (!beneficiary) {
      throw new NotFoundError('Beneficiary not found', 'BENEFICIARY_NOT_FOUND');
    }

    const corridor = findCorridor(
      usableQuote.sourceCurrency,
      usableQuote.destinationCurrency
    );
    if (!corridor || !corridor.isLive) {
      throw new BadRequestError('Corridor is not live', 'CORRIDOR_NOT_LIVE');
    }

    if (
      usableQuote.sendAmountMinor > corridor.sourceOfFundsThresholdMinor &&
      (!input.sourceOfFunds || input.sourceOfFunds.trim().length < 2)
    ) {
      throw new UnprocessableEntityError(
        'Source of funds is required for transfers above the threshold.',
        'SOURCE_OF_FUNDS_REQUIRED'
      );
    }

    const sentTodayMinor = await this.quotesService.getSentTodayMinor(
      userId,
      corridor.sendCurrency,
      now
    );
    const dailyLimitMinor = dailyLimitForKycStatus(corridor, user.kycStatus);
    if (sentTodayMinor + usableQuote.sendAmountMinor > dailyLimitMinor) {
      throw new UnprocessableEntityError(
        'This exceeds your daily sending limit.',
        'DAILY_LIMIT_EXCEEDED'
      );
    }

    // 2. Atomically create Transfer in FUNDING_PENDING and consume Quote.
    let createdTransfer: Transfer;
    try {
      createdTransfer = await this.prisma.$transaction(async (tx) => {
        const consumed = await tx.quote.updateMany({
          where: {
            id: usableQuote.id,
            userId,
            consumedAt: null,
            expiresAt: { gt: now },
          },
          data: { consumedAt: now },
        });
        if (consumed.count === 0) {
          throw new UnprocessableEntityError(
            'Quote has expired or was already used.',
            'QUOTE_UNAVAILABLE'
          );
        }

        if (
          input.paymentMethod === 'SIMULATED_WALLET' &&
          usableQuote.sourceCurrency === 'GBP'
        ) {
          const debited = await tx.user.updateMany({
            where: {
              id: userId,
              simulatedBalanceMinor: { gte: usableQuote.totalToPayMinor },
            },
            data: {
              simulatedBalanceMinor: { decrement: usableQuote.totalToPayMinor },
            },
          });
          if (debited.count === 0) {
            throw new UnprocessableEntityError(
              'Insufficient simulated GBP wallet balance.',
              'INSUFFICIENT_BALANCE'
            );
          }
        }

        let transfer = await tx.transfer.create({
          data: {
            reference: generateTransferReference(),
            customerReference: input.customerReference ?? null,
            idempotencyKey,
            userId,
            quoteId: usableQuote.id,
            beneficiaryId: beneficiary.id,
            sourceCurrency: usableQuote.sourceCurrency,
            destinationCurrency: usableQuote.destinationCurrency,
            sendAmountMinor: usableQuote.sendAmountMinor,
            feeMinor: usableQuote.feeMinor,
            totalToPayMinor: usableQuote.totalToPayMinor,
            exchangeRate: usableQuote.exchangeRate,
            expectedPayoutMinor: usableQuote.receiveAmountMinor,
            status: TransferStatus.DRAFT,
            purpose: input.purpose,
            sourceOfFunds: input.sourceOfFunds ?? null,
            isSimulated: true,
          },
        });

        await tx.transferStateTransition.create({
          data: {
            transferId: transfer.id,
            fromStatus: null,
            toStatus: TransferStatus.DRAFT,
            reason: 'Transfer initialized from quote',
            actorType: 'USER',
            actorId: userId,
          },
        });

        transfer = await transitionTransferStatus(tx, {
          transfer,
          toStatus: TransferStatus.QUOTED,
          reason: `Locked quote ${usableQuote.reference}`,
          actorType: 'SYSTEM',
        });

        transfer = await transitionTransferStatus(tx, {
          transfer,
          toStatus: TransferStatus.AWAITING_FUNDING,
          reason: 'Ready for customer funding',
          actorType: 'SYSTEM',
        });

        transfer = await transitionTransferStatus(tx, {
          transfer,
          toStatus: TransferStatus.FUNDING_PENDING,
          reason: `Funding initiated via ${input.paymentMethod}`,
          actorType: 'SYSTEM',
        });

        await recordAuditEvent(tx, {
          actorUserId: userId,
          actorRole: user.role,
          action: 'TRANSFER_CREATED',
          targetType: 'Transfer',
          targetId: transfer.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
          metadata: {
            reference: transfer.reference,
            quoteId: usableQuote.id,
            beneficiaryId: beneficiary.id,
            simulated: true,
          },
        });

        return transfer;
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        const raced = await this.prisma.transfer.findUnique({
          where: { userId_idempotencyKey: { userId, idempotencyKey } },
        });
        if (raced) {
          const full = await this.loadFullTransfer(raced.id);
          return { transfer: toTransferDto(full), idempotentReplay: true };
        }
      }
      throw error;
    }

    // 3. Initiate funding through PaymentProvider adapter.
    const fundingResult = await this.paymentProvider.initiateFunding({
      transferId: createdTransfer.id,
      transferReference: createdTransfer.reference,
      amountMinor: createdTransfer.totalToPayMinor,
      currency: createdTransfer.sourceCurrency as SupportedCurrency,
      method: input.paymentMethod,
      idempotencyKey: `fund_${createdTransfer.id}`,
      executionMode: input.executionMode,
    });

    await this.prisma.fundingAttempt.create({
      data: {
        transferId: createdTransfer.id,
        provider: fundingResult.provider,
        providerRef: fundingResult.providerRef,
        method: input.paymentMethod,
        amountMinor: createdTransfer.totalToPayMinor,
        currency: createdTransfer.sourceCurrency,
        status:
          fundingResult.status === 'SUCCEEDED'
            ? AttemptStatus.SUCCEEDED
            : fundingResult.status === 'FAILED'
              ? AttemptStatus.FAILED
              : AttemptStatus.PENDING,
        failureReason: fundingResult.failureReason ?? null,
      },
    });

    if (fundingResult.status === 'FAILED') {
      await this.prisma.$transaction(async (tx) => {
        if (
          input.paymentMethod === 'SIMULATED_WALLET' &&
          createdTransfer.sourceCurrency === 'GBP'
        ) {
          await tx.user.update({
            where: { id: user.id },
            data: {
              simulatedBalanceMinor: {
                increment: createdTransfer.totalToPayMinor,
              },
            },
          });
        }
        const current = await tx.transfer.findUniqueOrThrow({
          where: { id: createdTransfer.id },
        });
        await transitionTransferStatus(tx, {
          transfer: current,
          toStatus: TransferStatus.REJECTED,
          reason: 'Funding attempt failed',
          failureReason: fundingResult.failureReason ?? 'Funding declined',
          actorType: 'SYSTEM',
        });
      });

      await this.notifications.notifyTransferUpdate({
        userId: user.id,
        email: user.email,
        type: 'TRANSFER_FAILED',
        title: 'Simulated Transfer Declined',
        message: `Your simulated transfer ${createdTransfer.reference} could not be funded.`,
        metadata: { transferId: createdTransfer.id },
      });

      const full = await this.loadFullTransfer(createdTransfer.id);
      return { transfer: toTransferDto(full), idempotentReplay: false };
    }

    if (fundingResult.status === 'PENDING') {
      const full = await this.loadFullTransfer(createdTransfer.id);
      return { transfer: toTransferDto(full), idempotentReplay: false };
    }

    // 4. Funding succeeded -> progress through compliance, settlement & payout.
    await this.progressFundedTransfer(
      createdTransfer.id,
      input.executionMode,
      meta
    );

    const full = await this.loadFullTransfer(createdTransfer.id);
    return { transfer: toTransferDto(full), idempotentReplay: false };
  }

  /**
   * Transitions a FUNDING_PENDING transfer to FUNDED, posts ledger entries,
   * runs simulated compliance checks, and initiates simulated payout.
   */
  async progressFundedTransfer(
    transferId: string,
    executionMode: 'AUTO' | 'ASYNC' = 'AUTO',
    meta: RequestMeta = {}
  ): Promise<void> {
    const postComplianceTransfer = await this.prisma.$transaction(async (tx) => {
      let transfer = await tx.transfer.findUniqueOrThrow({
        where: { id: transferId },
        include: { user: true, beneficiary: true },
      });

      if (transfer.status === TransferStatus.FUNDING_PENDING) {
        transfer = (await transitionTransferStatus(tx, {
          transfer,
          toStatus: TransferStatus.FUNDED,
          reason: 'Simulated funding confirmed',
          actorType: 'SYSTEM',
        })) as typeof transfer;

        await this.ledgerService.recordFunding(tx, {
          transferId: transfer.id,
          sendAmountMinor: transfer.sendAmountMinor,
          feeMinor: transfer.feeMinor,
          totalToPayMinor: transfer.totalToPayMinor,
          currency: transfer.sourceCurrency,
        });
      }

      if (transfer.status !== TransferStatus.FUNDED) {
        return null;
      }

      transfer = (await transitionTransferStatus(tx, {
        transfer,
        toStatus: TransferStatus.COMPLIANCE_REVIEW,
        reason: 'Running simulated compliance & risk screening',
        actorType: 'SYSTEM',
      })) as typeof transfer;

      // QA/compliance rule: purpose "REVIEW" holds transfer in MANUAL_REVIEW.
      const needsManualReview =
        transfer.purpose.trim().toUpperCase() === 'REVIEW';

      if (needsManualReview) {
        transfer = (await transitionTransferStatus(tx, {
          transfer,
          toStatus: TransferStatus.MANUAL_REVIEW,
          reason: 'Flagged for manual compliance review',
          actorType: 'SYSTEM',
        })) as typeof transfer;

        await tx.riskCase.create({
          data: {
            userId: transfer.userId,
            transferId: transfer.id,
            reason: 'Simulated compliance trigger: manual review requested',
            status: CaseStatus.OPEN,
          },
        });

        await recordAuditEvent(tx, {
          actorUserId: transfer.userId,
          action: 'TRANSFER_HELD_MANUAL_REVIEW',
          targetType: 'Transfer',
          targetId: transfer.id,
          ipAddress: meta.ipAddress,
          requestId: meta.requestId,
        });
        return null;
      }

      transfer = (await transitionTransferStatus(tx, {
        transfer,
        toStatus: TransferStatus.SETTLEMENT_PENDING,
        reason: 'Compliance check passed',
        actorType: 'SYSTEM',
      })) as typeof transfer;

      transfer = (await transitionTransferStatus(tx, {
        transfer,
        toStatus: TransferStatus.PAYOUT_PENDING,
        reason: 'Dispatched to Nigerian payout adapter',
        actorType: 'SYSTEM',
      })) as typeof transfer;

      return transfer;
    });

    if (!postComplianceTransfer) {
      return;
    }

    const full = await this.loadFullTransfer(transferId);
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: full.userId },
    });

    const payoutResult = await this.payoutProvider.initiatePayout({
      transferId: full.id,
      transferReference: full.reference,
      amountMinor: full.expectedPayoutMinor,
      currency: 'NGN',
      bankCode: full.beneficiary.bankCode,
      bankName: full.beneficiary.bankName,
      accountNumber: full.beneficiary.accountNumber,
      recipientName: full.beneficiary.fullName,
      idempotencyKey: `payout_${full.id}`,
      executionMode,
    });

    await this.prisma.payoutInstruction.create({
      data: {
        transferId: full.id,
        provider: payoutResult.provider,
        providerRef: payoutResult.providerRef,
        amountMinor: full.expectedPayoutMinor,
        currency: full.destinationCurrency,
        status:
          payoutResult.status === 'SUCCEEDED'
            ? AttemptStatus.SUCCEEDED
            : payoutResult.status === 'FAILED'
              ? AttemptStatus.FAILED
              : AttemptStatus.PENDING,
        failureReason: payoutResult.failureReason ?? null,
        confirmedAt: payoutResult.status === 'SUCCEEDED' ? new Date() : null,
      },
    });

    if (payoutResult.status === 'SUCCEEDED') {
      await this.completePayoutPaid(full.id, 'SYSTEM', null, user.email, full.reference);
    } else if (payoutResult.status === 'FAILED') {
      await this.handlePayoutFailedAndRefund(
        full.id,
        payoutResult.failureReason ?? 'Simulated payout partner rejection',
        'SYSTEM',
        null,
        user.email,
        full.reference
      );
    }
  }

  async completePayoutPaid(
    transferId: string,
    actorType: 'SYSTEM' | 'WEBHOOK' | 'ADMIN',
    actorId: string | null,
    userEmail: string,
    reference: string
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      const current = await tx.transfer.findUniqueOrThrow({
        where: { id: transferId },
      });
      if (current.status === TransferStatus.PAID) return;

      await transitionTransferStatus(tx, {
        transfer: current,
        toStatus: TransferStatus.PAID,
        reason: 'Validated simulated payout confirmation',
        actorType,
        actorId,
      });

      await this.ledgerService.recordPayoutPaid(tx, {
        transferId: current.id,
        sendAmountMinor: current.sendAmountMinor,
        sourceCurrency: current.sourceCurrency,
        expectedPayoutMinor: current.expectedPayoutMinor,
        destinationCurrency: current.destinationCurrency,
      });

      await recordAuditEvent(tx, {
        actorUserId: current.userId,
        action: 'TRANSFER_PAID',
        targetType: 'Transfer',
        targetId: current.id,
        metadata: { reference: current.reference, simulated: true },
      });
    });

    await this.notifications.notifyTransferUpdate({
      userId: (await this.prisma.transfer.findUniqueOrThrow({ where: { id: transferId }, select: { userId: true } })).userId,
      email: userEmail,
      type: 'TRANSFER_PAID',
      title: 'Simulated Transfer Delivered',
      message: `Your simulated transfer ${reference} has been marked as paid.`,
      metadata: { transferId, reference },
    });
  }

  async handlePayoutFailedAndRefund(
    transferId: string,
    failureReason: string,
    actorType: 'SYSTEM' | 'WEBHOOK' | 'ADMIN',
    actorId: string | null,
    userEmail: string,
    reference: string
  ): Promise<void> {
    const userId = await this.prisma.$transaction(async (tx) => {
      let current = await tx.transfer.findUniqueOrThrow({
        where: { id: transferId },
      });
      if (current.status === TransferStatus.REFUNDED) return current.userId;

      if (current.status === TransferStatus.PAYOUT_PENDING) {
        current = await transitionTransferStatus(tx, {
          transfer: current,
          toStatus: TransferStatus.PAYOUT_FAILED,
          reason: 'Simulated payout failed',
          failureReason,
          actorType,
          actorId,
        });
      }

      if (current.status === TransferStatus.PAYOUT_FAILED) {
        current = await transitionTransferStatus(tx, {
          transfer: current,
          toStatus: TransferStatus.REFUND_PENDING,
          reason: 'Initiating simulated refund after payout failure',
          actorType: 'SYSTEM',
        });
      }

      if (current.status === TransferStatus.REFUND_PENDING) {
        await tx.refund.create({
          data: {
            transferId: current.id,
            amountMinor: current.totalToPayMinor,
            currency: current.sourceCurrency,
            status: AttemptStatus.SUCCEEDED,
            reason: failureReason,
            providerRef: `mock_refund_${randomBytes(4).toString('hex')}`,
            completedAt: new Date(),
          },
        });

        await transitionTransferStatus(tx, {
          transfer: current,
          toStatus: TransferStatus.REFUNDED,
          reason: 'Simulated refund completed',
          actorType: 'SYSTEM',
        });

        await this.ledgerService.recordRefund(tx, {
          transferId: current.id,
          sendAmountMinor: current.sendAmountMinor,
          feeMinor: current.feeMinor,
          totalToPayMinor: current.totalToPayMinor,
          currency: current.sourceCurrency,
        });

        const walletFunding = await tx.fundingAttempt.findFirst({
          where: {
            transferId: current.id,
            method: 'SIMULATED_WALLET',
            status: AttemptStatus.SUCCEEDED,
          },
        });
        if (walletFunding && current.sourceCurrency === 'GBP') {
          await tx.user.update({
            where: { id: current.userId },
            data: {
              simulatedBalanceMinor: { increment: current.totalToPayMinor },
            },
          });
        }

        await recordAuditEvent(tx, {
          actorUserId: current.userId,
          action: 'TRANSFER_REFUNDED',
          targetType: 'Transfer',
          targetId: current.id,
          metadata: { reference: current.reference, failureReason, simulated: true },
        });
      }

      return current.userId;
    });

    await this.notifications.notifyTransferUpdate({
      userId,
      email: userEmail,
      type: 'TRANSFER_REFUNDED',
      title: 'Simulated Transfer Failed & Refunded',
      message: `Your simulated transfer ${reference} failed at payout and has been refunded.`,
      metadata: { transferId, reference, failureReason },
    });
  }

  async list(userId: string, limit = 25) {
    const items = await this.prisma.transfer.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: limit,
      include: {
        beneficiary: true,
        transitions: { orderBy: { createdAt: 'asc' } },
        fundingAttempts: { orderBy: { createdAt: 'asc' } },
        payoutInstructions: { orderBy: { createdAt: 'asc' } },
        refunds: { orderBy: { createdAt: 'asc' } },
      },
    });
    return items.map(toTransferDto);
  }

  async getById(userId: string, transferId: string) {
    const transfer = await this.prisma.transfer.findFirst({
      where: { id: transferId, userId },
      include: {
        beneficiary: true,
        transitions: { orderBy: { createdAt: 'asc' } },
        fundingAttempts: { orderBy: { createdAt: 'asc' } },
        payoutInstructions: { orderBy: { createdAt: 'asc' } },
        refunds: { orderBy: { createdAt: 'asc' } },
      },
    });
    if (!transfer) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }
    return toTransferDto(transfer);
  }

  async getReceipt(userId: string, transferId: string) {
    const transfer = await this.prisma.transfer.findFirst({
      where: { id: transferId, userId },
      include: {
        user: { select: { firstName: true, lastName: true, email: true } },
        beneficiary: true,
        quote: { select: { reference: true, rateSource: true } },
      },
    });
    if (!transfer) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }

    return {
      receiptNumber: `RCPT-${transfer.reference}`,
      simulationNotice:
        'SIMULATED TEST RECEIPT — No real funds were collected, converted, or paid out.',
      isSimulated: transfer.isSimulated,
      transferId: transfer.id,
      reference: transfer.reference,
      customerReference: transfer.customerReference,
      quoteReference: transfer.quote.reference,
      status: transfer.status,
      sender: {
        name: `${transfer.user.firstName} ${transfer.user.lastName}`.trim(),
        email: transfer.user.email,
      },
      beneficiary: {
        fullName: transfer.beneficiary.fullName,
        bankName: transfer.beneficiary.bankName,
        maskedAccount: maskAccountNumber(transfer.beneficiary.accountNumber),
        countryCode: transfer.beneficiary.countryCode,
      },
      amounts: {
        sourceCurrency: transfer.sourceCurrency,
        destinationCurrency: transfer.destinationCurrency,
        sendAmountMinor: toSafeInt(transfer.sendAmountMinor),
        feeMinor: toSafeInt(transfer.feeMinor),
        totalToPayMinor: toSafeInt(transfer.totalToPayMinor),
        exchangeRate: transfer.exchangeRate.toString(),
        expectedPayoutMinor: toSafeInt(transfer.expectedPayoutMinor),
      },
      purpose: transfer.purpose,
      createdAt: transfer.createdAt,
      completedAt: transfer.completedAt,
    };
  }

  async cancel(userId: string, transferId: string, meta: RequestMeta) {
    const existing = await this.prisma.transfer.findFirst({
      where: { id: transferId, userId },
    });
    if (!existing) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }
    if (!CANCELLABLE_STATUSES.has(existing.status)) {
      throw new UnprocessableEntityError(
        `Transfer in status ${existing.status} cannot be cancelled.`,
        'TRANSFER_NOT_CANCELLABLE'
      );
    }

    await this.prisma.$transaction(async (tx) => {
      const walletDebited = await tx.transferStateTransition.findFirst({
        where: {
          transferId,
          toStatus: TransferStatus.FUNDING_PENDING,
          reason: 'Funding initiated via SIMULATED_WALLET',
        },
      });
      if (walletDebited && existing.sourceCurrency === 'GBP') {
        await tx.user.update({
          where: { id: userId },
          data: {
            simulatedBalanceMinor: { increment: existing.totalToPayMinor },
          },
        });
      }

      await transitionTransferStatus(tx, {
        transfer: existing,
        toStatus: TransferStatus.CANCELLED,
        reason: 'Cancelled by customer prior to funding completion',
        actorType: 'USER',
        actorId: userId,
      });

      await recordAuditEvent(tx, {
        actorUserId: userId,
        action: 'TRANSFER_CANCELLED',
        targetType: 'Transfer',
        targetId: transferId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
      });
    });

    const full = await this.loadFullTransfer(transferId);
    return toTransferDto(full);
  }

  async approveManualReview(
    transferId: string,
    adminUserId: string,
    reason: string,
    meta: RequestMeta
  ) {
    const transfer = await this.prisma.transfer.findUnique({
      where: { id: transferId },
      include: { user: true, beneficiary: true },
    });
    if (!transfer) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }
    if (transfer.status !== TransferStatus.MANUAL_REVIEW) {
      throw new UnprocessableEntityError(
        `Transfer must be in MANUAL_REVIEW (current: ${transfer.status})`,
        'INVALID_STATE_TRANSITION'
      );
    }

    await this.prisma.$transaction(async (tx) => {
      let current: Transfer = transfer;
      current = await transitionTransferStatus(tx, {
        transfer: current,
        toStatus: TransferStatus.SETTLEMENT_PENDING,
        reason,
        actorType: 'ADMIN',
        actorId: adminUserId,
      });
      await transitionTransferStatus(tx, {
        transfer: current,
        toStatus: TransferStatus.PAYOUT_PENDING,
        reason: 'Manual review approved; dispatching payout',
        actorType: 'ADMIN',
        actorId: adminUserId,
      });
      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        action: 'ADMIN_TRANSFER_REVIEW_APPROVED',
        targetType: 'Transfer',
        targetId: transferId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { reason },
      });
    });

    const payoutResult = await this.payoutProvider.initiatePayout({
      transferId: transfer.id,
      transferReference: transfer.reference,
      amountMinor: transfer.expectedPayoutMinor,
      currency: 'NGN',
      bankCode: transfer.beneficiary.bankCode,
      bankName: transfer.beneficiary.bankName,
      accountNumber: transfer.beneficiary.accountNumber,
      recipientName: transfer.beneficiary.fullName,
      idempotencyKey: `payout_admin_${transfer.id}`,
      executionMode: 'AUTO',
    });

    await this.prisma.payoutInstruction.create({
      data: {
        transferId: transfer.id,
        provider: payoutResult.provider,
        providerRef: payoutResult.providerRef,
        amountMinor: transfer.expectedPayoutMinor,
        currency: transfer.destinationCurrency,
        status:
          payoutResult.status === 'SUCCEEDED'
            ? AttemptStatus.SUCCEEDED
            : payoutResult.status === 'FAILED'
              ? AttemptStatus.FAILED
              : AttemptStatus.PENDING,
        failureReason: payoutResult.failureReason ?? null,
        confirmedAt: payoutResult.status === 'SUCCEEDED' ? new Date() : null,
      },
    });

    if (payoutResult.status === 'SUCCEEDED') {
      await this.completePayoutPaid(
        transfer.id,
        'ADMIN',
        adminUserId,
        transfer.user.email,
        transfer.reference
      );
    } else if (payoutResult.status === 'FAILED') {
      await this.handlePayoutFailedAndRefund(
        transfer.id,
        payoutResult.failureReason ?? 'Payout rejected after manual review',
        'ADMIN',
        adminUserId,
        transfer.user.email,
        transfer.reference
      );
    }

    const full = await this.loadFullTransfer(transfer.id);
    return toTransferDto(full);
  }

  async rejectAndRefundManualReview(
    transferId: string,
    adminUserId: string,
    reason: string,
    meta: RequestMeta
  ) {
    const transfer = await this.prisma.transfer.findUnique({
      where: { id: transferId },
      include: { user: true },
    });
    if (!transfer) {
      throw new NotFoundError('Transfer not found', 'TRANSFER_NOT_FOUND');
    }
    if (transfer.status !== TransferStatus.MANUAL_REVIEW) {
      throw new UnprocessableEntityError(
        `Transfer must be in MANUAL_REVIEW (current: ${transfer.status})`,
        'INVALID_STATE_TRANSITION'
      );
    }

    await this.prisma.$transaction(async (tx) => {
      const refundPending = await transitionTransferStatus(tx, {
        transfer,
        toStatus: TransferStatus.REFUND_PENDING,
        reason,
        failureReason: reason,
        actorType: 'ADMIN',
        actorId: adminUserId,
      });

      await tx.refund.create({
        data: {
          transferId: transfer.id,
          amountMinor: transfer.totalToPayMinor,
          currency: transfer.sourceCurrency,
          status: AttemptStatus.SUCCEEDED,
          reason,
          providerRef: `mock_refund_${randomBytes(4).toString('hex')}`,
          completedAt: new Date(),
        },
      });

      await transitionTransferStatus(tx, {
        transfer: refundPending,
        toStatus: TransferStatus.REFUNDED,
        reason: 'Refunded after manual compliance rejection',
        actorType: 'ADMIN',
        actorId: adminUserId,
      });

      await this.ledgerService.recordRefund(tx, {
        transferId: transfer.id,
        sendAmountMinor: transfer.sendAmountMinor,
        feeMinor: transfer.feeMinor,
        totalToPayMinor: transfer.totalToPayMinor,
        currency: transfer.sourceCurrency,
      });

      const walletFunding = await tx.fundingAttempt.findFirst({
        where: {
          transferId: transfer.id,
          method: 'SIMULATED_WALLET',
          status: AttemptStatus.SUCCEEDED,
        },
      });
      if (walletFunding && transfer.sourceCurrency === 'GBP') {
        await tx.user.update({
          where: { id: transfer.userId },
          data: {
            simulatedBalanceMinor: { increment: transfer.totalToPayMinor },
          },
        });
      }

      await recordAuditEvent(tx, {
        actorUserId: adminUserId,
        action: 'ADMIN_TRANSFER_REVIEW_REJECTED_REFUNDED',
        targetType: 'Transfer',
        targetId: transferId,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: { reason },
      });
    });

    await this.notifications.notifyTransferUpdate({
      userId: transfer.userId,
      email: transfer.user.email,
      type: 'TRANSFER_REFUNDED',
      title: 'Simulated Transfer Rejected & Refunded',
      message: `Your simulated transfer ${transfer.reference} was not approved during review and has been refunded.`,
      metadata: { transferId: transfer.id, reason },
    });

    const full = await this.loadFullTransfer(transfer.id);
    return toTransferDto(full);
  }
}
