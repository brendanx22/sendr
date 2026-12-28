import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sendr/src/core/config/corridor_config.dart';
import 'package:sendr/src/core/config/corridors.dart';
import 'package:sendr/src/core/money/money.dart';
import 'package:sendr/src/features/auth/auth_service.dart';
import 'package:sendr/src/features/recipients/recipient.dart';
import 'package:sendr/src/features/recipients/recipient_service.dart';
import 'package:sendr/src/features/transfer/data/payment_service.dart';
import 'package:sendr/src/features/transfer/data/quote_service.dart';
import 'package:sendr/src/features/transfer/data/transfer_models.dart';
import 'package:sendr/src/features/transfer/data/transfer_service.dart';
import 'package:sendr/src/features/transfer/fx_service.dart';
import 'package:sendr/src/features/transfer/send_flow_controller.dart';
import 'package:sendr/src/core/routing.dart';

/// Deterministic FX: NGN 1500/USD, GBP 1/1.27 per USD — reproduces the
/// static 1905 NGN/GBP cross the quote tests were written against, and
/// keeps `_ensureLiveRates` from waiting on the network in tests.
class _FixedFxService extends FxService {
  @override
  Stream<FxRate> build() => Stream.value(
    FxRate(
      rate: 1500.0,
      rates: const {'NGN': 1500.0, 'GBP': 0.7874015748031497},
      timestamp: DateTime(2026),
    ),
  );
}

final _fxOverride = fxServiceProvider.overrideWith(_FixedFxService.new);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final liveCorridor = kCorridors.firstWhere((c) => c.isLive);

  group('Corridor config', () {
    test('exactly one live corridor with coming-soon alternatives', () {
      expect(kCorridors.where((c) => c.isLive).length, 1);
      expect(kCorridors.length, greaterThanOrEqualTo(3));
      final currencies = kCorridors.map((c) => c.receiveCurrency).toSet();
      expect(currencies.length, kCorridors.length);
    });

    test('corridors differ in fee model, limits, fields and quick amounts', () {
      final gh = kCorridors.firstWhere((c) => c.receiveCountry == 'GH');
      final ke = kCorridors.firstWhere((c) => c.receiveCountry == 'KE');
      expect(gh.fee.percent, isNot(liveCorridor.fee.percent));
      expect(
        gh.dailyLimit[KycTier.basic],
        isNot(liveCorridor.dailyLimit[KycTier.basic]),
      );
      expect(
        gh.quickAmounts.map((m) => m.minorUnits).toSet(),
        isNot(liveCorridor.quickAmounts.map((m) => m.minorUnits).toSet()),
      );
      expect(gh.recipientFields[PayoutMethodType.mobileWallet], isNotNull);
      expect(
        liveCorridor.recipientFields[PayoutMethodType.mobileWallet],
        isNull,
      );
      expect(ke.receiveCurrency, 'KES');
    });

    test('recipient field patterns come from config', () {
      final bankFields = liveCorridor.recipientFields[PayoutMethodType.bank]!;
      final accountField = bankFields.firstWhere(
        (f) => f.key == 'accountNumber',
      );
      expect(accountField.pattern!.hasMatch('0123456789'), isTrue);
      expect(accountField.pattern!.hasMatch('123'), isFalse);
    });
  });

  group('FeeModel', () {
    test('computes flat + percent with min/max clamping', () {
      const fee = FeeModel(
        flat: Money(99, 'GBP'),
        percent: 1.5,
        minFee: Money(150, 'GBP'),
        maxFee: Money(999, 'GBP'),
      );
      // £10 -> 99p + 15p = 114p -> clamped to min 150p
      expect(fee.compute(const Money(1000, 'GBP')), const Money(150, 'GBP'));
      // £100 -> 99p + 150p = 249p
      expect(fee.compute(const Money(10000, 'GBP')), const Money(249, 'GBP'));
      // £10,000 -> 99 + 15000 = capped at 999p
      expect(fee.compute(const Money(1000000, 'GBP')), const Money(999, 'GBP'));
    });
  });

  group('MockQuoteService', () {
    late ProviderContainer container;
    late QuoteService quotes;

    setUp(() {
      container = ProviderContainer(overrides: [_fxOverride]);
      quotes = container.read(quoteServiceProvider);
    });

    tearDown(() => container.dispose());

    test('rejects amounts outside corridor limits', () async {
      await expectLater(
        quotes.getQuote(
          sendAmount: const Money(1, 'GBP'), // £0.01 < £1 min
          corridor: liveCorridor,
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.belowMinimum,
          ),
        ),
      );
      await expectLater(
        quotes.getQuote(
          sendAmount: const Money(60000000, 'GBP'), // £600k > £5k max
          corridor: liveCorridor,
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.aboveMaximum,
          ),
        ),
      );
    });

    test('quote math is exact and fee matches config', () async {
      final q = await quotes.getQuote(
        sendAmount: const Money(10000, 'GBP'), // £100
        corridor: liveCorridor,
      );
      expect(q.sendAmount, const Money(10000, 'GBP'));
      expect(q.fee, liveCorridor.fee.compute(const Money(10000, 'GBP')));
      expect(
        q.totalToPay.minorUnits,
        q.sendAmount.minorUnits + q.fee.minorUnits,
      );
      expect(q.receiveAmount.currencyCode, 'NGN');
      expect(q.receiveAmount.minorUnits, greaterThan(0));
      expect(q.isExpired, isFalse);
      expect(q.expiresAt.isAfter(q.createdAt), isTrue);
    });
  });

  group('MockPaymentService', () {
    late PaymentService payments;

    Quote quoteWithTotal(int minor) => Quote(
      id: 'q1',
      sendAmount: Money(minor, 'GBP'),
      fee: const Money(0, 'GBP'),
      totalToPay: Money(minor, 'GBP'),
      receiveAmount: Money(minor * 1500, 'NGN'),
      rateNum: 150000,
      rateDen: 100,
      rateLabel: '1 GBP = 1,500.00 NGN',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );

    const method = PaymentMethodRef(
      kind: PaymentMethodKind.card,
      id: 'card1',
      displayName: 'Visa •••• 4242',
      lastFour: '4242',
      brand: 'Visa',
    );

    setUp(() => payments = MockPaymentService());

    test('declines totals whose minor units end in 13', () async {
      await expectLater(
        payments.charge(
          quote: quoteWithTotal(1013),
          method: method,
          idempotencyKey: 'k1',
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.cardDeclined,
          ),
        ),
      );
    });

    test('same idempotency key never charges twice', () async {
      final q = quoteWithTotal(5000);
      final r1 = await payments.charge(
        quote: q,
        method: method,
        idempotencyKey: 'same-key',
      );
      final r2 = await payments.charge(
        quote: q,
        method: method,
        idempotencyKey: 'same-key',
      );
      expect(r1.paymentRef, r2.paymentRef);
    });
  });

  group('MockRecipientService', () {
    late RecipientService recipients;

    setUp(() => recipients = MockRecipientService());

    test('all-zero account numbers are not found', () async {
      await expectLater(
        recipients.resolveAccountName(
          bankId: 'gtb',
          accountNumber: '0000000000',
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.accountNotFound,
          ),
        ),
      );
    });

    test('names containing Test resolve predictably', () async {
      final r = await recipients.resolveAccountName(
        bankId: 'gtb',
        accountNumber: 'Test123456',
      );
      expect(r.accountName, 'Test User');
      expect(r.verified, isTrue);
    });

    test('normal accounts resolve a plausible name', () async {
      final r = await recipients.resolveAccountName(
        bankId: 'gtb',
        accountNumber: '0123456781',
      );
      expect(r.accountName, isNotEmpty);
    });

    test('banks are served per receive country', () async {
      expect((await recipients.banksFor('NG')).length, greaterThan(3));
      expect(await recipients.banksFor('GH'), isNotEmpty);
      expect(await recipients.banksFor('XX'), isEmpty);
    });
  });

  group('MockTransferService', () {
    late TransferService transfers;
    late QuoteService quotes;
    late ProviderContainer container;

    final recipient = Recipient(
      id: 'r1',
      name: 'Aisha Bello',
      bankName: 'GTBank',
      accountNumber: '0123456781',
      receiveCountry: 'NG',
    );
    const method = PaymentMethodRef(
      kind: PaymentMethodKind.card,
      id: 'c1',
      displayName: 'Visa •••• 4242',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer(overrides: [_fxOverride]);
      transfers = container.read(transferServiceProvider);
      quotes = container.read(quoteServiceProvider);
    });

    tearDown(() => container.dispose());

    Future<Transfer> makeTransfer({
      String key = 'k',
      String name = 'Aisha Bello',
    }) async {
      final quote = await quotes.getQuote(
        sendAmount: const Money(10000, 'GBP'),
        corridor: liveCorridor,
      );
      return transfers.create(
        quote: quote,
        recipient: Recipient(
          id: 'rx',
          name: name,
          bankName: 'GTBank',
          accountNumber: '0123456781',
          receiveCountry: 'NG',
        ),
        method: method,
        purpose: 'Family support',
        sourceOfFunds: null,
        idempotencyKey: key,
      );
    }

    test('idempotent create returns the same transfer', () async {
      final t1 = await makeTransfer(key: 'dup-key');
      final t2 = await makeTransfer(key: 'dup-key');
      expect(t1.id, t2.id);
      expect(t1.reference, t2.reference);
      expect((await transfers.list()).length, 1);
    });

    test('expired quotes cannot be submitted', () async {
      final quote = await quotes.getQuote(
        sendAmount: const Money(10000, 'GBP'),
        corridor: liveCorridor,
      );
      final expired = Quote(
        id: quote.id,
        sendAmount: quote.sendAmount,
        fee: quote.fee,
        totalToPay: quote.totalToPay,
        receiveAmount: quote.receiveAmount,
        rateNum: quote.rateNum,
        rateDen: quote.rateDen,
        rateLabel: quote.rateLabel,
        createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
        expiresAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );
      await expectLater(
        transfers.create(
          quote: expired,
          recipient: recipient,
          method: method,
          purpose: 'Family support',
          sourceOfFunds: null,
          idempotencyKey: 'exp-key',
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.quoteExpired,
          ),
        ),
      );
    });

    test('recipient named Fail ends failed then refunded', () async {
      final t = await makeTransfer(key: 'fail-key', name: 'Fail Case');
      expect(t.status, TransferStatus.paymentPending);

      // paymentReceived at ~1.5s, then failed immediately after.
      await Future.delayed(const Duration(milliseconds: 2200));
      final failed = await transfers.get(t.id);
      expect(failed?.status, TransferStatus.failed);
      expect(failed?.failureReason, isNotNull);
      expect(failed?.refundStatus, 'pending');

      // Refund completes ~3s after failure.
      await Future.delayed(const Duration(seconds: 4));
      final refunded = await transfers.get(t.id);
      expect(refunded?.refundStatus, 'completed');
    });

    test('transfers persist across service instances', () async {
      final t = await makeTransfer(key: 'persist-key');
      final fresh = MockTransferService();
      final loaded = await fresh.get(t.id);
      expect(loaded?.id, t.id);
      expect(loaded?.status, isNotNull);
    });
  });

  group('SendFlowController', () {
    late ProviderContainer container;
    late SendFlowController controller;
    late CorridorConfig corridor;

    setUp(() {
      container = ProviderContainer(overrides: [_fxOverride]);
      controller = container.read(sendFlowControllerProvider.notifier);
      corridor = liveCorridor;
    });

    tearDown(() => container.dispose());

    test('holds state across steps and clears on completion', () async {
      await controller.setAmount(const Money(10000, 'GBP'), corridor);
      expect(container.read(sendFlowControllerProvider)?.quote, isNotNull);

      controller.setRecipient(
        Recipient(
          id: 'r1',
          name: 'Aisha',
          bankName: 'GTBank',
          accountNumber: '0123456781',
          receiveCountry: 'NG',
        ),
        PayoutMethodType.bank,
      );
      controller.setPaymentMethod(
        const PaymentMethodRef(
          kind: PaymentMethodKind.card,
          id: 'c1',
          displayName: 'Visa',
        ),
      );
      controller.setPurpose('Family support');

      final state = container.read(sendFlowControllerProvider);
      expect(state?.recipient?.name, 'Aisha');
      expect(state?.paymentMethod, isNotNull);
      expect(state?.purpose, 'Family support');

      final key1 = controller.ensureIdempotencyKey();
      final key2 = controller.ensureIdempotencyKey();
      expect(key1, key2); // stable across retries

      final transfer = await controller.submit(corridor);
      expect(transfer.id, isNotEmpty);
      expect(
        container.read(sendFlowControllerProvider)?.transferId,
        transfer.id,
      );

      controller.clear();
      expect(container.read(sendFlowControllerProvider), isNull);
    });

    test('resetForAnother keeps recipient but resets the rest', () async {
      await controller.setAmount(const Money(5000, 'GBP'), corridor);
      controller.setRecipient(
        Recipient(
          id: 'r1',
          name: 'Aisha',
          bankName: 'GTBank',
          accountNumber: '0123456781',
          receiveCountry: 'NG',
        ),
        PayoutMethodType.bank,
      );
      controller.setPurpose('Gift');
      controller.resetForAnother();
      final s = container.read(sendFlowControllerProvider);
      expect(s?.recipient?.name, 'Aisha');
      expect(s?.sendAmount, isNull);
      expect(s?.quote, isNull);
      expect(s?.purpose, '');
      expect(s?.idempotencyKey, isNotNull);
    });

    test('below-minimum amount produces an inline error, no quote', () async {
      await controller.setAmount(const Money(1, 'GBP'), corridor);
      final s = container.read(sendFlowControllerProvider);
      expect(s?.amountError, contains('Minimum'));
      expect(s?.quote, isNull);
    });
  });

  group('Send-flow route guards', () {
    final approved = AuthState(
      isAuthenticated: true,
      isOtpVerified: true,
      pinConfigured: true,
      biometricCompleted: true,
      detailsCompleted: true,
      kycStatus: KycStatus.approved,
    );

    final quote = Quote(
      id: 'q',
      sendAmount: const Money(10000, 'GBP'),
      fee: const Money(249, 'GBP'),
      totalToPay: const Money(10249, 'GBP'),
      receiveAmount: const Money(15000000, 'NGN'),
      rateNum: 150000,
      rateDen: 100,
      rateLabel: '1 GBP = 1,500.00 NGN',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );
    final recipient = Recipient(
      id: 'r',
      name: 'Aisha',
      bankName: 'GTBank',
      accountNumber: '0123456781',
      receiveCountry: 'NG',
    );
    const method = PaymentMethodRef(
      kind: PaymentMethodKind.card,
      id: 'c',
      displayName: 'Visa',
    );

    SendFlowState flowWith({
      bool recipientSet = false,
      bool paymentSet = false,
    }) => SendFlowState(
      sendAmount: const Money(10000, 'GBP'),
      quote: quote,
      recipient: recipientSet ? recipient : null,
      paymentMethod: paymentSet ? method : null,
    );

    test('missing amount data redirects to /send', () {
      expect(
        redirectForAuthState(approved, '/send/recipient', flow: null),
        '/send',
      );
      expect(
        redirectForAuthState(approved, '/send/review', flow: null),
        '/send',
      );
    });

    test('missing recipient redirects to /send/recipient', () {
      final flow = flowWith();
      expect(
        redirectForAuthState(approved, '/send/payment', flow: flow),
        '/send/recipient',
      );
      expect(
        redirectForAuthState(approved, '/send/confirm', flow: flow),
        '/send/recipient',
      );
    });

    test('missing payment method redirects to /send/payment', () {
      final flow = flowWith(recipientSet: true);
      expect(
        redirectForAuthState(approved, '/send/review', flow: flow),
        '/send/payment',
      );
    });

    test('complete flow passes; processing/result unguarded', () {
      final flow = flowWith(recipientSet: true, paymentSet: true);
      expect(
        redirectForAuthState(approved, '/send/review', flow: flow),
        isNull,
      );
      expect(
        redirectForAuthState(approved, '/send/confirm', flow: flow),
        isNull,
      );
      // After an app restart the flow state is empty — processing must
      // still be reachable so the transfer's real status is shown.
      expect(
        redirectForAuthState(approved, '/send/processing/abc', flow: null),
        isNull,
      );
      expect(
        redirectForAuthState(approved, '/send/result/abc', flow: null),
        isNull,
      );
    });
  });
}
