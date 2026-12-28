import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/config/countries.dart';
import 'package:sendr/src/core/config/country_config.dart';
import 'package:sendr/src/core/theme/tokens.dart';
import 'package:sendr/src/features/home/home_dashboard_screen.dart';
import 'package:sendr/src/features/transfer/fx_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedFxService extends FxService {
  @override
  Stream<FxRate> build() =>
      Stream.value(FxRate(rate: 1500.0, timestamp: DateTime(2026, 12, 18)));
}

class _FixedCountrySelection extends CountrySelection {
  final CountryConfig _country;

  _FixedCountrySelection(this._country);

  @override
  CountryConfig build() => _country;
}

Widget _buildTestApp({CountryConfig? country}) {
  return ProviderScope(
    overrides: [
      fxServiceProvider.overrideWith(_FixedFxService.new),
      if (country != null)
        countryConfigProvider.overrideWith(
          () => _FixedCountrySelection(country),
        ),
    ],
    child: MaterialApp(
      // InkSparkle's fragment shader can't be decoded by the test VM.
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const HomeDashboardScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'locks homepage currency to UK location (GBP), keeps hero fixed, and uses compact amount font',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('🇬🇧 United Kingdom • GBP'), findsOneWidget);
      expect(find.text('£12,505.58'), findsOneWidget);
      expect(find.text('1 GBP = ₦1,905.00'), findsOneWidget);
      expect(find.text('GBP → NGN'), findsOneWidget);
      expect(find.text('Usually arrives within minutes'), findsNothing);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
      expect(find.byIcon(Icons.sync_rounded), findsNothing);
      expect(find.text('Live FX Synced'), findsNothing);

      final balanceText = tester.widget<Text>(find.text('£12,505.58').first);
      expect(balanceText.style?.fontSize, equals(AppFontSize.f38));

      // Tapping the location pill must not open any currency switcher
      await tester.tap(
        find.text('🇬🇧 United Kingdom • GBP'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Display Currency'), findsNothing);

      // Taller brown hero shrinks when scrolling (scroll collapses hero)
      final heroRectBefore = tester.getRect(
        find.text('🇬🇧 United Kingdom • GBP'),
      );
      final lowerHeaderBefore = tester.getTopLeft(
        find.text('Corridor & Rates'),
      );

      await tester.drag(find.text('Recent Activity'), const Offset(0, -200));
      await tester.pumpAndSettle();

      final heroRectAfter = tester.getRect(
        find.text('🇬🇧 United Kingdom • GBP'),
      );
      final lowerHeaderAfter = tester.getTopLeft(find.text('Corridor & Rates'));
      // Hero should shrink (height decrease) or location text may fade
      expect(
        heroRectAfter.height,
        lessThanOrEqualTo(heroRectBefore.height + 1),
      );
      // Collapsed hero lets the content below slide up
      expect(lowerHeaderAfter.dy, lessThan(lowerHeaderBefore.dy));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sets homepage currency to Naira when user location is Nigeria and opens sheets cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final nigeria = kCountries.firstWhere((c) => c.isoCode == 'NG');
      await tester.pumpWidget(_buildTestApp(country: nigeria));
      await tester.pumpAndSettle();

      expect(find.text('🇳🇬 Nigeria • NGN'), findsOneWidget);
      expect(find.textContaining('₦'), findsWidgets);
      expect(find.text('≈ £12,505.58 GBP'), findsOneWidget);

      // Open Receive bottom sheet (reflects Nigeria/NGN)
      // Note: Hero collapses on scroll, so we scroll to top first
      await tester.drag(find.text('Recent Activity'), const Offset(0, 500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Receive'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Receive NGN'), findsOneWidget);
      expect(find.text('Copy Payment Link'), findsOneWidget);

      // Dismiss Receive sheet
      await tester.tapAt(const Offset(180, 40));
      await tester.pumpAndSettle();

      // Open Quick Actions sheet via center + button
      await tester.tap(find.byIcon(Icons.add_rounded), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Add Funds'), findsOneWidget);
      expect(find.text('Schedule Recurring Send'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
