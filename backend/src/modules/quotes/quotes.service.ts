import { randomBytes } from 'node:crypto';
import { KycStatus, PrismaClient, Quote, TransferStatus } from '@prisma/client';
import {
  computeCorridorFee,
  CorridorDefinition,
  dailyLimitForKycStatus,
  findCorridor,
} from '../../config/corridors';
import { formatRationalRate, FxProvider } from '../../providers/fx/fx.provider';
import { MOCK_RATE_DISCLAIMER } from '../../providers/fx/mockFx.provider';
import { recordAuditEvent } from '../../shared/audit';
import {
  BadRequestError,
  NotFoundError,
  UnprocessableEntityError,
} from '../../shared/errors';
import { convertMinorUnits } from '../../shared/money';
import { RequestMeta } from '../auth/auth.service';
import { CreateQuoteInput, QuoteRateQuery } from './quotes.schemas';

const NON_COUNTING_TRANSFER_STATUSES: TransferStatus[] = [
  TransferStatus.PAYOUT_FAILED,
  TransferStatus.CANCELLED,
  TransferStatus.EXPIRED,
  TransferStatus.REJECTED,
  TransferStatus.REFUNDED,
];

function toSafeInt(value: bigint): number {
  const num = Number(value);
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Integer minor unit overflow: ${value.toString()}`);
  }
  return num;
}

function generateQuoteReference(): string {
  const suffix = randomBytes(4).toString('hex').toUpperCase();
  return `QT-${suffix}`;
}

export function startOfUtcDay(now = new Date()): Date {
  return new Date(
    Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 0, 0, 0, 0)
  );
}

export function toQuoteDto(quote: Quote, now = new Date()) {
  const remainingMs = quote.expiresAt.getTime() - now.getTime();
  const isExpired = remainingMs <= 0;
  const rateLabel = `1 ${quote.sourceCurrency} = ${formatRationalRate(
    quote.rateNum,
    quote.rateDen,
    2
  )} ${quote.destinationCurrency}`;

  return {
    id: quote.id,
    reference: quote.reference,
    sourceCurrency: quote.sourceCurrency,
    destinationCurrency: quote.destinationCurrency,
    sendAmountMinor: toSafeInt(quote.sendAmountMinor),
    feeMinor: toSafeInt(quote.feeMinor),
    totalToPayMinor: toSafeInt(quote.totalToPayMinor),
    receiveAmountMinor: toSafeInt(quote.receiveAmountMinor),
    exchangeRate: quote.exchangeRate.toString(),
    rateNum: toSafeInt(quote.rateNum),
    rateDen: toSafeInt(quote.rateDen),
    rateLabel,
    rateSource: quote.rateSource,
    isSimulated: quote.isSimulated,
    disclaimer: MOCK_RATE_DISCLAIMER,
    isExpired,
    isConsumed: quote.consumedAt !== null,
    remainingSeconds: isExpired ? 0 : Math.ceil(remainingMs / 1000),
    createdAt: quote.createdAt,
    expiresAt: quote.expiresAt,
    consumedAt: quote.consumedAt,
  };
}

export class QuotesService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly fxProvider: FxProvider
  ) {}

  private resolveCorridorOrThrow(
    sourceCurrency: string,
    destinationCurrency: string
  ): CorridorDefinition {
    const corridor = findCorridor(sourceCurrency, destinationCurrency);
    if (!corridor || !corridor.isLive) {
      throw new BadRequestError(
        `Corridor ${sourceCurrency} -> ${destinationCurrency} is not available`,
        'CORRIDOR_NOT_LIVE'
      );
    }
    return corridor;
  }

  async getSentTodayMinor(
    userId: string,
    sourceCurrency: string,
    now = new Date()
  ): Promise<bigint> {
    const aggregate = await this.prisma.transfer.aggregate({
      where: {
        userId,
        sourceCurrency,
        createdAt: { gte: startOfUtcDay(now) },
        status: { notIn: NON_COUNTING_TRANSFER_STATUSES },
      },
      _sum: { sendAmountMinor: true },
    });
    return aggregate._sum.sendAmountMinor ?? 0n;
  }

  async getRateAndLimits(userId: string, query: QuoteRateQuery) {
    const corridor = this.resolveCorridorOrThrow(
      query.sourceCurrency,
      query.destinationCurrency
    );
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { kycStatus: true },
    });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    const [fx, sentTodayMinor] = await Promise.all([
      this.fxProvider.getRate(corridor.sendCurrency, corridor.receiveCurrency),
      this.getSentTodayMinor(userId, corridor.sendCurrency),
    ]);

    const dailyLimitMinor = dailyLimitForKycStatus(corridor, user.kycStatus);
    const remaining = dailyLimitMinor - sentTodayMinor;
    const dailyRemainingMinor = remaining > 0n ? remaining : 0n;

    return {
      corridor: corridor.id,
      sourceCurrency: fx.sourceCurrency,
      destinationCurrency: fx.destinationCurrency,
      rateNum: toSafeInt(fx.rateNum),
      rateDen: toSafeInt(fx.rateDen),
      exchangeRate: fx.rateDecimal,
      rateLabel: `1 ${fx.sourceCurrency} = ${formatRationalRate(fx.rateNum, fx.rateDen, 2)} ${fx.destinationCurrency}`,
      rateSource: fx.rateSource,
      isSimulated: fx.isSimulated,
      disclaimer: fx.disclaimer,
      feeRules: {
        flatMinor: toSafeInt(corridor.fee.flatMinor),
        basisPoints: corridor.fee.basisPoints,
        minFeeMinor: toSafeInt(corridor.fee.minFeeMinor),
        maxFeeMinor: toSafeInt(corridor.fee.maxFeeMinor),
      },
      limits: {
        kycStatus: user.kycStatus,
        minSendMinor: toSafeInt(corridor.minSendMinor),
        maxSendPerTransferMinor: toSafeInt(corridor.maxSendPerTransferMinor),
        dailyLimitMinor: toSafeInt(dailyLimitMinor),
        sentTodayMinor: toSafeInt(sentTodayMinor),
        dailyRemainingMinor: toSafeInt(dailyRemainingMinor),
        sourceOfFundsThresholdMinor: toSafeInt(corridor.sourceOfFundsThresholdMinor),
      },
      quoteTtlSeconds: Math.floor(corridor.quoteTtlMs / 1000),
      fetchedAt: fx.fetchedAt,
    };
  }

  async createQuote(
    userId: string,
    input: CreateQuoteInput,
    meta: RequestMeta
  ) {
    const corridor = this.resolveCorridorOrThrow(
      input.sourceCurrency,
      input.destinationCurrency
    );

    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, role: true, kycStatus: true },
    });
    if (!user) {
      throw new NotFoundError('User not found');
    }

    const sendAmountMinor = BigInt(input.sendAmountMinor);
    if (sendAmountMinor < corridor.minSendMinor) {
      throw new UnprocessableEntityError(
        `Minimum send amount is ${toSafeInt(corridor.minSendMinor)} pence (${corridor.sendCurrency}).`,
        'BELOW_MINIMUM_SEND',
        { minSendMinor: toSafeInt(corridor.minSendMinor) }
      );
    }
    if (sendAmountMinor > corridor.maxSendPerTransferMinor) {
      throw new UnprocessableEntityError(
        `Maximum per transfer is ${toSafeInt(corridor.maxSendPerTransferMinor)} pence (${corridor.sendCurrency}).`,
        'ABOVE_MAXIMUM_SEND',
        { maxSendPerTransferMinor: toSafeInt(corridor.maxSendPerTransferMinor) }
      );
    }

    const now = new Date();
    const sentTodayMinor = await this.getSentTodayMinor(
      userId,
      corridor.sendCurrency,
      now
    );
    const dailyLimitMinor = dailyLimitForKycStatus(corridor, user.kycStatus);
    const remainingMinor =
      dailyLimitMinor > sentTodayMinor ? dailyLimitMinor - sentTodayMinor : 0n;

    if (sendAmountMinor > remainingMinor) {
      throw new UnprocessableEntityError(
        'This exceeds your daily sending limit.',
        'DAILY_LIMIT_EXCEEDED',
        {
          dailyLimitMinor: toSafeInt(dailyLimitMinor),
          dailyRemainingMinor: toSafeInt(remainingMinor),
        }
      );
    }

    const fx = await this.fxProvider.getRate(
      corridor.sendCurrency,
      corridor.receiveCurrency
    );

    const feeMinor = computeCorridorFee(sendAmountMinor, corridor.fee);
    const totalToPayMinor = sendAmountMinor + feeMinor;
    const receiveAmountMinor = convertMinorUnits({
      amountMinor: sendAmountMinor,
      sourceCurrency: corridor.sendCurrency,
      targetCurrency: corridor.receiveCurrency,
      rateNum: fx.rateNum,
      rateDen: fx.rateDen,
    });

    const expiresAt = new Date(now.getTime() + corridor.quoteTtlMs);
    const reference = generateQuoteReference();

    const quote = await this.prisma.$transaction(async (tx) => {
      const created = await tx.quote.create({
        data: {
          reference,
          userId: user.id,
          sourceCurrency: corridor.sendCurrency,
          destinationCurrency: corridor.receiveCurrency,
          sendAmountMinor,
          feeMinor,
          totalToPayMinor,
          receiveAmountMinor,
          exchangeRate: fx.rateDecimal,
          rateNum: fx.rateNum,
          rateDen: fx.rateDen,
          rateSource: fx.rateSource,
          isSimulated: fx.isSimulated,
          expiresAt,
          createdAt: now,
        },
      });

      await recordAuditEvent(tx, {
        actorUserId: user.id,
        actorRole: user.role,
        action: 'QUOTE_CREATED',
        targetType: 'Quote',
        targetId: created.id,
        ipAddress: meta.ipAddress,
        requestId: meta.requestId,
        metadata: {
          reference: created.reference,
          sendAmountMinor: toSafeInt(sendAmountMinor),
          receiveAmountMinor: toSafeInt(receiveAmountMinor),
          simulated: true,
        },
      });

      return created;
    });

    return toQuoteDto(quote, now);
  }

  async getById(userId: string, quoteId: string) {
    const quote = await this.prisma.quote.findFirst({
      where: { id: quoteId, userId },
    });
    if (!quote) {
      throw new NotFoundError('Quote not found', 'QUOTE_NOT_FOUND');
    }
    return toQuoteDto(quote);
  }
}

export function assertQuoteUsable(
  quote: Quote | null,
  userId: string,
  now = new Date()
): Quote {
  if (!quote || quote.userId !== userId) {
    throw new NotFoundError('Quote not found', 'QUOTE_NOT_FOUND');
  }
  if (quote.consumedAt !== null) {
    throw new UnprocessableEntityError(
      'This quote has already been used for a transfer.',
      'QUOTE_ALREADY_USED'
    );
  }
  if (quote.expiresAt <= now) {
    throw new UnprocessableEntityError(
      'This quote has expired. Please request a new quote.',
      'QUOTE_EXPIRED'
    );
  }
  return quote;
}

export { KycStatus };
