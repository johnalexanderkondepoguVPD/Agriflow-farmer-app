import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/core/utils/form_validators.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/account/presentation/account_screen.dart';
import 'package:farmer_flutter/features/auth/presentation/login_screen.dart';
import 'package:farmer_flutter/features/crops/presentation/crops_screen.dart';
import 'package:farmer_flutter/features/grain_sales/presentation/grain_sales_screen.dart';
import 'package:farmer_flutter/features/seeds/presentation/seed_catalog_screen.dart';

class _FakeAllFormsRepository extends FarmerRepository {
  int loginCalls = 0;
  String? lastLoginPhone;
  int purchaseCalls = 0;
  int addCropCalls = 0;
  int bookSlotCalls = 0;
  int bankRequestCalls = 0;
  Map<String, dynamic>? lastBankRequest;

  List<Map<String, dynamic>> seeds = [
    {
      'id': 'seed-out',
      'name': 'Zero Stock Seed',
      'crop_type': 'Cotton',
      'variety': 'Out',
      'price_per_kg': 200.0,
      'stock_kg': 0,
    },
    {
      'id': 'seed-limited',
      'name': 'Limited Stock Seed',
      'crop_type': 'Rice',
      'variety': 'BPT',
      'price_per_kg': 120.0,
      'stock_kg': 3,
    },
  ];

  List<Map<String, dynamic>> warehouses = [
    {
      'id': 'wh-1',
      'name': 'Kurnool Central Warehouse Hub',
      'address': 'Kurnool',
      'total_capacity_kg': 5000.0,
      'current_load_kg': 1000.0,
    },
  ];

  @override
  Future<FarmerAuthResponse> signInWithMobileOrEmail(
    String phoneOrEmail,
    String password,
  ) async {
    loginCalls++;
    lastLoginPhone = phoneOrEmail;
    return FarmerAuthResponse(
      user: FarmerUser(id: 'u-1', name: 'Test Farmer', phone: phoneOrEmail),
      accessToken: 'token',
      refreshToken: 'refresh',
    );
  }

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
      seeds;

  @override
  Future<List<Map<String, dynamic>>> getWarehouses() async => warehouses;

  @override
  Future<dynamic> getFarmerId() async => '14';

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
    return {
      'success': true,
      'invoice_number': 'INV-9001',
      'quantity_kg': quantityKg,
      'price_per_kg': unitPrice,
      'total_amount': totalAmount,
      'payment_status': 'Unpaid',
    };
  }

  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async => {
        'id': 14,
        'farmer_id': 14,
        'name': 'Asha Devi',
        'phone': '9502662924',
        'district': 'Kurnool',
        'village': 'Nandyal Road',
        'acres_of_land': 10.0,
        'soil_type': 'Black Cotton Soil',
        'irrigation_type': 'Drip Irrigation',
        'primary_crop': 'Cotton',
        'secondary_crop': 'Chilli',
        'total_fields': 1,
        'documents': <String, dynamic>{},
      };

  @override
  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async => [];

  @override
  Future<List<Map<String, dynamic>>> getVisits([dynamic farmerId]) async => [];

  @override
  Future<Map<String, dynamic>> getDashboard([dynamic farmerId]) async => {};

  @override
  Future<List<Map<String, dynamic>>> getAllTransactions({
    DateTime? fromDate,
    DateTime? toDate,
  }) async =>
      [];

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
    return {
      'id': 99,
      'crop_name': (location != null && location.isNotEmpty) ? location : '$cropType Field',
      'crop_type': cropType,
      'acres': acres,
      'sowing_date': sowingDate,
      'status': status ?? 'Sowing',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getBookingSlots([dynamic farmerId]) async => [];

  @override
  Future<List<Map<String, dynamic>>> getGrainSales([dynamic farmerId]) async => [];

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
    bookSlotCalls++;
    return {
      'booking': {
        'id': 42,
        'status': 'pending',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    return body;
  }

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
  Future<void> requestBankChange({
    dynamic farmerId,
    required String bankName,
    required String accountNumber,
    required String ifscCode,
    String? upiId,
  }) async {
    bankRequestCalls++;
    lastBankRequest = {
      'bank_name': bankName,
      'account_number': accountNumber,
      'ifsc_code': ifscCode,
      'upi_id': upiId,
    };
  }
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
  group('FormValidators unit checks across all 7 form domains', () {
    test('Login mobile and password validators', () {
      expect(FormValidators.validateLoginMobile(''), isNotNull);
      expect(FormValidators.validateLoginMobile('abc'), isNotNull);
      expect(FormValidators.validateLoginMobile('1234567890'), isNotNull);
      expect(FormValidators.validateLoginMobile('95026 62924'), isNull);
      expect(FormValidators.validateLoginMobile('9999999999'), isNull);

      expect(FormValidators.validateLoginPassword(''), isNotNull);
      expect(FormValidators.validateLoginPassword('12345'), isNotNull);
      expect(FormValidators.validateLoginPassword('FarmerPassword123'), isNull);
    });

    test('Seed purchase validators check stock, past dates, and warehouse', () {
      final now = DateTime(2026, 7, 15);
      expect(
        FormValidators.validateSeedPurchase(
          quantityKg: 2,
          availableStockKg: 0,
          pickupDate: '2026-07-15',
          warehouse: 'Hub',
          now: now,
        ),
        contains('out of stock'),
      );
      expect(
        FormValidators.validateSeedPurchase(
          quantityKg: 5,
          availableStockKg: 3,
          pickupDate: '2026-07-15',
          warehouse: 'Hub',
          now: now,
        ),
        contains('Only 3 kg'),
      );
      expect(
        FormValidators.validateSeedPurchase(
          quantityKg: 2,
          availableStockKg: 10,
          pickupDate: '2026-07-10',
          warehouse: 'Hub',
          now: now,
        ),
        contains('past'),
      );
      expect(
        FormValidators.validateSeedPurchase(
          quantityKg: 2,
          availableStockKg: 10,
          pickupDate: '2026-07-15',
          warehouse: '',
          now: now,
        ),
        contains('warehouse'),
      );
      expect(
        FormValidators.validateSeedPurchase(
          quantityKg: 2,
          availableStockKg: 10,
          pickupDate: '2026-07-15',
          warehouse: 'Hub',
          now: now,
        ),
        isNull,
      );
    });

    test('Crop, warehouse slot, personal, agri, and bank validators', () {
      expect(FormValidators.validateCustomCropName(''), isNotNull);
      expect(FormValidators.validateCustomCropName('1234'), isNotNull);
      expect(FormValidators.validateCustomCropName('Sunflower'), isNull);

      expect(
        FormValidators.validateCropAcreage(
          raw: '0',
          totalLandAcres: 10,
          availableAcres: 10,
        ),
        isNotNull,
      );
      expect(
        FormValidators.validateCropAcreage(
          raw: '12',
          totalLandAcres: 10,
          availableAcres: 8,
        ),
        contains('Exceeds'),
      );

      expect(
        FormValidators.validateWarehouseBookingQty(
          raw: '0',
          availableCapacityKg: 1000,
        ),
        isNotNull,
      );
      expect(FormValidators.validateOriginFarmAddress('ab'), isNotNull);
      expect(FormValidators.validateOriginFarmAddress('Kalluru Plot 4'), isNull);

      expect(FormValidators.validateFullName('A'), isNotNull);
      expect(FormValidators.validateFullName('Farmer123'), isNotNull);
      expect(FormValidators.validateFullName('Asha Devi'), isNull);
      expect(FormValidators.validateOptionalLocation('A'), isNotNull);
      expect(FormValidators.validateOptionalFullAddress('Road'), isNotNull);

      expect(
        FormValidators.validateOptionalCropField('123', fieldLabel: 'Primary crop'),
        isNotNull,
      );
      expect(
        FormValidators.validateOptionalCropField(
          'Cotton',
          fieldLabel: 'Secondary crop',
          otherCropToCompare: 'cotton',
        ),
        contains('differ'),
      );

      expect(FormValidators.validateBankName('123'), isNotNull);
      expect(FormValidators.validateBankAccountNumber('1234*56789'), isNotNull);
      expect(FormValidators.validateBankAccountNumber('12345678'), isNotNull);
      expect(FormValidators.validateBankAccountNumber('123456789012'), isNull);
      expect(
        FormValidators.validateConfirmAccountNumber(
          accountNumber: '123456789012',
          confirmAccountNumber: '123456789099',
        ),
        isNotNull,
      );
      expect(FormValidators.validateIfscCode('SBIN1001234'), isNotNull);
      expect(FormValidators.validateIfscCode('sbin0001234'), isNull);
      expect(FormValidators.validateOptionalUpiId('bad@'), isNotNull);
      expect(FormValidators.validateOptionalUpiId('asha@sbi'), isNull);
    });
  });

  group('Widget validation checks across all 7 UI forms (384x800)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.srisivasai.seeds/credentials'),
        (call) async => null,
      );
    });

    testWidgets('1. Login form shows inline field errors and blocks invalid login', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(body: LoginScreen(repository: repo)),
          ),
          GoRoute(
            path: '/home',
            builder: (_, __) => const Scaffold(body: Text('Home')),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
        ),
      );
      await tester.pumpAndSettle();

      // Tap submit empty -> inline validation on mobile & password, 0 repo calls
      await tester.ensureVisible(find.byType(ElevatedButton).first);
      await tester.tap(find.byType(ElevatedButton).first);
      await tester.pumpAndSettle();

      expect(repo.loginCalls, equals(0));
      expect(find.text('Please enter your mobile number.'), findsWidgets);
      expect(find.text('Please enter your password.'), findsOneWidget);

      // Enter invalid short mobile & short password
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '12345');
      await tester.enterText(fields.at(1), '123');
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter a valid 10-digit mobile number'), findsOneWidget);
      expect(find.text('Password must be at least 6 characters.'), findsOneWidget);

      // Fix both -> errors disappear and login submits normalized phone
      await tester.enterText(fields.at(0), '95026 62924');
      await tester.enterText(fields.at(1), 'FarmerPassword123');
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter a valid 10-digit mobile number'), findsNothing);
      expect(find.text('Password must be at least 6 characters.'), findsNothing);

      await tester.ensureVisible(find.byType(ElevatedButton).first);
      await tester.tap(find.byType(ElevatedButton).first);
      await tester.pumpAndSettle();

      expect(repo.loginCalls, equals(1));
      expect(repo.lastLoginPhone, equals('9502662924'));
    });

    testWidgets('2. Buying seeds blocks out-of-stock purchase and enforces available stock limit', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      await tester.pumpWidget(_wrapScreen(SeedCatalogScreen(repository: repo)));
      await tester.pumpAndSettle();

      // Open out-of-stock seed sheet
      await tester.tap(find.text('Purchase').first);
      await tester.pumpAndSettle();

      expect(find.text('This seed variety is currently out of stock.'), findsOneWidget);
      await tester.ensureVisible(find.text('Confirm'));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(repo.purchaseCalls, equals(0));
      expect(find.text('Confirm'), findsOneWidget); // Sheet stayed open!

      // Close sheet
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open second seed (stock_kg: 3) and increment past 3 -> capped at 3
      final limitedCardPurchase = find.text('Purchase').at(1);
      await tester.ensureVisible(limitedCardPurchase);
      await tester.pumpAndSettle();
      await tester.tap(limitedCardPurchase);
      await tester.pumpAndSettle();

      expect(find.textContaining('3 kg available'), findsOneWidget);
      final plusBtn = find.text('+').last;
      for (int i = 0; i < 5; i++) {
        await tester.tap(plusBtn);
        await tester.pumpAndSettle();
      }
      expect(find.text('3'), findsWidgets);
    });

    testWidgets('3. Adding crops validates custom variety and acreage inline', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      await tester.pumpWidget(_wrapScreen(CropsScreen(repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Crop').first);
      await tester.pumpAndSettle();

      // Switch crop type to Other without filling custom name
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Other Crop Variety').last);
      await tester.pumpAndSettle();

      final addBtn = find.text('✓ Add Crop');
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      expect(repo.addCropCalls, equals(0));
      expect(find.text('Please enter the custom crop variety name.'), findsWidgets);

      // Clear acres to trigger inline acreage error
      await tester.enterText(find.widgetWithText(TextField, '2.5'), '');
      await tester.pumpAndSettle();
      expect(find.text('Acreage is required.'), findsOneWidget);

      // Fill valid custom variety and acreage
      await tester.enterText(find.widgetWithText(TextField, 'e.g. Sunflower / Mustard'), 'Sunflower');
      await tester.enterText(find.widgetWithText(TextField, 'Number of acres (e.g. 4.5)'), '3');
      await tester.pumpAndSettle();

      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      expect(repo.addCropCalls, equals(1));
    });

    testWidgets('4. Warehouse booking slot validates empty/invalid qty and origin address inline', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      await tester.pumpWidget(_wrapScreen(GrainSalesScreen(repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Book Slot'));
      await tester.pumpAndSettle();

      final confirmBtn = find.text('Confirm Delivery Slot');
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(repo.bookSlotCalls, equals(0));
      expect(find.text('Estimated quantity is required.'), findsWidgets);
      expect(find.text('Origin farm address is required.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'Enter quantity in kg'), '500');
      await tester.enterText(find.widgetWithText(TextField, 'e.g. Kalluru Farm, Plot #14'), 'abc');
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid origin address (min 4 characters).'), findsOneWidget);
    });

    testWidgets('5 & 6. Account Personal Info and Agri Details validate fields inline', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      await tester.pumpWidget(_wrapScreen(AccountScreen(initialSubView: 'personal', repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('personal_name_field')), 'A1');
      await tester.enterText(find.byKey(const Key('personal_location_field')), 'X');
      await tester.enterText(find.byKey(const Key('personal_address_field')), 'Rd');
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid name using letters (no numbers or symbols).'), findsOneWidget);
      expect(find.text('Location must be at least 2 characters.'), findsOneWidget);
      expect(find.text('Full address must be at least 5 characters.'), findsOneWidget);

      final personalSave = tester.widget<ElevatedButton>(find.byKey(const Key('personal_save_changes_button')));
      expect(personalSave.onPressed, isNull);

      // Now verify Agricultural Details crop validation
      await tester.pumpWidget(_wrapScreen(AccountScreen(initialSubView: 'agri', repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('agri_primary_crop_field')), '99');
      await tester.enterText(find.byKey(const Key('agri_secondary_crop_field')), '99');
      await tester.pumpAndSettle();

      expect(find.text('Primary crop must contain letters.'), findsOneWidget);
      expect(find.text('Secondary crop must contain letters.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('agri_primary_crop_field')), 'Paddy');
      await tester.enterText(find.byKey(const Key('agri_secondary_crop_field')), 'paddy');
      await tester.pumpAndSettle();

      expect(find.text('Secondary crop should differ from Primary crop.'), findsOneWidget);
      final agriSave = tester.widget<ElevatedButton>(find.byKey(const Key('agri_save_changes_button')));
      expect(agriSave.onPressed, isNull);
    });

    testWidgets('7. Bank Details form shows inline errors for all fields and validates mismatch/IFSC/UPI', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAllFormsRepository();
      await tester.pumpWidget(_wrapScreen(AccountScreen(initialSubView: 'bank', repository: repo)));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add Bank Details'));
      await tester.tap(find.text('Add Bank Details'));
      await tester.pumpAndSettle();

      final submitBtn = find.text('Submit Bank Details');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.bankRequestCalls, equals(0));
      expect(find.text('Bank name is required.'), findsWidgets);
      expect(find.text('Account number is required.'), findsOneWidget);
      expect(find.text('Please re-enter your account number.'), findsOneWidget);
      expect(find.text('IFSC code is required.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('bank_name_field')), 'State Bank of India');
      await tester.enterText(find.byKey(const Key('bank_account_field')), '123456789012');
      await tester.enterText(find.byKey(const Key('bank_confirm_account_field')), '123456789000');
      await tester.enterText(find.byKey(const Key('bank_ifsc_field')), 'BADIFSC');
      await tester.enterText(find.byKey(const Key('bank_upi_field')), 'bad@');
      await tester.pumpAndSettle();

      expect(find.text('Account numbers do not match.'), findsOneWidget);
      expect(find.textContaining('Enter a valid 11-character IFSC code'), findsOneWidget);
      expect(find.text('Please enter a valid UPI ID (e.g. yourname@upi).'), findsOneWidget);

      // Fix fields -> submits cleanly
      await tester.enterText(find.byKey(const Key('bank_confirm_account_field')), '123456789012');
      await tester.enterText(find.byKey(const Key('bank_ifsc_field')), 'SBIN0001234');
      await tester.enterText(find.byKey(const Key('bank_upi_field')), 'asha@sbi');
      await tester.pumpAndSettle();

      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.bankRequestCalls, equals(1));
      expect(repo.lastBankRequest?['ifsc_code'], equals('SBIN0001234'));
    });
  });
}
