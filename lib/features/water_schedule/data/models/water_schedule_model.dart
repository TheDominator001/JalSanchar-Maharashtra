import 'package:cloud_firestore/cloud_firestore.dart';

import '../supply_timing.dart';

/// Kind of schedule an official publishes.
enum WaterScheduleType {
  waterSupply('water_supply', 'Water supply'),
  damRelease('dam_release', 'Dam water release');

  final String code;
  final String label;

  const WaterScheduleType(this.code, this.label);

  static WaterScheduleType fromCode(String? value) {
    return WaterScheduleType.values.firstWhere(
      (type) => type.code == value,
      orElse: () => WaterScheduleType.waterSupply,
    );
  }
}

/// Publication state of a schedule.
enum ScheduleStatus {
  draft('draft', 'Draft'),
  published('published', 'Published'),
  withdrawn('withdrawn', 'Withdrawn');

  final String code;
  final String label;

  const ScheduleStatus(this.code, this.label);

  static ScheduleStatus fromCode(String? value) {
    return ScheduleStatus.values.firstWhere(
      (status) => status.code == value,
      orElse: () => ScheduleStatus.draft,
    );
  }
}

/// A water supply or dam release schedule stored in
/// `water_supply_schedules`.
class WaterScheduleModel {
  final String id;
  final String scopeId;
  final WaterScheduleType type;
  final String title;
  final String? areaDescription;
  final String? damId;
  final String? damName;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final String? timings;
  final String? frequency;
  final String? notes;
  final String dataSource;
  final ScheduleStatus status;
  final DateTime? publishedAt;
  final DateTime? updatedAt;

  const WaterScheduleModel({
    required this.id,
    required this.scopeId,
    required this.type,
    required this.title,
    required this.effectiveFrom,
    required this.dataSource,
    required this.status,
    this.areaDescription,
    this.damId,
    this.damName,
    this.effectiveTo,
    this.timings,
    this.frequency,
    this.notes,
    this.publishedAt,
    this.updatedAt,
  });

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  factory WaterScheduleModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return WaterScheduleModel(
      id: id,
      scopeId: data['scopeId']?.toString() ?? '',
      type: WaterScheduleType.fromCode(data['scheduleType']?.toString()),
      title: data['title']?.toString() ?? '',
      areaDescription: _text(data['areaDescription']),
      damId: _text(data['damId']),
      damName: _text(data['damName']),
      effectiveFrom: _toDate(data['effectiveFrom']) ?? DateTime(1970),
      effectiveTo: _toDate(data['effectiveTo']),
      timings: _text(data['timings']),
      frequency: _text(data['frequency']),
      notes: _text(data['notes']),
      dataSource: data['dataSource']?.toString() ?? '',
      status: ScheduleStatus.fromCode(data['publicationStatus']?.toString()),
      publishedAt: _toDate(data['publishedAt']),
      updatedAt: _toDate(data['updatedAt']),
    );
  }

  /// Editable fields only. Workflow and audit fields are set by the
  /// repository.
  Map<String, dynamic> toEditableFields() {
    return {
      'scopeId': scopeId,
      'scheduleType': type.code,
      'title': title.trim(),
      'areaDescription': areaDescription,
      'damId': damId,
      'damName': damName,
      'effectiveFrom': Timestamp.fromDate(_startOfDay(effectiveFrom)),
      'effectiveTo': effectiveTo == null
          ? null
          : Timestamp.fromDate(_startOfDay(effectiveTo!)),
      'timings': timings,
      'frequency': frequency,
      'notes': notes,
      'dataSource': dataSource.trim(),
    };
  }

  static DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Days between supplies, or null when [frequency] is written in words the
  /// app cannot read. A one-day schedule needs no frequency.
  int? get intervalDays {
    final end = effectiveTo;
    if (end != null && _startOfDay(end) == _startOfDay(effectiveFrom)) return 1;
    return SupplyTiming.parseInterval(frequency);
  }

  /// The supply going on at [now], or the next one after it. Null when the
  /// timing or frequency is written in words, or the schedule has ended.
  NextSupply? nextSupply(DateTime now) {
    final range = SupplyTiming.parseRange(timings);
    final step = intervalDays;
    if (range == null || step == null) return null;

    final first = _startOfDay(effectiveFrom);
    // Start one round early, so a supply that runs past midnight is found.
    final round = _daysBetween(first, now) ~/ step - 1;
    for (var k = round < 0 ? 0 : round; ; k++) {
      final day = DateTime(first.year, first.month, first.day + k * step);
      final last = effectiveTo;
      if (last != null && day.isAfter(_startOfDay(last))) return null;
      final next = NextSupply(day: day, range: range);
      if (next.end.isAfter(now)) return next;
    }
  }

  static int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  /// True when the schedule applies on [day]. An open-ended schedule applies
  /// from its start date onwards. When the frequency is known, such as every
  /// 2 days, only the supply days count.
  bool appliesOn(DateTime day) {
    final date = _startOfDay(day);
    final start = _startOfDay(effectiveFrom);

    if (date.isBefore(start)) return false;

    final step = intervalDays;
    if (step != null && _daysBetween(start, date) % step != 0) return false;

    final end = effectiveTo;
    if (end == null) return true;

    return !date.isAfter(_startOfDay(end));
  }

  /// Returns a list of problems, empty when the schedule can be saved.
  List<String> validate() {
    final problems = <String>[];

    if (scopeId.trim().isEmpty) problems.add('Select a district.');
    if (title.trim().length < 3) {
      problems.add('Enter a title of at least 3 characters.');
    }
    if (dataSource.trim().isEmpty) {
      problems.add(
        'Enter the official source, such as the issuing office or order number.',
      );
    }
    final end = effectiveTo;
    if (end != null && _startOfDay(end).isBefore(_startOfDay(effectiveFrom))) {
      problems.add('The end date cannot be before the start date.');
    }

    return problems;
  }
}
