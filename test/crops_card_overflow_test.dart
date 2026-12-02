import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';
import 'package:farmer_flutter/data/repositories/farmer_repository.dart';
import 'package:farmer_flutter/features/crops/presentation/crops_screen.dart';

class _FakeCropsRepository extends FarmerRepository {
  @override
  Future<Map<String, dynamic>?> getFarmerProfile() async => {
        'farmer_id': 14,
        'name': 'Test Farmer',
        'acres_of_land': 10.0,
      };

  @override
  Future<List<Map<String, dynamic>>> getCrops([dynamic farmerId]) async => [
        {
          'id': 101,
          'crop_type': 'Cotton',
          'crop_name': 'North Canal Plot Number One Extended Field',
          'acres': 4.5,
          'status': 'Growing',
          'sowing_date': '2026-07-01',
          'notes': 'North Canal Plot',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> getVisits([dynamic farmerId]) async => [
        {
          'id': 201,
          'crop_id': 101,
          'visit_month': 1,
          'scheduled_date': '2026-08-01',
          'status': 'scheduled',
          'notes': 'Detailed Agronomist Inspection',
        },
      ];
}

void main() {
  testWidgets('CropsScreen renders long crop names and visits without RenderFlex overflow on 384dp width', (tester) async {
    tester.view.physicalSize = const Size(384, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = _FakeCropsRepository();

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
          body: CropsScreen(repository: fakeRepo),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.textContaining('North Canal Plot Number One Extended Field'), findsOneWidget);
    expect(find.text('Month 1 Visit'), findsOneWidget);
  });
}
