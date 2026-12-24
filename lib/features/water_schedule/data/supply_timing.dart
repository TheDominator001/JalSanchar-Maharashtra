/// Start and end of one supply, in minutes after midnight. An [end] beyond
/// 24 hours means the supply runs past midnight.
class SupplyRange {
  final int start;
  final int? end;

  const SupplyRange(this.start, [this.end]);
}

/// One supply on a calendar day.
class NextSupply {
  final DateTime day;
  final SupplyRange range;

  const NextSupply({required this.day, required this.range});

  DateTime _at(int minutes) =>
      DateTime(day.year, day.month, day.day, 0, minutes);

  DateTime get start => _at(range.start);

  /// Without a published end time, the supply counts as over once it starts.
  DateTime get end => _at(range.end ?? range.start);

  bool isOnAt(DateTime now) => !start.isAfter(now) && end.isAfter(now);
}

extension SortedSupplies on Iterable<NextSupply> {
  List<NextSupply> get sortedByStart =>
      toList()..sort((a, b) => a.start.compareTo(b.start));
}

/// Reads and writes the timing and frequency texts of a water schedule.
///
/// Officials choose these from a clock and a list, and they are stored as
/// plain text such as "7:00 AM to 9:00 AM" and "Every 2 days". Text typed
/// freely is only read when all of it is understood.
abstract final class SupplyTiming {
  static final _range = RegExp(
    r'^(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm)?'
    r'(?:\s*(?:to|-|–)\s*(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm))?$',
    caseSensitive: false,
  );

  static SupplyRange? parseRange(String? text) {
    final m = _range.firstMatch(text?.trim() ?? '');
    if (m == null) return null;

    final hasEnd = m[4] != null;
    // In "6 to 8 AM" the first time has no AM or PM, so it is not certain.
    final start = _minutes(m[1], m[2], m[3]);
    if (start == null) return null;
    if (!hasEnd) return SupplyRange(start);

    final end = _minutes(m[4], m[5], m[6]);
    if (end == null || end == start) return null;
    return SupplyRange(start, end < start ? end + 24 * 60 : end);
  }

  static int? _minutes(String? hour, String? minute, String? half) {
    if (hour == null || half == null) return null;
    final h = int.parse(hour);
    final m = int.parse(minute ?? '0');
    if (h < 1 || h > 12 || m > 59) return null;
    return (h % 12 + (half.toLowerCase() == 'pm' ? 12 : 0)) * 60 + m;
  }

  static String formatRange(int start, int? end) => end == null
      ? formatTime(start)
      : '${formatTime(start)} to ${formatTime(end)}';

  static String formatTime(int minutes) =>
      '${clock(minutes)} ${minutes ~/ 60 % 24 < 12 ? 'AM' : 'PM'}';

  /// The time without AM or PM, such as "7:00".
  static String clock(int minutes) {
    final hour = minutes ~/ 60 % 12;
    return '${hour == 0 ? 12 : hour}:${(minutes % 60).toString().padLeft(2, '0')}';
  }

  static int? parseInterval(String? text) {
    final t = (text ?? '').trim().toLowerCase();
    if (const ['daily', 'every day'].contains(t)) return 1;
    if (RegExp(r'^(on )?alternate[ -]days?$|^every other day$').hasMatch(t)) {
      return 2;
    }
    if (const ['weekly', 'every week', 'once a week'].contains(t)) return 7;
    final days = int.tryParse(
      RegExp(r'^every (\d{1,2}) days$').firstMatch(t)?[1] ?? '',
    );
    return days == null || days < 1 ? null : days;
  }

  static String formatInterval(int days) => switch (days) {
    1 => 'Daily',
    7 => 'Weekly',
    _ => 'Every $days days',
  };
}
