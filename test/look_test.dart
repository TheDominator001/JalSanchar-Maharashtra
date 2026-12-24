import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/app/jal_sanchar_app.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';
import 'package:jal_sanchar/core/settings/app_settings.dart';
import 'package:jal_sanchar/features/admin/presentation/screens/admin_login_screen.dart';
import 'package:jal_sanchar/features/start/start_screen.dart';
import 'package:jal_sanchar/features/welcome/presentation/welcome_screen.dart';
import 'package:jal_sanchar/shared/widgets/jal_sanchar_drawer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrast between two colours, as WCAG counts it. Text needs 4.5.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return x > y ? x / y : y / x;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppSettings.themeMode.value = ThemeMode.light);

  const brand = [
    AppTheme.primary,
    AppTheme.dark,
    AppTheme.muted,
    AppTheme.terracotta,
    AppTheme.water,
    AppTheme.orange,
    AppTheme.teal,
    AppTheme.green,
    AppTheme.red,
  ];
  const panels = [Colors.white, AppTheme.light, AppTheme.background];

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    test('every brand colour can be read on every panel, $mode', () {
      AppSettings.themeMode.value = mode;
      for (final color in brand) {
        for (final panel in panels) {
          expect(
            _contrast(AppTheme.ink(color), AppTheme.fill(panel)),
            greaterThanOrEqualTo(4.5),
            reason: '$color on $panel',
          );
        }
      }
    });

    for (final (name, screen) in [
      ('official login', const AdminLoginScreen()),
      ('welcome', const WelcomeScreen()),
      ('language', const LanguageScreen()),
    ]) {
      testWidgets('$name screen has readable text, $mode', (tester) async {
        AppSettings.themeMode.value = mode;
        final semantics = tester.ensureSemantics();
        tester.view.physicalSize = const Size(412, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: mode == ThemeMode.dark
                ? AppTheme.blackTheme
                : AppTheme.lightTheme,
            home: screen,
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }

  testWidgets('choosing black repaints a screen that is already open', (
    tester,
  ) async {
    await tester.pumpWidget(const JalSancharApp());
    await tester.pump(StartScreen.duration);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Official'));
    await tester.tap(find.text('Official'));
    await tester.pumpAndSettle();
    Color brandName() =>
        tester.widget<Text>(find.text('JAL SANCHAR')).style!.color!;
    final before = brandName();

    await AppSettings.setDarkMode(true);
    await tester.pumpAndSettle();

    expect(before.computeLuminance(), lessThan(0.1));
    expect(brandName().computeLuminance(), greaterThan(0.4));
  });

  for (final (name, screen) in [
    ('welcome', const WelcomeScreen()),
    ('start', const StartScreen(developer: 'A long developer name')),
  ]) {
    testWidgets('$name screen fits a small phone with large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: screen,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
