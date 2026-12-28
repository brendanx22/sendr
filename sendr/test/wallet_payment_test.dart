import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/money/money.dart';
import 'package:sendr/src/features/funding/funding_screen.dart';
import 'package:sendr/src/features/recipients/recipient.dart';
import 'package:sendr/src/features/transfer/data/payment_service.dart';
import 'package:sendr/src/features/transfer/data/transfer_models.dart';
import 'package:sendr/src/features/transfer/send_flow_controller.dart';
import 'package:sendr/src/features/transfer/send_payment_screen.dart';
import 'package:sendr/src/features/wallet/wallet_balance_service.dart';
import 'package:sendr/src/shared/theme/app_theme.dart';

class _SeededSendFlowController extends SendFlowController {
  final SendFlowState _seed;

  _SeededSendFlowController(this._seed);

  @override
  SendFlowState? build() => _seed;
}

class _LowBalanceWalletNotifier extends WalletBalanceNotifier {
  @override
  Map<String, Money> build() => const {'GBP': Money(500, 'GBP')}; // £5.00
}

void main() {
  final sampleQuote = Quote(
    id: 'q-wallet',
    sendAmount: const Money(10000, 'GBP'),
    fee: const Money(248, 'GBP'),
    totalToPay: const Money(10248, 'GBP'), // £102.48
    receiveAmount: const Money(15000000, 'NGN'),
    rateNum: 150000,
    rateDen: 100,
    rateLabel: '1 GBP = 1,500.00 NGN',
    createdAt: DateTime(2026, 12, 18),
    expiresAt: DateTime(2026, 12, 19),
  );

  final sampleRecipient = Recipient(
    id: 'r-1',
    name: 'Aisha Bello',
    bankName: 'GTBank',
    accountNumber: '0123456781',
    receiveCountry: 'NG',
  );

  group('WalletBalanceNotifier', () {
    test('debits idempotently and rejects insufficient balance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(walletBalanceProvider.notifier);
      expect(notifier.balanceFor('GBP'), const Money(1250558, 'GBP'));

      // Debit twice with the same key -> only deducted once
      notifier.debit(const Money(2500, 'GBP'), idempotencyKey: 'tx-1');
      notifier.debit(const Money(2500, 'GBP'), idempotencyKey: 'tx-1');
      expect(notifier.balanceFor('GBP'), const Money(1248058, 'GBP'));

      // Excess amount throws insufficientBalance without altering balance
      expect(
        () => notifier.debit(
          const Money(2000000, 'GBP'),
          idempotencyKey: 'tx-too-big',
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.insufficientBalance,
          ),
        ),
      );
      expect(notifier.balanceFor('GBP'), const Money(1248058, 'GBP'));
    });

    test(
      'MockPaymentService succeeds for wallet without card decline rule',
      () async {
        final payments = MockPaymentService();
        final quoteEndingIn13 = Quote(
          id: 'q-13',
          sendAmount: const Money(1000, 'GBP'),
          fee: const Money(13, 'GBP'),
          totalToPay: const Money(1013, 'GBP'),
          receiveAmount: const Money(1500000, 'NGN'),
          rateNum: 150000,
          rateDen: 100,
          rateLabel: '1 GBP = 1,500.00 NGN',
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        );

        final res = await payments.charge(
          quote: quoteEndingIn13,
          method: const PaymentMethodRef(
            kind: PaymentMethodKind.wallet,
            id: 'sendr_wallet_GBP',
            displayName: 'SendR GBP Balance',
          ),
          idempotencyKey: 'wal-13',
        );
        expect(res.paymentRef, startsWith('wal_'));
      },
    );
  });

  group('SendPaymentScreen', () {
    testWidgets('allows sending directly from SendR balance without top-up', (
      tester,
    ) async {
      final seeded = SendFlowState(
        sendAmount: sampleQuote.sendAmount,
        quote: sampleQuote,
        recipient: sampleRecipient,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sendFlowControllerProvider.overrideWith(
              () => _SeededSendFlowController(seeded),
            ),
          ],
          child: const MaterialApp(home: SendPaymentScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SendR GBP Balance'), findsOneWidget);
      expect(find.text('No top-up needed'), findsOneWidget);
      expect(find.text('£12,505.58 available • Instant'), findsOneWidget);
      expect(find.text('Pay with SendR Balance'), findsOneWidget);
      expect(find.text('Top up'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'shows shortfall and Top up option when wallet balance is low',
      (tester) async {
        final seeded = SendFlowState(
          sendAmount: sampleQuote.sendAmount,
          quote: sampleQuote,
          recipient: sampleRecipient,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sendFlowControllerProvider.overrideWith(
                () => _SeededSendFlowController(seeded),
              ),
              walletBalanceProvider.overrideWith(_LowBalanceWalletNotifier.new),
            ],
            child: const MaterialApp(home: SendPaymentScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SendR GBP Balance'), findsOneWidget);
        expect(find.text('No top-up needed'), findsNothing);
        expect(find.textContaining('short)'), findsOneWidget);
        expect(find.text('Top up'), findsOneWidget);
        expect(find.text('Pay with SendR Balance'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('FundingScreen tops up simulated GBP test wallet', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme.copyWith(
              splashFactory: InkRipple.splashFactory,
            ),
            home: const FundingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Simulated GBP Test Wallet'), findsOneWidget);
      expect(find.text('£12,505.58'), findsOneWidget);

      await tester.tap(find.text('Top up +£100'));
      await tester.pumpAndSettle();

      expect(find.text('£12,605.58'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
