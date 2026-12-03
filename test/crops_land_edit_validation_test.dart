import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/core/utils/land_validation.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/account/presentation/account_screen.dart';
import 'package:farmer_flutter/features/crops/presentation/crops_screen.dart';

class _FakeLandRepository extends FarmerRepository {
  _FakeLandRepository({
    required this.profileAcres,
    required this.crops,
  });

  double profileAcres;
  final List<Map<String, dynamic>> crops;
  final List<Map<String, dynamic>> profileUpdates = [];

  @override
  Future<dynamic> getFarmerId() async => 14;

  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async => {
        'farmer_id': 14,
        'name': 'Asha',
        'phone': '9502662924',
        'district': 'Kurnool',
        'village': 'Kalluru',
        'acres_of_land': profileAcres,
      };

  @override
  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async =>
      crops.map((c) => Map<String, dynamic>.from(c)).toList();

  @override
  Future<List<Map<String, dynamic>>> getVisits([dynamic farmerId]) async => [];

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
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> updates) async {
    profileUpdates.add(Map<String, dynamic>.from(updates));
    if (updates['acres_of_land'] != null) {
      profileAcres = (updates['acres_of_land'] as num).toDouble();
    }
    return {
      'farmer_id': 14,
      'name': 'Asha',
      'acres_of_land': profileAcres,
    };
  }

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
    final created = {
      'id': crops.length + 101,
      'crop_name': location ?? '$cropType Field',
      'crop_type': cropType,
      'acres': acres,
      'sowing_date': sowingDate,
      'status': status ?? 'Sowing',
    };
    crops.add(created);
    return created;
  }
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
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
    home: Scaffold(body: child),
  );
}

void main() {
  group('LandValidation unit rules', () {
    test('Rejects reducing total land below active cultivated acres (99 cultivated -> 60 or 9)', () {
      final err60 = LandValidation.validateTotalLandUpdate(
        enteredAcres: 60,
        cultivatedAcres: 99,
      );
      expect(err60, isNotNull);
      expect(err60, contains('99 acres are under cultivation'));

      final err9 = LandValidation.validateTotalLandUpdate(
        enteredAcres: 9,
        cultivatedAcres: 99,
      );
      expect(err9, isNotNull);
      expect(err9, contains('99 acres are under cultivation'));
    });

    test('Allows increasing landholding (99 -> 150) and computes 51 acres remaining', () {
      final err = LandValidation.validateTotalLandUpdate(
        enteredAcres: 150,
        cultivatedAcres: 99,
      );
      expect(err, isNull);
      expect(LandValidation.calculateAvailableAcres(150, 99), equals(51.0));
    });

    test('Excludes harvested/completed/sold crops from cultivated acres and allows reducing freed land', () {
      final crops = <Map<String, dynamic>>[
        {'id': 1, 'acres': 59.0, 'status': 'Growing'},
        {'id': 2, 'acres': 15.0, 'status': 'Harvested'},
        {'id': 3, 'acres': 10.0, 'status': 'Harvest'},
        {'id': 4, 'acres': 8.0, 'lifecycle_status': 'harvested', 'status': 'Growing'},
        {'id': 5, 'acres': 7.0, 'stage_progress_percent': 100.0, 'status': 'Maturity'},
      ];

      final cultivated = LandValidation.calculateCultivatedAcres(crops);
      final harvested = LandValidation.calculateHarvestedAcres(crops);
      expect(cultivated, equals(59.0));
      expect(harvested, equals(40.0));
      expect(LandValidation.calculateAvailableAcres(99.0, cultivated), equals(40.0));

      // Reducing from 99 down to 60 (>= 59 active) is permitted
      expect(
        LandValidation.validateTotalLandUpdate(enteredAcres: 60, cultivatedAcres: cultivated),
        isNull,
      );
      // Reducing below 59 active (e.g. 58) is NOT permitted
      final err58 = LandValidation.validateTotalLandUpdate(
        enteredAcres: 58,
        cultivatedAcres: cultivated,
      );
      expect(err58, isNotNull);
      expect(err58, contains('59 acres are under cultivation'));
    });
  });

  group('CropsScreen land editing & post-harvest flow', () {
    testWidgets('Blocks reducing 99 -> 60/9 while 99 cultivated, allows expanding to 150 (51 free) and adding new crop', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeLandRepository(
        profileAcres: 99.0,
        crops: [
          {'id': 1, 'crop_name': 'Cotton Plot', 'crop_type': 'Cotton', 'acres': 99.0, 'status': 'Growing', 'sowing_date': '2026-07-01'},
        ],
      );

      await tester.pumpWidget(_wrapWithApp(CropsScreen(repository: repo)));
      await tester.pumpAndSettle();

      expect(find.text('99.0'), findsOneWidget);
      expect(find.textContaining('99.0 ac cultivated (0.0 ac free)'), findsOneWidget);

      // Open Edit Land modal
      await tester.tap(find.byKey(const Key('edit_land_button')));
      await tester.pumpAndSettle();

      final landField = find.byKey(const Key('edit_land_acres_field'));
      final saveBtn = find.byKey(const Key('save_land_button'));

      // Try reducing 99 -> 60 -> must show validation error and disable Save
      await tester.enterText(landField, '60');
      await tester.pumpAndSettle();
      expect(find.textContaining('99 acres are under cultivation'), findsOneWidget);
      ElevatedButton saveButtonWidget = tester.widget(saveBtn);
      expect(saveButtonWidget.onPressed, isNull);

      // Try reducing 99 -> 9 -> must still show validation error and disable Save
      await tester.enterText(landField, '9');
      await tester.pumpAndSettle();
      expect(find.textContaining('99 acres are under cultivation'), findsOneWidget);
      saveButtonWidget = tester.widget(saveBtn);
      expect(saveButtonWidget.onPressed, isNull);

      // Expand land to 150 -> validation clears, preview shows 51.0 ac available
      await tester.enterText(landField, '150');
      await tester.pumpAndSettle();
      expect(find.textContaining('99 acres are under cultivation'), findsNothing);
      expect(find.text('51.0 ac'), findsOneWidget);

      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(repo.profileUpdates.last['acres_of_land'], equals(150.0));
      expect(find.text('150.0'), findsOneWidget);
      expect(find.textContaining('99.0 ac cultivated (51.0 ac free)'), findsOneWidget);

      // Now open Add Crop -> 51.0 ac available lets farmer add 25.0 ac crop
      await tester.tap(find.text('Add Crop'));
      await tester.pumpAndSettle();
      expect(find.text('51.0 ac'), findsOneWidget);

      final cropAcresField = find.widgetWithText(TextField, '2.5');
      await tester.enterText(cropAcresField, '25');
      await tester.pumpAndSettle();

      final submitCropBtn = find.text('✓ Add Crop');
      await tester.ensureVisible(submitCropBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitCropBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('124.0 ac cultivated (26.0 ac free)'), findsOneWidget);
    });

    testWidgets('Allows reducing total land by harvested acres (40 ac harvested of 99 -> 59 cultivated; permits 60, blocks 50)', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeLandRepository(
        profileAcres: 99.0,
        crops: [
          {'id': 1, 'crop_name': 'Cotton Plot', 'crop_type': 'Cotton', 'acres': 59.0, 'status': 'Growing', 'sowing_date': '2026-07-01'},
          {'id': 2, 'crop_name': 'Rice Plot', 'crop_type': 'Rice', 'acres': 40.0, 'status': 'Harvested', 'sowing_date': '2026-06-01'},
        ],
      );

      await tester.pumpWidget(_wrapWithApp(CropsScreen(repository: repo)));
      await tester.pumpAndSettle();

      expect(find.textContaining('59.0 ac cultivated (40.0 ac free)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('edit_land_button')));
      await tester.pumpAndSettle();

      final landField = find.byKey(const Key('edit_land_acres_field'));
      final saveBtn = find.byKey(const Key('save_land_button'));

      // Trying 50 (< 59 under cultivation) is not permitted
      await tester.enterText(landField, '50');
      await tester.pumpAndSettle();
      expect(find.textContaining('59 acres are under cultivation'), findsOneWidget);
      ElevatedButton saveButtonWidget = tester.widget(saveBtn);
      expect(saveButtonWidget.onPressed, isNull);

      // Trying 60 (>= 59 under cultivation) IS permitted after harvest
      await tester.enterText(landField, '60');
      await tester.pumpAndSettle();
      expect(find.textContaining('59 acres are under cultivation'), findsNothing);
      expect(find.text('1.0 ac'), findsOneWidget);

      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(repo.profileUpdates.last['acres_of_land'], equals(60.0));
      expect(find.textContaining('59.0 ac cultivated (1.0 ac free)'), findsOneWidget);
    });
  });

  group('AccountScreen agricultural land validation', () {
    testWidgets('Prevents reducing land size below cultivated acres in Account -> Agricultural Details', (tester) async {
      tester.view.physicalSize = const Size(384, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeLandRepository(
        profileAcres: 99.0,
        crops: [
          {'id': 1, 'crop_name': 'Cotton Plot', 'crop_type': 'Cotton', 'acres': 99.0, 'status': 'Growing'},
        ],
      );

      await tester.pumpWidget(_wrapWithApp(AccountScreen(initialSubView: 'agri', repository: repo)));
      await tester.pumpAndSettle();

      // Enable editing
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pumpAndSettle();

      final landField = find.byKey(const Key('agri_land_size_field'));
      final saveBtn = find.byKey(const Key('agri_save_changes_button'));

      // Reducing 99 -> 60 shows inline validation and disables Save Changes
      await tester.enterText(landField, '60');
      await tester.pumpAndSettle();
      expect(find.textContaining('99 acres are under cultivation'), findsOneWidget);
      ElevatedButton saveWidget = tester.widget(saveBtn);
      expect(saveWidget.onPressed, isNull);

      // Increasing 99 -> 150 clears error, shows remaining available, and saves
      await tester.enterText(landField, '150');
      await tester.pumpAndSettle();
      expect(find.textContaining('99 acres are under cultivation'), findsNothing);
      expect(find.textContaining('51 Available'), findsOneWidget);

      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(repo.profileUpdates.last['acres_of_land'], equals(150.0));
    });
  });
}
