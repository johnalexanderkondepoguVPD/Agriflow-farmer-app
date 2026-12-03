import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/grain_sales/presentation/grain_sales_screen.dart';

class _FakeGrainSalesRepository extends FarmerRepository {
  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async => {
        'farmer_id': 14,
        'name': 'Test Farmer',
        'village': 'Kalluru',
      };

  @override
  Future<List<Map<String, dynamic>>> getWarehouses() async => [
        {
          'id': 1,
          'name': 'Kurnool Central Warehouse Hub Extended',
          'address': 'Industrial Area, Kurnool, AP',
          'total_capacity_kg': 100000.0,
          'current_load_kg': 20000.0,
          'available_capacity': 80000.0,
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> getBookingSlots([dynamic farmerId]) async => [
        {
          'id': 801,
          'warehouse_id': 1,
          'grain_type': 'Cotton',
          'quantity_kg': 2500.0,
          'booking_date': '2026-01-15',
          'status': 'confirmed',
          'delivery_address': 'Kalluru Farm Plot 14 Extended Address',
          'warehouses': {'id': 1, 'name': 'Kurnool Central Warehouse Hub Extended'},
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> getMarketRates() async => [];

  @override
  Future<List<Map<String, dynamic>>> getGrainSales([dynamic farmerId]) async => [];

  @override
  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async => [];

  @override
  Future<List<Map<String, dynamic>>> getSeeds({
    String? q,
    String? cropType,
    double? minPrice,
    double? maxPrice,
    String? warehouseId,
    bool inStockOnly = false,
  }) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getWarehouseSlots(
    dynamic warehouseId, {
    String? date,
  }) async =>
      [];

  @override
  Future<Map<String, dynamic>> bookDeliverySlot({
    dynamic farmerId,
    required dynamic warehouseId,
    required String grainType,
    required double quantityKg,
    required String bookingDate,
    String? deliveryAddress,
    String? warehouseSlotId,
    String? cropId,
    String? grainSaleId,
    String? vehicleNumber,
    String? notes,
  }) async {
    return {
      'success': true,
      'booking': {
        'id': 802,
        'status': 'confirmed',
        'grain_type': grainType,
        'quantity_kg': quantityKg,
        'booking_date': bookingDate,
      },
    };
  }
}

void main() {
  testWidgets('GrainSalesScreen booking invoice and details dialogs render without RenderFlex overflow on 384dp width', (tester) async {
    tester.view.physicalSize = const Size(384, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = _FakeGrainSalesRepository();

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
          body: GrainSalesScreen(repository: fakeRepo),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Open booking sheet and submit a new slot -> triggers _showInvoiceModal
    await tester.tap(find.text('Book Slot'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Enter quantity in kg'), '1500');
    await tester.enterText(find.widgetWithText(TextField, 'e.g. Kalluru Farm, Plot #14'), 'Kalluru Farm Plot 14');

    await tester.ensureVisible(find.text('Confirm Delivery Slot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Delivery Slot'));
    await tester.pumpAndSettle();

    // Verify _showInvoiceModal rendered cleanly with Total Amount & Delivery Pass Active
    expect(find.text('Total Amount:'), findsOneWidget);
    expect(find.text('Delivery Pass Active'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // 2. Tap an existing booking card -> triggers _showBookingDetailsModal
    final bookingCard = find.text('15 Jan, 2026');
    await tester.ensureVisible(bookingCard);
    await tester.pumpAndSettle();
    await tester.tap(bookingCard);
    await tester.pumpAndSettle();

    expect(find.text('Warehouse:'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Kurnool Central Warehouse Hub Extended'),
      ),
      findsOneWidget,
    );
  });
}
