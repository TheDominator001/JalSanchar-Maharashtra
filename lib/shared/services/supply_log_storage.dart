import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The citizen's own record of the days water came or did not come. It is
/// kept only on this phone and never sent anywhere.
enum SupplyMark { came, missed }

class SupplyLogStorage {
  static const String _key = 'supply_log_v1';

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Future<Map<String, SupplyMark>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in map.entries)
          if (e.value == 'came' || e.value == 'missed')
            e.key: e.value == 'came' ? SupplyMark.came : SupplyMark.missed,
      };
    } catch (_) {
      return {};
    }
  }

  /// Saves [mark] for [day], or clears the day when [mark] is null.
  static Future<Map<String, SupplyMark>> set(
    DateTime day,
    SupplyMark? mark,
  ) async {
    final log = await load();
    if (mark == null) {
      log.remove(dayKey(day));
    } else {
      log[dayKey(day)] = mark;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({for (final e in log.entries) e.key: e.value.name}),
    );
    return log;
  }

  /// Average number of days between the logged supply days in the last
  /// [window] days, or null with fewer than two of them.
  static double? averageGap(
    Map<String, SupplyMark> log,
    DateTime today, {
    int window = 60,
  }) {
    final from = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: window));
    final days =
        log.entries
            .where((e) => e.value == SupplyMark.came)
            .map((e) => DateTime.parse(e.key))
            .where((d) => !d.isBefore(from))
            .toList()
          ..sort();
    if (days.length < 2) return null;
    final total = days.last.difference(days.first).inDays;
    return total / (days.length - 1);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
