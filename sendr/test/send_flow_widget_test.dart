import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sendr/src/features/transfer/amount_entry_screen.dart';

void main() {
  group('Send Flow Widget Tests', () {
    testWidgets('AmountEntryScreen renders without errors', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: const AmountEntryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Screen should render
      expect(find.byType(MaterialApp), findsOneWidget);
    });
  });
}
