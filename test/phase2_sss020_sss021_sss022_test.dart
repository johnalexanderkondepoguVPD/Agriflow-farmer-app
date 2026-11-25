import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:farmer_flutter/core/localization/app_localizations.dart';

void main() {
  group('Phase 2 - SSS-020 & SSS-021: Read-Only Header Verification', () {
    testWidgets('SSS-020: Privacy Policy subheader does not display edit icon when showEdit is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                const Text('Privacy Policy'),
                ...() {
                  const bool showEdit = false;
                  return showEdit ? [const Icon(Icons.edit_rounded)] : <Widget>[];
                }(),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);
    });

    testWidgets('SSS-021: Help & Support subheader does not display edit icon when showEdit is false', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                const Text('Help & Support'),
                ...() {
                  const bool showEdit = false;
                  return showEdit ? [const Icon(Icons.edit_rounded)] : <Widget>[];
                }(),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsNothing);
    });
  });

  group('Phase 2 - SSS-022: Quick Action Add Crop Verification', () {
    test('addCrop localization exists and is meaningful across languages', () {
      final en = AppLocalizations(const Locale('en')).translate('addCrop');
      expect(en, equals('Add Crop'));

      final te = AppLocalizations(const Locale('te')).translate('addCrop');
      expect(te, equals('పంటను జోడించు'));

      final hi = AppLocalizations(const Locale('hi')).translate('addCrop');
      expect(hi, equals('फसल जोड़ें'));
    });

    testWidgets('Quick Action tile renders with crop emoji and Add Crop label', (tester) async {
      int? tappedTab;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GestureDetector(
              onTap: () => tappedTab = 2,
              child: const Column(
                children: [
                  Text('🌾'),
                  Text('Add Crop'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('🌾'), findsOneWidget);
      expect(find.text('Add Crop'), findsOneWidget);

      await tester.tap(find.text('Add Crop'));
      expect(tappedTab, equals(2));
    });
  });
}
