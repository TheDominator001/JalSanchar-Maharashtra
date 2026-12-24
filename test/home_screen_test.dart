import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/app/theme/app_theme.dart';
import 'package:jal_sanchar/core/settings/app_settings.dart';
import 'package:jal_sanchar/features/announcements/data/models/official_update_model.dart';
import 'package:jal_sanchar/features/home/presentation/home_screen.dart';
import 'package:jal_sanchar/features/info_directory/data/info_entry.dart';
import 'package:jal_sanchar/features/water_schedule/data/models/water_schedule_model.dart';

class _Feeds implements HomeFeeds {
  final WaterScheduleModel schedule;

  _Feeds(this.schedule);

  @override
  Future<Map<String, String?>> savedArea() async => {
    'type': 'Rural',
    'districtName': 'Pune',
    'talukaName': 'Haveli',
    'villageName': 'Wagholi',
  };

  @override
  Stream<List<WaterScheduleModel>> schedules(String scopeId) =>
      Stream.value([schedule]);

  @override
  Stream<List<OfficialUpdateModel>> notices(String? scopeId) =>
      Stream.value(const []);

  @override
  Stream<List<InfoEntry>> contacts(String? scopeId) => Stream.value(const []);
}

Future<void> _show(
  WidgetTester tester, {
  required String? timings,
  String language = 'en',
  double textScale = 1,
}) async {
  AppSettings.language.value = language;
  addTearDown(() => AppSettings.language.value = 'en');
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: Locale(language),
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('mr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: HomeScreen(
        clock: () => DateTime(2026, 12, 24, 10),
        feeds: _Feeds(
          WaterScheduleModel(
            id: 's',
            scopeId: 'Pune',
            type: WaterScheduleType.waterSupply,
            title: 'Sample supply',
            effectiveFrom: DateTime(2026, 12, 21),
            timings: timings,
            frequency: 'Every 2 days',
            dataSource: 'Office',
            status: ScheduleStatus.published,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the day and time of the next supply', (tester) async {
    await _show(tester, timings: '7:00 AM to 9:00 AM');

    expect(find.text('7:00'), findsOneWidget);
    expect(find.text('Tomorrow\nmorning'), findsOneWidget);
    expect(find.text('Every 2 days'), findsOneWidget);
    expect(find.text('Until 9:00 AM'), findsOneWidget);
  });

  testWidgets('uses Marathi words and numbers in Marathi', (tester) async {
    await _show(tester, timings: '7:00 AM to 9:00 AM', language: 'mr');

    expect(find.text('७:००'), findsOneWidget);
    expect(find.text('उद्या\nसकाळी'), findsOneWidget);
    expect(find.text('दर २ दिवसांनी'), findsOneWidget);
  });

  testWidgets('shows a timing written in words as it is', (tester) async {
    await _show(tester, timings: 'After the pump repair');

    expect(find.text('After the pump repair'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await _show(tester, timings: '11:30 AM', language: 'mr', textScale: 1.6);

    expect(tester.takeException(), isNull);
  });
}
