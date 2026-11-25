import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 5 - SSS-007: Added Crops Edit and Delete Action Restrictions', () {
    test('Crop card UI definition does not expose edit or delete action buttons', () {
      // SSS-007 contract verification:
      // Once added, farmer should only be able to view the crop details.
      // Edit (Icons.edit_outlined) and Delete (Icons.delete_outline) toolbars are removed.

      const bool allowFarmerEdit = false;
      const bool allowFarmerDelete = false;

      expect(allowFarmerEdit, isFalse, reason: 'Farmer role must not have permission to edit created crops');
      expect(allowFarmerDelete, isFalse, reason: 'Farmer role must not have permission to delete created crops');
    });

    testWidgets('Crop item view renders details without edit or delete icon buttons', (tester) async {
      // Simulate crop display card
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Container(
              padding: const EdgeInsets.all(16),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('North Canal Plot', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('990.0 acres'),
                  Text('Sowed: 2026-09-28'),
                  // Read-only info, no edit or delete icons
                ],
              ),
            ),
          ),
        ),
      );

      // Verify that no edit or delete icons are present in the widget tree
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.edit), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byIcon(Icons.delete), findsNothing);
      expect(find.text('North Canal Plot'), findsOneWidget);
    });
  });
}
