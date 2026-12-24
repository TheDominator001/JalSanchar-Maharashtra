import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/core/l10n/strings.dart';
import 'package:jal_sanchar/core/settings/app_settings.dart';
import 'package:jal_sanchar/features/announcements/data/models/official_update_model.dart';
import 'package:jal_sanchar/features/submissions/presentation/video_gallery_screen.dart';
import 'package:jal_sanchar/features/water_calendar/presentation/water_calendar_screen.dart';
import 'package:jal_sanchar/features/water_schedule/data/models/water_schedule_model.dart';
import 'package:jal_sanchar/shared/services/supply_log_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every string has English, Hindi and Marathi', () {
    for (final entry in allStrings.entries) {
      for (final lang in ['en', 'hi', 'mr']) {
        expect(
          entry.value[lang]?.trim().isNotEmpty,
          isTrue,
          reason: '${entry.key} missing $lang',
        );
      }
    }
  });

  test('language is saved and used by tr', () async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.setLanguage('mr');
    expect(tr('nav.complaint'), 'तक्रार');
    await AppSettings.setLanguage('xx');
    expect(AppSettings.language.value, 'mr');
    await AppSettings.setLanguage('en');
    expect(tr('nav.complaint'), 'Complaint');
    expect(tr('no.such.key'), 'no.such.key');
  });

  test('supply marks give an average gap', () async {
    SharedPreferences.setMockInitialValues({});
    await SupplyLogStorage.set(DateTime(2026, 12, 1), SupplyMark.came);
    await SupplyLogStorage.set(DateTime(2026, 12, 4), SupplyMark.came);
    await SupplyLogStorage.set(DateTime(2026, 12, 7), SupplyMark.came);
    await SupplyLogStorage.set(DateTime(2026, 12, 5), SupplyMark.missed);
    final log = await SupplyLogStorage.load();
    expect(SupplyLogStorage.averageGap(log, DateTime(2026, 12, 22)), 3);
    await SupplyLogStorage.set(DateTime(2026, 12, 7), null);
    expect((await SupplyLogStorage.load()).length, 3);
  });

  test('calendar days combine schedules, dated notices and own marks', () {
    final schedule = WaterScheduleModel(
      id: 's',
      scopeId: 'Pune',
      type: WaterScheduleType.waterSupply,
      title: 'Supply',
      effectiveFrom: DateTime(2026, 12, 10),
      effectiveTo: DateTime(2026, 12, 20),
      dataSource: 'Office',
      status: ScheduleStatus.published,
    );
    final notice = OfficialUpdateModel(
      id: 'n',
      kind: OfficialUpdateKind.notice,
      scopeId: 'Pune',
      category: 'maintenance',
      priority: OfficialUpdatePriority.urgent,
      title: 'Repair',
      message: 'Pipeline repair work.',
      dataSource: 'Office',
      status: UpdateStatus.published,
      effectiveFrom: DateTime(2026, 12, 15),
      effectiveTo: DateTime(2026, 12, 16),
    );
    final log = {'2026-12-15': SupplyMark.missed};
    final day = dayInfo(DateTime(2026, 12, 15), [schedule], [notice], log);
    expect(day.supply, hasLength(1));
    expect(day.problems, hasLength(1));
    expect(day.mark, SupplyMark.missed);
    final other = dayInfo(DateTime(2026, 12, 25), [schedule], [notice], log);
    expect(other.supply, isEmpty);
    expect(other.problems, isEmpty);
  });

  test('gallery reads YouTube thumbnails and refuses non-https links', () {
    final v = GalleryVideo.fromJson('a', {
      'videoUrl': 'https://youtu.be/abcDEF12345',
      'scopeId': 'Pune',
    })!;
    expect(v.thumbnail, 'https://img.youtube.com/vi/abcDEF12345/hqdefault.jpg');
    expect(
      GalleryVideo.fromJson('b', {
        'videoUrl': 'https://www.youtube.com/watch?v=XYZ123abc',
      })!.youtubeId,
      'XYZ123abc',
    );
    expect(GalleryVideo.fromJson('c', {'videoUrl': 'http://x.org/v'}), isNull);
  });

  test('Every citizen-screen phrase has Hindi and Marathi', () {
    for (final entry in allPhrases.entries) {
      expect(entry.value, hasLength(2), reason: entry.key);
      expect(
        entry.value.every((t) => t.trim().isNotEmpty),
        isTrue,
        reason: entry.key,
      );
    }
    AppSettings.language.value = 'mr';
    expect(tx('Submit complaint'), 'तक्रार सादर करा');
    AppSettings.language.value = 'hi';
    expect(tx('Submit complaint'), 'शिकायत जमा करें');
    expect(
      tx('Some text with no translation'),
      'Some text with no translation',
    );
    AppSettings.language.value = 'en';
    expect(tx('Submit complaint'), 'Submit complaint');
  });
}
