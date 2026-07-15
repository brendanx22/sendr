import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/main.dart';
import 'package:sendr/src/shared/splash/sendr_splash_screen.dart';

void main() {
  testWidgets('shows the Sendr splash screen on launch', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SendRApp()));

    expect(find.byType(SendrSplashScreen), findsOneWidget);
  });
}
