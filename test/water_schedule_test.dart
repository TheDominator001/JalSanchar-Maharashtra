import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/core/scope/district_scope.dart';
import 'package:jal_sanchar/features/water_schedule/data/models/water_schedule_model.dart';
import 'package:jal_sanchar/features/water_schedule/data/supply_timing.dart';

WaterScheduleModel _schedule({
  DateTime? from,
  DateTime? to,
  String title = 'Alternate-day supply',
  String source = 'Order 12',
  String scope = 'Pune',
  String? timings,
  String? frequency,
}) {
  return WaterScheduleModel(
    id: 's1',
    scopeId: scope,
    type: WaterScheduleType.waterSupply,
    title: title,
    effectiveFrom: from ?? DateTime(2026, 12, 10),
    effectiveTo: to,
    dataSource: source,
    status: ScheduleStatus.draft,
    timings: timings,
    frequency: frequency,
  );
}

void main() {
  group('SupplyTiming', () {
    test('reads back what the form writes', () {
      for (final (start, end) in [(420, 540), (0, 30), (720, null)]) {
        final range = SupplyTiming.parseRange(
          SupplyTiming.formatRange(start, end),
        )!;
        expect((range.start, range.end), (start, end));
      }
      for (var days = 1; days <= 7; days++) {
        final text = SupplyTiming.formatInterval(days);
        expect(SupplyTiming.parseInterval(text), days);
      }
    });

    test('does not guess at text it cannot fully read', () {
      for (final text in [
        null,
        '',
        'Morning',
        '6 to 8 AM',
        '25:00 AM',
        '6 AM to 8 AM and 5 PM to 7 PM',
      ]) {
        expect(SupplyTiming.parseRange(text), isNull, reason: '$text');
      }
      expect(SupplyTiming.parseInterval('Every 2 days in summer'), isNull);
      expect(SupplyTiming.parseInterval('Every 0 days'), isNull);
      expect(SupplyTiming.parseInterval('Alternate days'), 2);
    });
  });

  group('WaterScheduleModel.nextSupply', () {
    WaterScheduleModel every2({
      DateTime? to,
      String timings = '7 AM to 9 AM',
    }) => _schedule(timings: timings, frequency: 'Every 2 days', to: to);

    test('finds the next supply day', () {
      final next = every2().nextSupply(DateTime(2026, 12, 11, 10))!;
      expect(next.start, DateTime(2026, 12, 12, 7));
    });

    test('stays on a supply until it ends, then moves on', () {
      final during = DateTime(2026, 12, 12, 8);
      expect(every2().nextSupply(during)!.isOnAt(during), isTrue);
      final after = every2().nextSupply(DateTime(2026, 12, 12, 9))!;
      expect(after.start, DateTime(2026, 12, 14, 7));
    });

    test('knows a supply that runs past midnight', () {
      final now = DateTime(2026, 12, 13, 0, 30);
      final next = every2(timings: '11:00 PM to 1:00 AM').nextSupply(now)!;
      expect(next.day, DateTime(2026, 12, 12));
      expect(next.isOnAt(now), isTrue);
    });

    test('has none after the schedule ends or without a known timing', () {
      final now = DateTime(2026, 12, 12, 10);
      expect(every2(to: DateTime(2026, 12, 13)).nextSupply(now), isNull);
      expect(every2(timings: 'Morning').nextSupply(now), isNull);
    });
  });

  group('WaterScheduleModel.appliesOn', () {
    test('covers every day from start to end, inclusive', () {
      final schedule = _schedule(to: DateTime(2026, 12, 12));

      expect(schedule.appliesOn(DateTime(2026, 12, 9)), isFalse);
      expect(schedule.appliesOn(DateTime(2026, 12, 10, 18)), isTrue);
      expect(schedule.appliesOn(DateTime(2026, 12, 12, 23)), isTrue);
      expect(schedule.appliesOn(DateTime(2026, 12, 13)), isFalse);
    });

    test('counts only supply days when the frequency is known', () {
      final schedule = _schedule(frequency: 'Every 2 days');

      expect(schedule.appliesOn(DateTime(2026, 12, 10)), isTrue);
      expect(schedule.appliesOn(DateTime(2026, 12, 11)), isFalse);
      expect(schedule.appliesOn(DateTime(2026, 12, 12)), isTrue);
    });

    test('an open-ended schedule continues indefinitely', () {
      final schedule = _schedule();

      expect(schedule.appliesOn(DateTime(2030, 1, 1)), isTrue);
    });
  });

  group('WaterScheduleModel.validate', () {
    test('accepts a complete schedule', () {
      expect(_schedule().validate(), isEmpty);
    });

    test('rejects an end date before the start date', () {
      expect(_schedule(to: DateTime(2026, 12, 1)).validate(), isNotEmpty);
    });

    test('requires an official source, title and district', () {
      expect(_schedule(source: ' ').validate(), isNotEmpty);
      expect(_schedule(title: 'ab').validate(), isNotEmpty);
      expect(_schedule(scope: '').validate(), isNotEmpty);
    });
  });

  group('DistrictScope.fromName', () {
    test('matches canonical names regardless of case and spacing', () {
      expect(DistrictScope.fromName('PUNE'), 'Pune');
      expect(DistrictScope.fromName('  mumbai   suburban '), 'Mumbai Suburban');
    });

    test('maps former district names to current ones', () {
      expect(DistrictScope.fromName('Ahmednagar'), 'Ahilyanagar');
      expect(DistrictScope.fromName('Aurangabad'), 'Chhatrapati Sambhajinagar');
      expect(DistrictScope.fromName('Osmanabad'), 'Dharashiv');
    });

    test('returns null for unknown or empty names', () {
      expect(DistrictScope.fromName('Bengaluru'), isNull);
      expect(DistrictScope.fromName(''), isNull);
      expect(DistrictScope.fromName(null), isNull);
    });

    test('lists all 36 districts', () {
      expect(DistrictScope.districts.length, 36);
    });
  });
}
