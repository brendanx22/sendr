import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/features/auth/auth_service.dart';
import 'package:sendr/src/features/transfer/amount_entry_screen.dart';
import 'package:sendr/src/features/transfer/fx_service.dart';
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
    fullName: 'Jane Cooper',
  );
}

class _FixedFxService extends FxService {
  @override
  Stream<FxRate> build() =>
      Stream.value(FxRate(rate: 1500.0, timestamp: DateTime(2026, 12, 18)));
}

Widget _buildTestApp({bool approved = true}) {
  return ProviderScope(
    overrides: [
      fxServiceProvider.overrideWith(_FixedFxService.new),
      if (approved) authServiceProvider.overrideWith(_ApprovedAuthService.new),
    ],
    child: MaterialApp(
      // InkSparkle's fragment shader can't be decoded by the test VM.
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const AmountEntryScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'renders warm hero transfer screen, quick amounts, and live quote breakdown',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Send money'), findsOneWidget);
      expect(find.text('You send'), findsOneWidget);
      expect(find.text('They receive'), findsOneWidget);
      expect(find.text('Balance: £12,505.58'), findsOneWidget);
      expect(find.text('GBP'), findsOneWidget);
      expect(find.text('NGN'), findsOneWidget);
      expect(find.text('Quick amounts'), findsOneWidget);
      expect(find.text('£10.00'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tap quick amount chip -> triggers debounced quote calculation
      await tester.tap(find.text('£25.00'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.text('Fee'), findsOneWidget);
      expect(find.text('Total to pay'), findsOneWidget);
      expect(find.text('Estimated arrival'), findsOneWidget);
      expect(find.textContaining('Rate locked for'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'renders compact viewport cleanly and shows KYC gate when unverified',
    (tester) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(approved: false));
      await tester.pumpAndSettle();

      expect(find.text('Verify your identity to send money'), findsOneWidget);
      expect(find.text('Choose a document to verify'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
