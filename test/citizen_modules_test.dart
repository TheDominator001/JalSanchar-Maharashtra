import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/core/settings/app_settings.dart';
import 'package:jal_sanchar/features/info_directory/data/info_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('display mode is saved and restored', () async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.load();
    expect(AppSettings.themeMode.value, ThemeMode.light);
    await AppSettings.setDarkMode(true);
    AppSettings.themeMode.value = ThemeMode.light;
    await AppSettings.load();
    expect(AppSettings.themeMode.value, ThemeMode.dark);
  });

  test('information entries default to state-wide drafts', () {
    final entry = InfoEntry.fromJson('x', {'title': 'Scheme', 'kind': 'contact'});
    expect(entry.kind, InfoKind.contact);
    expect(entry.scopeId, statewideScope);
    expect(entry.isPublished, isFalse);
  });
}
