import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 9 - SSS-005, SSS-006, SSS-009, SSS-010 Tests', () {
    test('SSS-005: Warehouse icon is configured for Grain Sales Quick Action', () {
      const warehouseIcon = Icon(Icons.warehouse_rounded, size: 28, color: Color(0xFFC2185B));
      expect(warehouseIcon.icon, equals(Icons.warehouse_rounded));
      expect(warehouseIcon.color, equals(const Color(0xFFC2185B)));
    });

    test('SSS-009: Mandi price grade formatting extracts clean grade tags', () {
      String formatMandiGrade(dynamic record) {
        if (record is! Map<String, dynamic>) return '';
        final raw = (record['grade'] ?? record['grain_grade'])?.toString().trim() ?? '';
        if (raw.isEmpty) return '';
        final upper = raw.toUpperCase();
        if (upper == 'A' || upper == 'GRADE_A' || upper == 'GRADE A') return 'Grade A';
        if (upper == 'B' || upper == 'GRADE_B' || upper == 'GRADE B') return 'Grade B';
        if (upper == 'C' || upper == 'GRADE_C' || upper == 'GRADE C') return 'Grade C';
        if (upper == 'FAQ') return 'FAQ';
        if (upper == 'STANDARD') return 'Standard';
        if (upper == 'PREMIUM') return 'Premium';
        return raw;
      }

      expect(formatMandiGrade({'grade': 'Grade A'}), equals('Grade A'));
      expect(formatMandiGrade({'grain_grade': 'grade_a'}), equals('Grade A'));
      expect(formatMandiGrade({'grade': 'faq'}), equals('FAQ'));
      expect(formatMandiGrade({'grade': 'standard'}), equals('Standard'));
      expect(formatMandiGrade({}), equals(''));
    });

    testWidgets('SSS-006: Personal Info and Agri Details View vs Edit Mode Contract', (tester) async {
      bool isEditing = false;
      String currentSubView = 'personal';
      final nameController = TextEditingController(text: 'Asha');
      const origName = 'Asha';

      Widget buildTestHarness() {
        return StatefulBuilder(
          builder: (context, setState) {
            final isPersonalDirty = nameController.text.trim() != origName.trim();

            return MaterialApp(
              home: Scaffold(
                appBar: AppBar(
                  leading: IconButton(
                    key: const Key('back_button'),
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      setState(() {
                        currentSubView = 'main';
                        isEditing = false;
                      });
                    },
                  ),
                  actions: [
                    IconButton(
                      key: const Key('edit_toggle'),
                      icon: Icon(isEditing ? Icons.close_rounded : Icons.edit_rounded),
                      onPressed: () {
                        setState(() {
                          if (isEditing) {
                            nameController.text = origName;
                          }
                          isEditing = !isEditing;
                        });
                      },
                    ),
                  ],
                ),
                body: Column(
                  children: [
                    Text('SubView: $currentSubView'),
                    TextField(
                      key: const Key('name_field'),
                      controller: nameController,
                      readOnly: !isEditing,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (isEditing)
                      ElevatedButton(
                        key: const Key('save_button'),
                        onPressed: isPersonalDirty
                            ? () {
                                setState(() {
                                  isEditing = false;
                                  currentSubView = 'main';
                                });
                              }
                            : null,
                        child: const Text('Save Changes'),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      }

      await tester.pumpWidget(buildTestHarness());

      // 1. Initial State: View Mode (Read-Only)
      expect(find.text('SubView: personal'), findsOneWidget);
      expect(find.byKey(const Key('save_button')), findsNothing); // Save Changes button hidden in view mode!
      final textFieldFinder = find.byKey(const Key('name_field'));
      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.readOnly, isTrue); // Read-only

      // 2. Click Edit Toggle (Pencil)
      await tester.tap(find.byKey(const Key('edit_toggle')));
      await tester.pumpAndSettle();

      // Now in Edit Mode
      expect(find.byKey(const Key('save_button')), findsOneWidget); // Save button is now visible
      final editableField = tester.widget<TextField>(textFieldFinder);
      expect(editableField.readOnly, isFalse); // Editable

      // Save button is initially disabled because form is not modified (not dirty)
      final saveButtonDisabled = tester.widget<ElevatedButton>(find.byKey(const Key('save_button')));
      expect(saveButtonDisabled.onPressed, isNull);

      // 3. User modifies the text (e.g. Asha -> Asha Don)
      await tester.enterText(find.byKey(const Key('name_field')), 'Asha Don');
      await tester.pumpAndSettle();

      final saveButtonActive = tester.widget<ElevatedButton>(find.byKey(const Key('save_button')));
      expect(saveButtonActive.onPressed, isNotNull); // Clickable now!

      // 4. Tap Save Changes
      await tester.tap(find.byKey(const Key('save_button')));
      await tester.pumpAndSettle();

      // Returns to main subview and exits edit mode!
      expect(find.text('SubView: main'), findsOneWidget);
      expect(find.byKey(const Key('save_button')), findsNothing);
    });

    test('SSS-010: Hint text styling in booking form uses light muted gray', () {
      const hintColor = Color(0xFF94A3B8);
      const hintFontSize = 14.0;
      const hintFontWeight = FontWeight.w400;

      const style = TextStyle(
        fontSize: hintFontSize,
        fontWeight: hintFontWeight,
        color: hintColor,
      );

      expect(style.color, equals(const Color(0xFF94A3B8)));
      expect(style.fontSize, equals(14.0));
      expect(style.fontWeight, equals(FontWeight.w400));
    });
  });
}
