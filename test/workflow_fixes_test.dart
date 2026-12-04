import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/account/presentation/account_screen.dart';
import 'package:farmer_flutter/features/crops/presentation/crops_screen.dart';
import 'package:farmer_flutter/features/grain_sales/presentation/grain_sales_screen.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

class _FakeWorkflowRepository extends FarmerRepository {
  int purchaseCalls = 0;
  String? lastPurchasedWarehouse;
  dynamic lastPurchasedWarehouseId;
  Completer<Map<String, dynamic>>? purchaseCompleter;
  String? purchaseErrorToThrow;
  int getFarmerProfileCalls = 0;

  int addCropCalls = 0;
  String? lastAddedCropType;
  double? lastAddedCropAcres;

  int cancelBookingCalls = 0;
  dynamic lastCancelledBookingId;

  int updateProfileCalls = 0;
  int requestPersonalChangeCalls = 0;
  String? lastRequestedName;
  String? lastRequestedDistrict;
  String? lastRequestedAddress;

  Map<String, dynamic> profileData = {
    'id': 14,
    'farmer_id': 14,
    'name': 'Asha Devi',
    'phone': '9502662924',
    'district': 'Kurnool',
    'village': 'Kalluru',
    'address': 'Plot 4, Kalluru, Kurnool',
    'acres_of_land': 100.0,
    'soil_type': 'Black Cotton Soil',
    'irrigation_type': 'Drip Irrigation',
    'primary_crop': 'Cotton',
    'secondary_crop': 'Chilli',
    'pending_personal_request': null,
    'pending_bank_request': null,
  };

  List<Map<String, dynamic>> warehousesData = [
    {
      'id': 'wh-adoni',
      'name': 'Adoni Central Warehouse',
      'address': 'Adoni, Kurnool',
      'total_capacity_kg': 8000.0,
      'current_load_kg': 2000.0,
      'contact_phone': '9988776655',
    },
    {
      'id': 'wh-nandyal',
      'name': 'Nandyal Hub Warehouse',
      'address': 'Nandyal Road, Kurnool',
      'total_capacity_kg': 10000.0,
      'current_load_kg': 2500.0,
      'contact_phone': '9876543210',
    },
  ];

  List<Map<String, dynamic>> seedsData = [
    {
      'id': 'seed-corn',
      'name': 'Pusa Hybrid Corn',
      'crop_type': 'Maize',
      'variety': 'NK-6240',
      'price_per_kg': 180.0,
      'stock_kg': 50.0,
      'warehouses': [
        {'id': 'wh-adoni', 'name': 'Adoni Central Warehouse'},
        {'id': 'wh-nandyal', 'name': 'Nandyal Hub Warehouse'},
      ],
    },
    {
      'id': 'seed-rice-only',
      'name': 'Adoni Exclusive Paddy',
      'crop_type': 'Rice',
      'variety': 'BPT-5204',
      'price_per_kg': 120.0,
      'stock_kg': 40.0,
      'warehouses': [
        {'id': 'wh-adoni', 'name': 'Adoni Central Warehouse'},
      ],
    },
  ];

  List<Map<String, dynamic>> cropsData = [
    {
      'id': 'crop-cotton-1',
      'crop_type': 'Cotton',
      'crop_name': 'North Plot',
      'acres': 14.3,
      'sowing_date': '2026-06-01',
      'status': 'Growing',
      'stage': 'Growing',
      'current_month': 2,
      'total_months': 5,
    },
    {
      'id': 'crop-rice-harvested',
      'crop_type': 'Rice',
      'crop_name': 'East Paddy Plot',
      'acres': 4.2,
      'sowing_date': '2025-11-01',
      'status': 'Harvested',
      'stage': 'Harvest',
      'current_month': 4,
      'total_months': 4,
    },
  ];

  List<Map<String, dynamic>> bookingsData = [
    {
      'id': 'booking-101',
      'warehouse_id': 'wh-nandyal',
      'warehouse': {'id': 'wh-nandyal', 'name': 'Nandyal Hub Warehouse'},
      'grain_type': 'Cotton',
      'quantity_kg': 500.0,
      'booking_date': '2026-12-20',
      'slot_time': '09:00 AM - 11:00 AM',
      'delivery_address': 'Asha Kalluru Farm',
      'status': 'confirmed',
    },
  ];

  List<Map<String, dynamic>> grainSalesData = [
    {
      'id': 'gs-1',
      'crop_type': 'Cotton',
      'grade': 'A',
      'quantity_kg': 500.0,
      'status': 'pending',
      'created_at': '2026-12-01T10:00:00Z',
    },
  ];

  List<Map<String, dynamic>> marketRatesData = [
    {'crop_type': 'Cotton', 'grade': 'A', 'price_per_kg': 72.0},
    {'crop_type': 'Maize', 'grade': 'A', 'price_per_kg': 24.0},
  ];

  @override
  Future<dynamic> getFarmerId() async => '14';

  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async {
    getFarmerProfileCalls++;
    return Map<String, dynamic>.from(profileData);
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    updateProfileCalls++;
    return Map<String, dynamic>.from(profileData)..addAll(body);
  }

  @override
  Future<Map<String, dynamic>> requestPersonalChange({
    required String name,
    String? district,
    String? village,
    String? address,
  }) async {
    requestPersonalChangeCalls++;
    lastRequestedName = name;
    lastRequestedDistrict = district;
    lastRequestedAddress = address;
    final req = {
      'request_id': 'req-personal-1',
      'name': name,
      'district': district,
      'village': village,
      'address': address,
      'status': 'pending',
      'requested_at': '2026-12-03T11:00:00Z',
    };
    profileData['pending_personal_request'] = req;
    return req;
  }

  @override
  Future<List<Map<String, dynamic>>> getWarehouses() async => warehousesData;

  @override
  Future<List<Map<String, dynamic>>> getWarehouseSlots(dynamic warehouseId, {String? date}) async {
    return [
      {
        'id': 'slot-1',
        'warehouse_id': warehouseId,
        'slot_date': '2026-12-20',
        'start_time': '09:00:00',
        'end_time': '11:00:00',
        'capacity_kg': 5000.0,
        'booked_kg': 1000.0,
        'status': 'open',
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getSeeds({
    String? q,
    String? cropType,
    double? minPrice,
    double? maxPrice,
    String? warehouseId,
    bool inStockOnly = false,
  }) async =>
      seedsData;

  @override
  Future<List<Map<String, dynamic>>> getSeedPurchases([dynamic farmerId]) async => [];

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
    purchaseCalls++;
    lastPurchasedWarehouse = warehouse;
    lastPurchasedWarehouseId = warehouseId;
    if (purchaseErrorToThrow != null) {
      throw Exception(purchaseErrorToThrow);
    }
    if (purchaseCompleter != null) {
      return purchaseCompleter!.future;
    }
    return {
      'success': true,
      'invoice_number': 'INV-7701',
      'quantity_kg': quantityKg,
      'price_per_kg': unitPrice,
      'total_amount': totalAmount,
      'payment_status': 'Unpaid',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async => cropsData;

  @override
  Future<List<Map<String, dynamic>>> getVisits([dynamic farmerId]) async => [];

  @override
  Future<Map<String, dynamic>> addCrop({
    dynamic farmerId,
    required String cropType,
    required double acres,
    required String sowingDate,
    String? harvestDate,
    String? location,
    String? status,
  }) async {
    addCropCalls++;
    lastAddedCropType = cropType;
    lastAddedCropAcres = acres;
    final created = {
      'id': 'crop-new-$addCropCalls',
      'crop_type': cropType,
      'crop_name': (location != null && location.isNotEmpty) ? location : cropType,
      'acres': acres,
      'sowing_date': sowingDate,
      'status': status ?? 'Growing',
      'stage': 'Sowing',
    };
    cropsData = [...cropsData, created];
    return created;
  }

  @override
  Future<List<Map<String, dynamic>>> getBookingSlots([dynamic farmerId]) async => bookingsData;

  @override
  Future<void> cancelBookingSlot(dynamic slotId) async {
    cancelBookingCalls++;
    lastCancelledBookingId = slotId;
    bookingsData = bookingsData
        .map((b) => b['id'].toString() == slotId.toString() ? {...b, 'status': 'cancelled'} : b)
        .toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getGrainSales([dynamic farmerId]) async => grainSalesData;

  @override
  Future<List<Map<String, dynamic>>> getMarketRates() async => marketRatesData;

  @override
  Future<Map<String, dynamic>> getDashboard([dynamic farmerId]) async => {};

  @override
  Future<List<Map<String, dynamic>>> getTransactions({
    dynamic farmerId,
    DateTime? fromDate,
    DateTime? toDate,
    int page = 1,
    int pageSize = 50,
  }) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getAllTransactions({
    DateTime? fromDate,
    DateTime? toDate,
  }) async =>
      [];
}

Widget _wrapScreen(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizationsDelegate(),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('End-to-end FarmerApp workflow fixes', () {
    testWidgets('1. Seed Advanced Filters warehouse persists into Purchase Sheet and purchase payload', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkflowRepository();
      await tester.pumpWidget(_wrapScreen(SeedCatalogScreen(repository: repo)));
      await tester.pumpAndSettle();

      // Open Advanced Filters sheet
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();

      // Pick 'Nandyal Hub Warehouse' in Warehouse dropdown
      await tester.tap(find.text('All warehouses'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nandyal Hub Warehouse').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Adoni-only seed should be filtered out; Pusa Hybrid Corn remains
      expect(find.text('Pusa Hybrid Corn'), findsOneWidget);
      expect(find.text('Adoni Exclusive Paddy'), findsNothing);

      // Open Purchase sheet -> warehouse MUST already match 'Nandyal Hub Warehouse'
      await tester.tap(find.text('Purchase').first);
      await tester.pumpAndSettle();

      final sheetDropdown = tester.widget<DropdownButton<String>>(
        find.byWidgetPredicate((w) => w is DropdownButton<String>),
      );
      expect(sheetDropdown.value, equals('Nandyal Hub Warehouse'));

      // Confirm purchase and verify payload uses Nandyal Hub Warehouse (wh-nandyal)
      await tester.ensureVisible(find.text('Confirm'));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(repo.purchaseCalls, equals(1));
      expect(repo.lastPurchasedWarehouse, equals('Nandyal Hub Warehouse'));
      expect(repo.lastPurchasedWarehouseId, equals('wh-nandyal'));
    });

    testWidgets('2. Crops filter pre-selects Add Crop type and reflects 85.7 free acres', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkflowRepository();
      await tester.pumpWidget(_wrapScreen(CropsScreen(repository: repo)));
      await tester.pumpAndSettle();

      // Available land excludes Harvested crop (100 - 14.3 = 85.7 free)
      expect(find.textContaining('85.7 ac free'), findsOneWidget);

      // Select 'Maize' filter chip
      final maizeChip = find.widgetWithText(FilterChip, 'Maize');
      await tester.ensureVisible(maizeChip);
      await tester.tap(maizeChip);
      await tester.pumpAndSettle();

      expect(find.text('No Maize crops yet'), findsOneWidget);

      // Open Add Crop from empty state CTA -> Crop Type dropdown should default to 'Maize'
      final addCropBtn = find.text('Add Crop').last;
      await tester.ensureVisible(addCropBtn);
      await tester.tap(addCropBtn);
      await tester.pumpAndSettle();

      final dropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>),
      );
      expect(dropdown.initialValue, equals('Maize'));

      // Enter 5 acres and submit -> verifies addCrop receives cropType: 'Maize'
      await tester.enterText(
        find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == 'Number of acres (e.g. 4.5)'),
        '5',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('✓ Add Crop'));
      await tester.tap(find.text('✓ Add Crop'));
      await tester.pumpAndSettle();

      expect(repo.addCropCalls, equals(1));
      expect(repo.lastAddedCropType, equals('Maize'));
      expect(repo.lastAddedCropAcres, equals(5.0));
    });

    testWidgets('3. Grain Sales shows warehouse details/accepted crops, booking details, offers, and cancel button', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkflowRepository();
      await tester.pumpWidget(_wrapScreen(GrainSalesScreen(repository: repo)));
      await tester.pumpAndSettle();

      // Tap warehouse card -> opens Warehouse Details modal with capacity, accepted crops & slots
      await tester.ensureVisible(find.text('Nandyal Hub Warehouse').first);
      await tester.tap(find.text('Nandyal Hub Warehouse').first);
      await tester.pumpAndSettle();

      expect(find.text('Crops & Grains Accepted'), findsOneWidget);
      expect(find.text('Upcoming Drop-Off Slots'), findsOneWidget);
      expect(find.textContaining('Total Capacity:'), findsOneWidget);
      expect(find.text('Book Warehouse Drop-off Slot'), findsWidgets);

      // Close Warehouse Details sheet
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();

      // Booking card shows warehouse name from singular `warehouse` object and opens full details modal
      await tester.ensureVisible(find.textContaining('Asha Kalluru Farm'));
      await tester.tap(find.textContaining('Asha Kalluru Farm'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel Slot'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Recent Grain Sale Offers section is rendered
      await tester.ensureVisible(find.text('Recent Grain Sale Offers'));
      expect(find.text('Recent Grain Sale Offers'), findsOneWidget);

      // Direct Cancel Booking button cancels confirmed booking after confirmation
      await tester.ensureVisible(find.text('Cancel Booking'));
      await tester.tap(find.text('Cancel Booking'));
      await tester.pumpAndSettle();

      expect(find.text('Yes, Cancel'), findsOneWidget);
      await tester.tap(find.text('Yes, Cancel'));
      await tester.pumpAndSettle();

      expect(repo.cancelBookingCalls, equals(1));
      expect(repo.lastCancelledBookingId, equals('booking-101'));
    });

    testWidgets('4. Account Personal Info submits admin approval request, shows pending banner, and displays rejection reason', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkflowRepository();
      await tester.pumpWidget(_wrapScreen(AccountScreen(key: const ValueKey('pending'), initialSubView: 'personal', repository: repo)));
      await tester.pumpAndSettle();

      // Toggle edit mode and modify name
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('personal_name_field')), 'Asha Devi Approved');
      await tester.pumpAndSettle();

      // Button label reflects admin approval workflow
      expect(find.text('Request Personal Info Change'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('personal_save_changes_button')));
      await tester.tap(find.byKey(const Key('personal_save_changes_button')));
      await tester.pumpAndSettle();

      // Submitted via approval endpoint, not direct profile mutation
      expect(repo.requestPersonalChangeCalls, equals(1));
      expect(repo.updateProfileCalls, equals(0));
      expect(repo.lastRequestedName, equals('Asha Devi Approved'));

      // Verified profile remains unchanged while pending banner is displayed & edit icon locked
      expect(find.text('Personal Info Change Under Admin Review'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);

      // Simulate admin rejection with admin_notes
      repo.profileData['pending_personal_request'] = {
        'request_id': 'req-personal-1',
        'name': 'Asha Devi Approved',
        'status': 'rejected',
        'admin_notes': 'Aadhaar name mismatch',
      };
      await tester.pumpWidget(_wrapScreen(AccountScreen(key: const ValueKey('rejected'), initialSubView: 'personal', repository: repo)));
      await tester.pumpAndSettle();

      expect(find.text('Personal Info Change Rejected'), findsOneWidget);
      expect(find.textContaining('Admin Reason: Aadhaar name mismatch'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
    });

    testWidgets('5. Seed purchase confirm shows Confirming Purchase (not Booking), avoids extra profile fetch, pops cleanly into Purchase Booked invoice, and shows errors inline', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkflowRepository();
      await tester.pumpWidget(_wrapScreen(SeedCatalogScreen(repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Purchase').first);
      await tester.pumpAndSettle();

      repo.getFarmerProfileCalls = 0;
      repo.purchaseCompleter = Completer<Map<String, dynamic>>();

      await tester.ensureVisible(find.text('Confirm'));
      await tester.tap(find.text('Confirm'));
      await tester.pump();

      // Shows confirming state (never 'Booking...'), avoids blocking on /profile, and does not render invoice behind open sheet
      expect(find.text('Booking...'), findsNothing);
      expect(find.text('Confirming Purchase...'), findsOneWidget);
      expect(find.text('Purchase Booked!'), findsNothing);
      expect(repo.getFarmerProfileCalls, equals(0));

      repo.purchaseCompleter!.complete({
        'success': true,
        'invoice_number': 'INV-7701',
        'quantity_kg': 1.0,
        'price_per_kg': 180.0,
        'total_amount': 180.0,
        'payment_status': 'Unpaid',
      });
      await tester.pumpAndSettle();

      // Sheet closes and transitions cleanly to Purchase Booked invoice screen
      expect(find.text('Confirm'), findsNothing);
      expect(find.text('Purchase Booked!'), findsOneWidget);
      expect(find.text('Invoice generated'), findsOneWidget);
      expect(find.text('INV-7701'), findsOneWidget);

      // Verify backend errors surface inside open purchase sheet instead of leaving stuck state
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      repo.purchaseCompleter = null;
      repo.purchaseErrorToThrow = 'Insufficient seed stock in selected warehouse.';

      await tester.tap(find.text('Purchase').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Confirm'));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Insufficient seed stock in selected warehouse.'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Purchase Booked!'), findsNothing);
    });
  });
}
