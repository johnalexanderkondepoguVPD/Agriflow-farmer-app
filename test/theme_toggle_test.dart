import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:farmer_flutter/core/constants/app_constants.dart';
import 'package:farmer_flutter/core/theme/app_theme.dart';
import 'package:farmer_flutter/core/theme/theme_provider.dart';
import 'package:farmer_flutter/core/widgets/theme_toggle_pill.dart';

void main() {
  testWidgets('themeProvider toggles between light and dark mode and persists', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            final mode = ref.watch(themeProvider);
            return MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              home: Scaffold(
                body: Column(
                  children: [
                    Text(mode == ThemeMode.dark ? 'DARK' : 'LIGHT'),
                    ThemeTogglePill(
                      isDark: mode == ThemeMode.dark,
                      onToggle: () => ref.read(themeProvider.notifier).toggleTheme(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LIGHT'), findsOneWidget);
    expect(find.byType(ThemeTogglePill), findsOneWidget);

    await tester.tap(find.byType(ThemeTogglePill));
    await tester.pumpAndSettle();

    expect(find.text('DARK'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppConstants.keyTheme), 'dark');

    await tester.tap(find.byType(ThemeTogglePill));
    await tester.pumpAndSettle();

    expect(find.text('LIGHT'), findsOneWidget);
    expect(prefs.getString(AppConstants.keyTheme), 'light');
  });
}
