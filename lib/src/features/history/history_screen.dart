import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/theme/app_theme.dart';
import 'history_service.dart';
import 'transaction.dart';

enum _HistoryFilter { all, deposit, withdrawal }

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _HistoryFilter _selectedFilter = _HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(historyServiceProvider);
    final previewEmptyState =
        GoRouterState.of(context).uri.queryParameters['previewEmpty'] == 'true';
    final visibleTransactions = previewEmptyState
        ? <Transaction>[]
        : transactions.where(_matchesFilter).toList();
    final dateFormat = DateFormat('dd.MM.yyyy');

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const SizedBox(height: 16),
                const _HistoryHeader(),
                const SizedBox(height: 26),
                _FilterPills(
                  selected: _selectedFilter,
                  onSelected: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: visibleTransactions.isEmpty
                      ? const _EmptyHistory()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 132),
                          itemCount: visibleTransactions.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final tx = visibleTransactions[index];
                            return _TransactionTile(
                              transaction: tx,
                              dateFormat: dateFormat,
                              onTap: () => _showTransactionDetails(tx),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _matchesFilter(Transaction transaction) {
    switch (_selectedFilter) {
      case _HistoryFilter.all:
        return true;
      case _HistoryFilter.deposit:
        return transaction.direction == TransactionDirection.deposit;
      case _HistoryFilter.withdrawal:
        return transaction.direction == TransactionDirection.withdrawal;
    }
  }

  void _showTransactionDetails(Transaction transaction) {
    context.push('/transfer-detail', extra: transaction);
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
                child: const SizedBox(
                  width: 58,
                  height: 58,
                  child: Icon(
                    Icons.chevron_left_rounded,
                    color: AppTheme.primaryColor,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),
          const Text(
            'My Transactions',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPills extends StatelessWidget {
  final _HistoryFilter selected;
  final ValueChanged<_HistoryFilter> onSelected;

  const _FilterPills({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          _FilterPill(
            label: 'All',
            selected: selected == _HistoryFilter.all,
            onTap: () => onSelected(_HistoryFilter.all),
          ),
          const SizedBox(width: 12),
          _FilterPill(
            label: 'Deposit of funds',
            selected: selected == _HistoryFilter.deposit,
            onTap: () => onSelected(_HistoryFilter.deposit),
          ),
          const SizedBox(width: 12),
          _FilterPill(
            label: 'Withdrawal of funds',
            selected: selected == _HistoryFilter.withdrawal,
            onTap: () => onSelected(_HistoryFilter.withdrawal),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.primaryColor : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final DateFormat dateFormat;
  final VoidCallback onTap;

  const _TransactionTile({
    required this.transaction,
    required this.dateFormat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDeposit = transaction.direction == TransactionDirection.deposit;
    final amountColor =
        isDeposit && transaction.status != TransactionStatus.failed
        ? AppTheme.successColor
        : AppTheme.textPrimary;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 94,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              _StatusIcon(transaction: transaction),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.recipientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _FundingSourceLine(),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_amountSign(transaction)} ${transaction.amountUsd.toStringAsFixed(2)} \$',
                    style: TextStyle(
                      color: amountColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    dateFormat.format(transaction.timestamp),
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FundingSourceLine extends StatelessWidget {
  const _FundingSourceLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        _MastercardMark(),
        SizedBox(width: 8),
        Flexible(
          child: Text(
            'MasterCard **** 9918',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _MastercardMark extends StatelessWidget {
  const _MastercardMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 25,
      height: 16,
      child: Stack(
        children: [
          Positioned(
            left: 1,
            top: 3,
            child: Container(
              width: 13,
              height: 13,
              decoration: const BoxDecoration(
                color: Color(0xFFFF3B30),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 1,
            top: 3,
            child: Container(
              width: 13,
              height: 13,
              decoration: const BoxDecoration(
                color: Color(0xFFFFB000),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final Transaction transaction;

  const _StatusIcon({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final color = _transactionAccentColor(transaction);

    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
      child: Icon(_transactionIcon(transaction), color: color, size: 22),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppTheme.primaryColor,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No transactions yet',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your deposits and withdrawals will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _transactionIcon(Transaction transaction) {
  if (transaction.status == TransactionStatus.failed) {
    return Icons.close_rounded;
  }

  switch (transaction.direction) {
    case TransactionDirection.deposit:
      return Icons.arrow_downward_rounded;
    case TransactionDirection.withdrawal:
      return Icons.arrow_upward_rounded;
  }
}

Color _transactionAccentColor(Transaction transaction) {
  if (transaction.status == TransactionStatus.failed) {
    return AppTheme.errorColor;
  }

  switch (transaction.direction) {
    case TransactionDirection.deposit:
      return AppTheme.successColor;
    case TransactionDirection.withdrawal:
      return AppTheme.textSecondary;
  }
}

String _amountSign(Transaction transaction) {
  if (transaction.direction == TransactionDirection.deposit) {
    return '+';
  }
  return '-';
}
