import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/config/corridor_config.dart';
import 'package:sendr/src/core/l10n/strings.dart';
import 'package:sendr/src/core/money/money.dart';
import 'package:sendr/src/core/routing.dart';
import 'package:sendr/src/core/theme/tokens.dart';
import 'package:sendr/src/features/auth/auth_service.dart';
import 'package:sendr/src/features/funding/funding_screen.dart';
import 'package:sendr/src/features/home/home_dashboard_screen.dart';
import 'package:sendr/src/features/history/history_screen.dart';
import 'package:sendr/src/features/history/transfer_detail_screen.dart';
import 'package:sendr/src/features/profile/limits_screen.dart';
import 'package:sendr/src/features/profile/notifications_screen.dart';
import 'package:sendr/src/features/profile/profile_screen.dart';
import 'package:sendr/src/features/recipients/recipient.dart';
import 'package:sendr/src/features/recipients/recipient_select_screen.dart';
import 'package:sendr/src/features/recipients/recipient_service.dart';
import 'package:sendr/src/features/transfer/amount_entry_screen.dart';
import 'package:sendr/src/features/transfer/data/transfer_models.dart';
import 'package:sendr/src/features/transfer/data/transfer_service.dart';
import 'package:sendr/src/features/transfer/fx_service.dart';
import 'package:sendr/src/features/transfer/send_flow_controller.dart';
import 'package:sendr/src/features/transfer/send_result_screen.dart';
import 'package:sendr/src/features/transfer/send_review_screen.dart';
import 'package:sendr/src/shared/theme/app_theme.dart';
import 'package:sendr/src/shared/ui/sendr_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ApprovedAuthService extends AuthService {
  @override
  AuthState build() => AuthState(
    isAuthenticated: true,
    isOtpVerified: true,
    pinConfigured: true,
    biometricCompleted: true,
    detailsCompleted: true,
    kycStatus: KycStatus.approved,
    fullName: 'Ada Lovelace',
    email: 'ada@sendr.app',
    phone: '+44 7700 900077',
  );
}

class _FakeTransferService implements TransferService {
  final Transfer _transfer;

  _FakeTransferService(this._transfer);

  @override
  Future<Transfer> create({
    required Quote quote,
    required Recipient recipient,
    required PaymentMethodRef method,
    required String purpose,
    required String? sourceOfFunds,
    required String idempotencyKey,
  }) async => _transfer;

  @override
  Future<Transfer?> get(String transferId) async => _transfer;

  @override
  Future<List<Transfer>> list() async => [_transfer];

  @override
  Stream<TransferStatus> watch(String transferId) =>
      Stream.value(_transfer.status);
}

class _FakeRecipientService implements RecipientService {
  final List<Recipient> _items;

  _FakeRecipientService(this._items);

  @override
  Future<Recipient> add(NewRecipient recipient) async => _items.first;

  @override
  Future<List<Bank>> banksFor(String countryIso) async => const [];

  @override
  Future<List<Recipient>> list() async => _items;

  @override
  Future<void> remove(String id) async {}

  @override
  Future<AccountNameResult> resolveAccountName({
    required String bankId,
    required String accountNumber,
  }) async => const AccountNameResult(accountName: 'Aisha Bello');

  @override
  Future<void> toggleFavourite(String id) async {}
}

class _FixedFxService extends FxService {
  @override
  Stream<FxRate> build() =>
      Stream.value(FxRate(rate: 1500.0, timestamp: DateTime(2026, 12, 18)));
}

class _SeededSendFlowController extends SendFlowController {
  final SendFlowState _seed;

  _SeededSendFlowController(this._seed);

  @override
  SendFlowState? build() => _seed;
}

void main() {
  final now = DateTime(2026, 12, 18, 12, 0);
  final sampleTransfer = Transfer(
    id: 'tr-1',
    reference: 'SND-2026-0001',
    idempotencyKey: 'idem-1',
    sendAmount: const Money(10000, 'GBP'),
    fee: const Money(248, 'GBP'),
    totalToPay: const Money(10248, 'GBP'),
    receiveAmount: const Money(15000000, 'NGN'),
    sendCurrency: 'GBP',
    receiveCurrency: 'NGN',
    rateNum: 150000,
    rateDen: 100,
    rateLabel: '1 GBP = 1,500.00 NGN',
    recipientName: 'Aisha Bello',
    recipientBankName: 'GTBank',
    recipientMaskedAccount: '••••6781',
    payoutMethodLabel: 'Bank Transfer',
    paymentMethodLabel: 'SendR GBP Balance',
    purpose: 'Family support',
    sourceOfFunds: 'Salary',
    status: TransferStatus.paidOut,
    history: [
      TransferEvent(status: TransferStatus.created, at: now),
      TransferEvent(
        status: TransferStatus.paidOut,
        at: now.add(const Duration(minutes: 2)),
      ),
    ],
    createdAt: now,
    completedAt: now.add(const Duration(minutes: 2)),
  );

  final sampleQuote = Quote(
    id: 'q-1',
    sendAmount: const Money(10000, 'GBP'),
    fee: const Money(248, 'GBP'),
    totalToPay: const Money(10248, 'GBP'),
    receiveAmount: const Money(15000000, 'NGN'),
    rateNum: 150000,
    rateDen: 100,
    rateLabel: '1 GBP = 1,500.00 NGN',
    createdAt: now,
    expiresAt: DateTime.now().add(const Duration(minutes: 10)),
  );

  final sampleRecipient = Recipient(
    id: 'r-1',
    name: 'Aisha Bello',
    bankName: 'GTBank',
    accountNumber: '0123456781',
    receiveCountry: 'NG',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpWithViewport(
    WidgetTester tester, {
    required Size size,
    required Widget child,
    List overrides = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [...overrides],
        child: MaterialApp(
          // InkSparkle's fragment shader can't be decoded by the test VM.
          theme: AppTheme.lightTheme.copyWith(
            splashFactory: InkRipple.splashFactory,
          ),
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  for (final size in const [Size(390, 844), Size(360, 690)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('HistoryScreen uses warm hero and soft cards at $label', (
      tester,
    ) async {
      final service = _FakeTransferService(sampleTransfer);
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [transferServiceProvider.overrideWithValue(service)],
        child: const HistoryScreen(),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Aisha Bello'), findsOneWidget);
    });

    testWidgets('TransferDetailScreen uses warm hero at $label', (
      tester,
    ) async {
      final service = _FakeTransferService(sampleTransfer);
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [transferServiceProvider.overrideWithValue(service)],
        child: const TransferDetailScreen(transferId: 'tr-1'),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text('Transfer details'), findsOneWidget);
      expect(find.text('SND-2026-0001'), findsOneWidget);
    });

    testWidgets('ProfileScreen uses warm hero avatar & soft cards at $label', (
      tester,
    ) async {
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [authServiceProvider.overrideWith(_ApprovedAuthService.new)],
        child: const ProfileScreen(),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.byType(SendrGeometricAvatar), findsOneWidget);
      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.text('ada@sendr.app'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Preview offline state'), findsNothing);
      expect(find.text('Preview empty history'), findsNothing);
    });

    testWidgets('SendReviewScreen renders warm hero at $label', (tester) async {
      final seeded = SendFlowState(
        quote: sampleQuote,
        recipient: sampleRecipient,
        payoutMethod: PayoutMethodType.bank,
        paymentMethod: const PaymentMethodRef(
          kind: PaymentMethodKind.wallet,
          id: 'wallet-gbp',
          displayName: 'SendR GBP Balance',
        ),
        idempotencyKey: 'idem-review',
      );
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [
          sendFlowControllerProvider.overrideWith(
            () => _SeededSendFlowController(seeded),
          ),
        ],
        child: const SendReviewScreen(),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text(AppStrings.sendReviewTitle), findsOneWidget);
      expect(find.text('SendR GBP Balance'), findsWidgets);
    });

    testWidgets('SendResultScreen renders warm hero at $label', (tester) async {
      final service = _FakeTransferService(sampleTransfer);
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [transferServiceProvider.overrideWithValue(service)],
        child: const SendResultScreen(transferId: 'tr-1'),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text('SND-2026-0001'), findsOneWidget);
    });

    testWidgets('RecipientSelectScreen renders warm hero at $label', (
      tester,
    ) async {
      final seeded = SendFlowState(quote: sampleQuote);
      await pumpWithViewport(
        tester,
        size: size,
        overrides: [
          recipientServiceProvider.overrideWithValue(
            _FakeRecipientService([sampleRecipient]),
          ),
          sendFlowControllerProvider.overrideWith(
            () => _SeededSendFlowController(seeded),
          ),
        ],
        child: const RecipientSelectScreen(),
      );
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text('Aisha Bello'), findsOneWidget);
    });

    testWidgets('FundingScreen renders warm hero at $label', (tester) async {
      await pumpWithViewport(tester, size: size, child: const FundingScreen());
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
    });

    testWidgets('LimitsScreen renders warm hero without overflow at $label', (
      tester,
    ) async {
      await pumpWithViewport(tester, size: size, child: const LimitsScreen());
      expect(find.byType(SendrWarmHeroContainer), findsOneWidget);
      expect(find.text('Tier 1 - Basic'), findsWidgets);
    });

    testWidgets('SendrShellNav follows warm brown color theme at $label', (
      tester,
    ) async {
      await pumpWithViewport(
        tester,
        size: size,
        child: Scaffold(
          bottomNavigationBar: SendrShellNav(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      final pillContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(SendrShellNav),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = pillContainer.decoration! as BoxDecoration;
      expect(decoration.color, equals(AppColors.warmMid));
      final gradient = decoration.gradient! as LinearGradient;
      expect(
        gradient.colors,
        equals([
          AppColors.warmMid,
          AppColors.warmTransition,
          AppColors.warmDeep,
        ]),
      );
      final activeCircle = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(SendrShellNav),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final activeDecoration = activeCircle.decoration! as BoxDecoration;
      expect(activeDecoration.color, equals(AppColors.textOnDark));
    });

    testWidgets(
      'Popups, sheets, and theme tokens match unified Sendr scheme at $label',
      (tester) async {
        final theme = AppTheme.lightTheme;
        expect(theme.dialogTheme.backgroundColor, equals(AppColors.background));
        expect(theme.dialogTheme.surfaceTintColor, equals(Colors.transparent));
        expect(
          theme.bottomSheetTheme.backgroundColor,
          equals(AppColors.background),
        );
        expect(theme.snackBarTheme.backgroundColor, equals(AppColors.warmMid));
        expect(
          theme.datePickerTheme.headerBackgroundColor,
          equals(AppColors.warmMid),
        );

        await pumpWithViewport(
          tester,
          size: size,
          child: const FundingScreen(),
        );
        await tester.tap(find.text('Add Source').first);
        await tester.pumpAndSettle();

        expect(find.byType(SendrSheetHandle), findsOneWidget);
        expect(find.text('Add Funding Source'), findsOneWidget);
        expect(find.text('Bank Account'), findsOneWidget);
        expect(find.text('Debit Card'), findsOneWidget);

        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        await pumpWithViewport(tester, size: size, child: const LimitsScreen());
        await tester.ensureVisible(find.text('Tier 2 - Enhanced'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tier 2 - Enhanced'));
        await tester.pumpAndSettle();

        final dialog = tester.widget<Dialog>(find.byType(Dialog));
        expect(
          dialog.backgroundColor ?? theme.dialogTheme.backgroundColor,
          equals(AppColors.background),
        );
        expect(find.text('Upgrade Verification'), findsOneWidget);
        expect(find.text('Start Upgrade'), findsOneWidget);
      },
    );
  }

  testWidgets('All new pages and shell routes use edit-profile slideUp transition', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWith(_ApprovedAuthService.new),
        fxServiceProvider.overrideWith(_FixedFxService.new),
      ],
    );
    addTearDown(container.dispose);

    final appRouter = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          // InkSparkle's fragment shader can't be decoded by the test VM.
          theme: AppTheme.lightTheme.copyWith(
            splashFactory: InkRipple.splashFactory,
          ),
          routerConfig: appRouter,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify navigating to a pushed route (/notifications) slides vertically from bottom.
    appRouter.push('/notifications');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final pushedOffset = tester.getTopLeft(find.byType(MaterialApp).first);
    expect(pushedOffset, equals(Offset.zero));
    final notifTop = tester.getTopLeft(find.byType(NotificationsScreen));
    expect(notifTop.dx, equals(0.0));
    expect(notifTop.dy, greaterThan(40));
    await tester.pumpAndSettle();

    // Going deeper to another pushed route still opens from the bottom.
    appRouter.push('/limits');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final limitsTop = tester.getTopLeft(find.byType(LimitsScreen));
    expect(limitsTop.dx, equals(0.0));
    expect(limitsTop.dy, greaterThan(40));
    await tester.pumpAndSettle();

    // Going back should dismiss the current page downward with the same vertical motion.
    appRouter.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final limitsDismiss = tester.getTopLeft(find.byType(LimitsScreen));
    expect(limitsDismiss.dx, equals(0.0));
    expect(limitsDismiss.dy, greaterThan(40));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(NotificationsScreen)),
      equals(Offset.zero),
    );

    // Return to the shell before verifying shell-route motion.
    appRouter.pop();
    await tester.pumpAndSettle();

    // Verify switching to another shell page (/send) also uses the slideUp transition.
    appRouter.go('/send');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final sendMidOffset = tester.getTopLeft(find.byType(AmountEntryScreen));
    expect(sendMidOffset.dx, equals(0.0));
    expect(sendMidOffset.dy, greaterThan(40));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(AmountEntryScreen)),
      equals(Offset.zero),
    );

    // Returning to the page we just left (/) swipes down from the top.
    appRouter.go('/');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final homeMidOffset = tester.getTopLeft(find.byType(HomeDashboardScreen));
    expect(homeMidOffset.dx, equals(0.0));
    expect(homeMidOffset.dy, lessThan(0));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(HomeDashboardScreen)),
      equals(Offset.zero),
    );
  });
}
