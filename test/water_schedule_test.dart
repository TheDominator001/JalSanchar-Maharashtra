import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/core/scope/district_scope.dart';
import 'package:jal_sanchar/features/water_schedule/data/models/water_schedule_model.dart';

WaterScheduleModel _schedule({
  DateTime? from,
  DateTime? to,
  String title = 'Alternate-day supply',
  String source = 'Order 12',
  String scope = 'Pune',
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
  );
}

void main() {
  group('WaterScheduleModel.appliesOn', () {
    test('covers every day from start to end, inclusive', () {
      final schedule = _schedule(to: DateTime(2026, 12, 12));

      expect(schedule.appliesOn(DateTime(2026, 12, 9)), isFalse);
      expect(schedule.appliesOn(DateTime(2026, 12, 10, 18)), isTrue);
      expect(schedule.appliesOn(DateTime(2026, 12, 12, 23)), isTrue);
      expect(schedule.appliesOn(DateTime(2026, 12, 13)), isFalse);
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
