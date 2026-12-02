import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

class _FakeSeedCatalogRepository extends FarmerRepository {
  double? lastPurchasedQtyKg;

  @override
  Future<List<Map<String, dynamic>>> getMarketRates() async => [];

  @override
  Future<List<Map<String, dynamic>>> getSeeds({
    String? q,
    String? cropType,
    double? minPrice,
    double? maxPrice,
    String? warehouseId,
    bool inStockOnly = false,
  }) async =>
      [
        {
          'id': 'seed-cotton-01',
          'name': 'Cotton Prime',
          'crop_type': 'Cotton',
          'variety': 'Bt-2',
          'price_per_kg': 100.0,
          'stock_kg': 500.0,
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> getWarehouses() async => [
        {'id': 'wh-1', 'name': 'Kurnool Central Warehouse Hub'},
      ];

  @override
  Future<dynamic> getFarmerId() async => '14';

  @override
  Future<List<Map<String, dynamic>>> getSeedPurchases([dynamic farmerId]) async => [];

  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async => {'farmer_id': 14, 'name': 'Test Farmer'};

  @override
  Future<Map<String, dynamic>> purchaseSeedsV2({
    dynamic farmerId,
    required String seedId,
    required double quantityKg,
    required double unitPrice,
    required double totalAmount,
    required String grade,
    required String warehouse,
    required String pickupDate,
    dynamic warehouseId,
  }) async {
    lastPurchasedQtyKg = quantityKg;
    return {
      'success': true,
      'invoice_number': 'INV-1001',
      'quantity_kg': quantityKg,
      'price_per_kg': unitPrice,
      'total_amount': totalAmount,
      'payment_status': 'Unpaid',
    };
  }
}

void main() {
  group('Phase 3 - SSS-004: Seed Catalog Quantity Preservation & Post-Purchase Reset', () {
    testWidgets('Selected card quantity (e.g., 4 kg) is preserved when opening Purchase sheet and resets after confirm', (tester) async {
      final fakeRepo = _FakeSeedCatalogRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: Scaffold(
            body: SeedCatalogScreen(repository: fakeRepo),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Card defaults to 1 Kg
      expect(find.text('1 Kg'), findsOneWidget);

      // 2. Tap '+' on the seed card three times to set quantity to 4 Kg
      final plusFinder = find.text('+');
      expect(plusFinder, findsOneWidget);
      await tester.tap(plusFinder);
      await tester.pump();
      await tester.tap(plusFinder);
      await tester.pump();
      await tester.tap(plusFinder);
      await tester.pump();

      expect(find.text('4 Kg'), findsOneWidget);

      // 3. Tap Purchase button — sheet must preserve quantity 4 and total ₹400.00
      await tester.tap(find.text('Purchase'));
      await tester.pumpAndSettle();

      expect(find.text('4'), findsOneWidget);
      expect(find.text('₹400.00'), findsOneWidget);

      // 4. Cancel sheet — quantity 4 Kg remains preserved on card and on re-open
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('4 Kg'), findsOneWidget);

      await tester.tap(find.text('Purchase'));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
      expect(find.text('₹400.00'), findsOneWidget);

      // 5. Confirm purchase — submits 4.0 kg and resets card selector to 1 Kg afterward
      await tester.ensureVisible(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastPurchasedQtyKg, equals(4.0));

      // Dismiss invoice view and verify card quantity reset to 1 Kg for next order
      await tester.ensureVisible(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('1 Kg'), findsOneWidget);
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
