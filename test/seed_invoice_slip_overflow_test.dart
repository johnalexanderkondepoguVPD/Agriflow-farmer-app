import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

class _FakeInvoiceSeedRepository extends FarmerRepository {
  _FakeInvoiceSeedRepository({
    required this.invoiceNumber,
    required this.paymentStatus,
  });

  final String invoiceNumber;
  final String paymentStatus;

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
          'id': 'seed-wheat-01',
          'name': 'HD-2967 Wheat',
          'crop_type': 'Wheat',
          'variety': 'Rust Resistant',
          'price_per_kg': 38.0,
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
  Future<Map<String, dynamic>?> getFarmerProfile() async => {
        'farmer_id': 14,
        'name': 'Asha',
      };

  @override
  Future<List<Map<String, dynamic>>> getSeedPurchases([dynamic farmerId]) async => [
        {
          'id': 901,
          'invoice_number': invoiceNumber,
          'seed_name': 'HD-2967 Wheat',
          'seed_variety': 'Rust Resistant',
          'quantity_kg': 9.0,
          'price_per_kg': 38.0,
          'total_amount': 342.0,
          'grade': 'A',
          'payment_status': paymentStatus,
          'payment_status_label': paymentStatus,
          'created_at': '2026-12-02T05:21:21Z',
        },
      ];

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
    return {
      'success': true,
      'invoice_number': invoiceNumber,
      'seed_name': 'HD-2967 Wheat',
      'variety': 'Rust Resistant',
      'quantity_kg': quantityKg,
      'price_per_kg': unitPrice,
      'total_amount': totalAmount,
      'payment_status': paymentStatus,
      'payment_status_label': paymentStatus,
      'created_at': '2026-12-02T05:21:21Z',
    };
  }
}

void main() {
  Future<void> pumpAndPurchase(
    WidgetTester tester, {
    required String invoiceNumber,
    required String paymentStatus,
    Size viewport = const Size(384, 800),
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeInvoiceSeedRepository(
      invoiceNumber: invoiceNumber,
      paymentStatus: paymentStatus,
    );

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: viewport,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'),
            Locale('te'),
            Locale('hi'),
          ],
          home: SeedCatalogScreen(repository: repo),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final purchaseLabel = AppLocalizations.get(locale.languageCode, 'purchase');
    await tester.tap(find.text(purchaseLabel));
    await tester.pumpAndSettle();

    final confirmLabel = AppLocalizations.get(locale.languageCode, 'confirm');
    await tester.ensureVisible(find.text(confirmLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(confirmLabel));
    await tester.pumpAndSettle();
  }

  testWidgets('Seed invoice slip renders long invoice number and Paid at Warehouse status without overflow on 384dp width', (tester) async {
    await pumpAndPurchase(
      tester,
      invoiceNumber: 'SP-20261202-FD564D23',
      paymentStatus: 'Paid at Warehouse',
    );

    expect(find.text('SP-20261202-FD564D23'), findsOneWidget);
    expect(find.text('PAID AT WAREHOUSE'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Seed invoice slip renders long invoice number and Payment Pending status without overflow on narrow 340dp width', (tester) async {
    await pumpAndPurchase(
      tester,
      invoiceNumber: 'SP-20261202-FD564D23',
      paymentStatus: 'Payment Pending',
      viewport: const Size(340, 800),
      textScale: 1.15,
    );

    expect(find.text('SP-20261202-FD564D23'), findsOneWidget);
    expect(find.text('PAYMENT PENDING'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Seed invoice slip renders Telugu localization without overflow', (tester) async {
    await pumpAndPurchase(
      tester,
      invoiceNumber: 'SP-20261202-FD564D23',
      paymentStatus: 'చెల్లించబడింది (గిడ్డంగి)',
      viewport: const Size(384, 800),
      locale: const Locale('te'),
    );

    expect(find.text('SP-20261202-FD564D23'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Opening purchase history order opens invoice slip without overflow on 384dp width', (tester) async {
    tester.view.physicalSize = const Size(384, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeInvoiceSeedRepository(
      invoiceNumber: 'SP-20261202-FD564D23',
      paymentStatus: 'Paid at Warehouse',
    );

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
        home: SeedCatalogScreen(repository: repo),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.textContaining(AppLocalizations.get('en', 'purchaseHistory')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('HD-2967 Wheat'));
    await tester.pumpAndSettle();

    expect(find.text('SP-20261202-FD564D23'), findsOneWidget);
    expect(find.text('PAID AT WAREHOUSE'), findsOneWidget);
  });
}
