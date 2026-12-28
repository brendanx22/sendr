import {
  LedgerAccount,
  LedgerAccountType,
  LedgerDirection,
  Prisma,
} from '@prisma/client';

export const LEDGER_ACCOUNT_CODES = {
  SIM_FUNDING_CLEARING_GBP: 'ASSET:SIM_FUNDING_CLEARING:GBP',
  CUSTOMER_IN_FLIGHT_GBP: 'LIABILITY:CUSTOMER_IN_FLIGHT:GBP',
  TRANSFER_FEES_GBP: 'REVENUE:TRANSFER_FEES:GBP',
  SIM_FX_CLEARING_GBP: 'ASSET:SIM_FX_CLEARING:GBP',
  SIM_FX_CLEARING_NGN: 'LIABILITY:SIM_FX_CLEARING:NGN',
  SIM_PAYOUT_POOL_NGN: 'ASSET:SIM_PAYOUT_POOL:NGN',
} as const;

const SYSTEM_ACCOUNTS: Array<{
  code: string;
  name: string;
  type: LedgerAccountType;
  currency: string;
}> = [
  {
    code: LEDGER_ACCOUNT_CODES.SIM_FUNDING_CLEARING_GBP,
    name: 'Simulated Customer Funding Clearing (GBP)',
    type: LedgerAccountType.ASSET,
    currency: 'GBP',
  },
  {
    code: LEDGER_ACCOUNT_CODES.CUSTOMER_IN_FLIGHT_GBP,
    name: 'Customer In-Flight Transfer Liability (GBP)',
    type: LedgerAccountType.LIABILITY,
    currency: 'GBP',
  },
  {
    code: LEDGER_ACCOUNT_CODES.TRANSFER_FEES_GBP,
    name: 'Simulated Transfer Fee Revenue (GBP)',
    type: LedgerAccountType.REVENUE,
    currency: 'GBP',
  },
  {
    code: LEDGER_ACCOUNT_CODES.SIM_FX_CLEARING_GBP,
    name: 'Simulated FX Settlement Clearing (GBP)',
    type: LedgerAccountType.ASSET,
    currency: 'GBP',
  },
  {
    code: LEDGER_ACCOUNT_CODES.SIM_FX_CLEARING_NGN,
    name: 'Simulated FX Settlement Clearing (NGN)',
    type: LedgerAccountType.LIABILITY,
    currency: 'NGN',
  },
  {
    code: LEDGER_ACCOUNT_CODES.SIM_PAYOUT_POOL_NGN,
    name: 'Simulated Nigerian Payout Pool (NGN)',
    type: LedgerAccountType.ASSET,
    currency: 'NGN',
  },
];

export class LedgerService {
  async ensureSystemAccounts(
    tx: Prisma.TransactionClient
  ): Promise<Map<string, LedgerAccount>> {
    const accounts = new Map<string, LedgerAccount>();
    for (const def of SYSTEM_ACCOUNTS) {
      const account = await tx.ledgerAccount.upsert({
        where: { code: def.code },
        update: {},
        create: def,
      });
      accounts.set(def.code, account);
    }
    return accounts;
  }

  private async postEntryIfAbsent(
    tx: Prisma.TransactionClient,
    params: {
      transferId: string;
      accountId: string;
      direction: LedgerDirection;
      amountMinor: bigint;
      currency: string;
      description: string;
      idempotencyKey: string;
    }
  ): Promise<void> {
    if (params.amountMinor <= 0n) return;
    await tx.ledgerEntry.upsert({
      where: { idempotencyKey: params.idempotencyKey },
      update: {},
      create: {
        transferId: params.transferId,
        accountId: params.accountId,
        direction: params.direction,
        amountMinor: params.amountMinor,
        currency: params.currency,
        description: params.description,
        idempotencyKey: params.idempotencyKey,
      },
    });
  }

  /**
   * Records customer funding:
   *   DEBIT  ASSET:SIM_FUNDING_CLEARING:GBP (totalToPay)
   *   CREDIT LIABILITY:CUSTOMER_IN_FLIGHT:GBP (sendAmount)
   *   CREDIT REVENUE:TRANSFER_FEES:GBP (fee)
   */
  async recordFunding(
    tx: Prisma.TransactionClient,
    params: {
      transferId: string;
      sendAmountMinor: bigint;
      feeMinor: bigint;
      totalToPayMinor: bigint;
      currency: string;
    }
  ): Promise<void> {
    const accounts = await this.ensureSystemAccounts(tx);
    const { transferId, sendAmountMinor, feeMinor, totalToPayMinor, currency } =
      params;

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.SIM_FUNDING_CLEARING_GBP)!.id,
      direction: LedgerDirection.DEBIT,
      amountMinor: totalToPayMinor,
      currency,
      description: 'Simulated customer funding captured',
      idempotencyKey: `fund:${transferId}:debit_clearing`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.CUSTOMER_IN_FLIGHT_GBP)!.id,
      direction: LedgerDirection.CREDIT,
      amountMinor: sendAmountMinor,
      currency,
      description: 'Customer principal held in flight',
      idempotencyKey: `fund:${transferId}:credit_in_flight`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.TRANSFER_FEES_GBP)!.id,
      direction: LedgerDirection.CREDIT,
      amountMinor: feeMinor,
      currency,
      description: 'Simulated transfer fee recognized',
      idempotencyKey: `fund:${transferId}:credit_fee`,
    });
  }

  /**
   * Records payout settlement across GBP and NGN legs:
   *   GBP: DEBIT LIABILITY:CUSTOMER_IN_FLIGHT:GBP / CREDIT ASSET:SIM_FX_CLEARING:GBP
   *   NGN: DEBIT ASSET:SIM_PAYOUT_POOL:NGN / CREDIT LIABILITY:SIM_FX_CLEARING:NGN
   */
  async recordPayoutPaid(
    tx: Prisma.TransactionClient,
    params: {
      transferId: string;
      sendAmountMinor: bigint;
      sourceCurrency: string;
      expectedPayoutMinor: bigint;
      destinationCurrency: string;
    }
  ): Promise<void> {
    const accounts = await this.ensureSystemAccounts(tx);
    const {
      transferId,
      sendAmountMinor,
      sourceCurrency,
      expectedPayoutMinor,
      destinationCurrency,
    } = params;

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.CUSTOMER_IN_FLIGHT_GBP)!.id,
      direction: LedgerDirection.DEBIT,
      amountMinor: sendAmountMinor,
      currency: sourceCurrency,
      description: 'Release customer principal upon payout confirmation',
      idempotencyKey: `paid:${transferId}:debit_in_flight`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.SIM_FX_CLEARING_GBP)!.id,
      direction: LedgerDirection.CREDIT,
      amountMinor: sendAmountMinor,
      currency: sourceCurrency,
      description: 'Settle GBP principal against simulated FX pool',
      idempotencyKey: `paid:${transferId}:credit_fx_gbp`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.SIM_FX_CLEARING_NGN)!.id,
      direction: LedgerDirection.DEBIT,
      amountMinor: expectedPayoutMinor,
      currency: destinationCurrency,
      description: 'NGN payout settlement obligation cleared',
      idempotencyKey: `paid:${transferId}:debit_fx_ngn`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.SIM_PAYOUT_POOL_NGN)!.id,
      direction: LedgerDirection.CREDIT,
      amountMinor: expectedPayoutMinor,
      currency: destinationCurrency,
      description: 'Simulated NGN payout disbursed to recipient',
      idempotencyKey: `paid:${transferId}:credit_payout_ngn`,
    });
  }

  /**
   * Reverses captured funding on refund:
   *   DEBIT  LIABILITY:CUSTOMER_IN_FLIGHT:GBP (sendAmount)
   *   DEBIT  REVENUE:TRANSFER_FEES:GBP (fee)
   *   CREDIT ASSET:SIM_FUNDING_CLEARING:GBP (totalToPay)
   */
  async recordRefund(
    tx: Prisma.TransactionClient,
    params: {
      transferId: string;
      sendAmountMinor: bigint;
      feeMinor: bigint;
      totalToPayMinor: bigint;
      currency: string;
    }
  ): Promise<void> {
    const accounts = await this.ensureSystemAccounts(tx);
    const { transferId, sendAmountMinor, feeMinor, totalToPayMinor, currency } =
      params;

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.CUSTOMER_IN_FLIGHT_GBP)!.id,
      direction: LedgerDirection.DEBIT,
      amountMinor: sendAmountMinor,
      currency,
      description: 'Reverse in-flight principal for customer refund',
      idempotencyKey: `refund:${transferId}:debit_in_flight`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.TRANSFER_FEES_GBP)!.id,
      direction: LedgerDirection.DEBIT,
      amountMinor: feeMinor,
      currency,
      description: 'Reverse fee revenue on refunded transfer',
      idempotencyKey: `refund:${transferId}:debit_fee`,
    });

    await this.postEntryIfAbsent(tx, {
      transferId,
      accountId: accounts.get(LEDGER_ACCOUNT_CODES.SIM_FUNDING_CLEARING_GBP)!.id,
      direction: LedgerDirection.CREDIT,
      amountMinor: totalToPayMinor,
      currency,
      description: 'Simulated customer refund returned',
      idempotencyKey: `refund:${transferId}:credit_clearing`,
    });
  }

  async verifyTransferBalance(
    tx: Prisma.TransactionClient,
    transferId: string
  ): Promise<{ balanced: boolean; totalsByCurrency: Record<string, { debits: bigint; credits: bigint }> }> {
    const entries = await tx.ledgerEntry.findMany({ where: { transferId } });
    const totalsByCurrency: Record<string, { debits: bigint; credits: bigint }> = {};

    for (const entry of entries) {
      if (!totalsByCurrency[entry.currency]) {
        totalsByCurrency[entry.currency] = { debits: 0n, credits: 0n };
      }
      if (entry.direction === LedgerDirection.DEBIT) {
        totalsByCurrency[entry.currency].debits += entry.amountMinor;
      } else {
        totalsByCurrency[entry.currency].credits += entry.amountMinor;
      }
    }

    const balanced = Object.values(totalsByCurrency).every(
      (t) => t.debits === t.credits
    );
    return { balanced, totalsByCurrency };
  }
}
