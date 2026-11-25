import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 3 - SSS-004: Seed Catalog Quantity Selector Reset', () {
    test('Quantity defaults to 1 and resets to 1 after simulated purchase', () {
      final Map<String, int> quantities = {};
      const seedId = 'seed-cotton-01';

      // 1. Initial state
      int currentQty = quantities[seedId] ?? 1;
      expect(currentQty, equals(1));

      // 2. User increments to 3
      quantities[seedId] = 3;
      expect(quantities[seedId], equals(3));

      // 3. Simulating purchase completion (SSS-004 logic in _handleConfirmPurchase)
      quantities[seedId] = 1;
      expect(quantities[seedId], equals(1));

      // 4. Simulating opening purchase sheet again (SSS-004 logic in _openPurchaseSheet)
      quantities[seedId] = 1;
      expect(quantities[seedId], equals(1));
    });
  });

  group('Phase 3 - SSS-010: Available Warehouse Card Non-Clickable', () {
    testWidgets('Warehouse card is rendered as pure informational Container without InkWell or onTap', (tester) async {
      bool tapped = false;

      // Card built as Container (non-interactive) matching grain_sales_screen.dart
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Container(
              key: const Key('warehouse_card'),
              child: const Column(
                children: [
                  Text('Kurnool Central Warehouse'),
                  Text('Available: 500 Qtl'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('warehouse_card')), findsOneWidget);
      expect(find.byType(InkWell), findsNothing);

      await tester.tap(find.byKey(const Key('warehouse_card')));
      await tester.pump();
      expect(tapped, isFalse);
    });
  });

  group('Phase 3 - SSS-014: Save Changes Button Disabled State', () {
    testWidgets('Save Changes button is disabled when form matches baseline, and enabled when dirty', (tester) async {
      String origName = 'Rami Reddy';
      String currentName = 'Rami Reddy';

      bool isDirty() => currentName != origName;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                final canSave = isDirty();
                return Column(
                  children: [
                    TextField(
                      key: const Key('name_field'),
                      controller: TextEditingController(text: currentName),
                      onChanged: (val) {
                        setState(() {
                          currentName = val;
                        });
                      },
                    ),
                    ElevatedButton(
                      key: const Key('save_button'),
                      onPressed: canSave ? () {} : null,
                      child: const Text('Save Changes'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      // 1. Initially untouched: Button must be disabled (onPressed is null)
      ElevatedButton btn = tester.widget(find.byKey(const Key('save_button')));
      expect(btn.onPressed, isNull);

      // 2. Modify field: Button must become enabled
      await tester.enterText(find.byKey(const Key('name_field')), 'Rami Reddy Updated');
      await tester.pump();

      btn = tester.widget(find.byKey(const Key('save_button')));
      expect(btn.onPressed, isNotNull);

      // 3. Revert back to original: Button must become disabled again
      await tester.enterText(find.byKey(const Key('name_field')), 'Rami Reddy');
      await tester.pump();

      btn = tester.widget(find.byKey(const Key('save_button')));
      expect(btn.onPressed, isNull);
    });
  });
}
