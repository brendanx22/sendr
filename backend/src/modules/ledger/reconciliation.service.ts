import { LedgerDirection, PrismaClient, TransferStatus } from '@prisma/client';

export interface CurrencyTotals {
  currency: string;
  totalDebitsMinor: string;
  totalCreditsMinor: string;
  balanced: boolean;
}

export interface ReconciliationDiscrepancy {
  transferId: string;
  reference: string;
  status: TransferStatus;
  reason: string;
}

export interface ReconciliationReport {
  generatedAt: string;
  simulationMode: boolean;
  globalBalanced: boolean;
  currencyTotals: CurrencyTotals[];
  accounts: Array<{
    code: string;
    name: string;
    type: string;
    currency: string;
    debitsMinor: string;
    creditsMinor: string;
    netMinor: string;
  }>;
  transfersChecked: number;
  discrepancies: ReconciliationDiscrepancy[];
}

export class ReconciliationService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly simulationMode: boolean
  ) {}

  async runReconciliation(): Promise<ReconciliationReport> {
    const [accounts, entries, transfers] = await Promise.all([
      this.prisma.ledgerAccount.findMany({ orderBy: { code: 'asc' } }),
      this.prisma.ledgerEntry.findMany(),
      this.prisma.transfer.findMany({
        select: { id: true, reference: true, status: true },
      }),
    ]);

    const byCurrency = new Map<string, { debits: bigint; credits: bigint }>();
    const byAccount = new Map<string, { debits: bigint; credits: bigint }>();
    const byTransfer = new Map<
      string,
      Map<string, { debits: bigint; credits: bigint }>
    >();

    for (const entry of entries) {
      const cur = byCurrency.get(entry.currency) ?? { debits: 0n, credits: 0n };
      const acc = byAccount.get(entry.accountId) ?? { debits: 0n, credits: 0n };
      let txMap = byTransfer.get(entry.transferId);
      if (!txMap) {
        txMap = new Map();
        byTransfer.set(entry.transferId, txMap);
      }
      const txCur = txMap.get(entry.currency) ?? { debits: 0n, credits: 0n };

      if (entry.direction === LedgerDirection.DEBIT) {
        cur.debits += entry.amountMinor;
        acc.debits += entry.amountMinor;
        txCur.debits += entry.amountMinor;
      } else {
        cur.credits += entry.amountMinor;
        acc.credits += entry.amountMinor;
        txCur.credits += entry.amountMinor;
      }

      byCurrency.set(entry.currency, cur);
      byAccount.set(entry.accountId, acc);
      txMap.set(entry.currency, txCur);
    }

    const currencyTotals: CurrencyTotals[] = Array.from(byCurrency.entries()).map(
      ([currency, totals]) => ({
        currency,
        totalDebitsMinor: totals.debits.toString(),
        totalCreditsMinor: totals.credits.toString(),
        balanced: totals.debits === totals.credits,
      })
    );

    const discrepancies: ReconciliationDiscrepancy[] = [];
    const expectedLedgerStatuses = new Set<TransferStatus>([
      TransferStatus.FUNDED,
      TransferStatus.COMPLIANCE_REVIEW,
      TransferStatus.MANUAL_REVIEW,
      TransferStatus.SETTLEMENT_PENDING,
      TransferStatus.PAYOUT_PENDING,
      TransferStatus.PAID,
      TransferStatus.PAYOUT_FAILED,
      TransferStatus.REFUND_PENDING,
      TransferStatus.REFUNDED,
    ]);

    for (const transfer of transfers) {
      const txCurMap = byTransfer.get(transfer.id);
      if (expectedLedgerStatuses.has(transfer.status) && !txCurMap) {
        discrepancies.push({
          transferId: transfer.id,
          reference: transfer.reference,
          status: transfer.status,
          reason: 'Missing expected ledger entries for funded/settled transfer',
        });
        continue;
      }

      if (txCurMap) {
        for (const [currency, totals] of txCurMap.entries()) {
          if (totals.debits !== totals.credits) {
            discrepancies.push({
              transferId: transfer.id,
              reference: transfer.reference,
              status: transfer.status,
              reason: `Unbalanced ${currency} entries: debits=${totals.debits.toString()} credits=${totals.credits.toString()}`,
            });
          }
        }
      }
    }

    const globalBalanced =
      currencyTotals.every((c) => c.balanced) && discrepancies.length === 0;

    return {
      generatedAt: new Date().toISOString(),
      simulationMode: this.simulationMode,
      globalBalanced,
      currencyTotals,
      accounts: accounts.map((a) => {
        const totals = byAccount.get(a.id) ?? { debits: 0n, credits: 0n };
        return {
          code: a.code,
          name: a.name,
          type: a.type,
          currency: a.currency,
          debitsMinor: totals.debits.toString(),
          creditsMinor: totals.credits.toString(),
          netMinor: (totals.debits - totals.credits).toString(),
        };
      }),
      transfersChecked: transfers.length,
      discrepancies,
    };
  }
}
