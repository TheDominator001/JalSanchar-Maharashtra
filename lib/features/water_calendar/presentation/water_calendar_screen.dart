import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../water_schedule/data/models/water_schedule_model.dart';
import '../../water_schedule/data/repositories/water_schedule_repository.dart';

class WaterCalendarScreen extends StatefulWidget {
  const WaterCalendarScreen({super.key});

  @override
  State<WaterCalendarScreen> createState() => _WaterCalendarScreenState();
}

class _WaterCalendarScreenState extends State<WaterCalendarScreen> {
  DateTime displayedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selectedDate = DateTime.now();

  final WaterScheduleRepository _repository = WaterScheduleRepository();

  bool _loadingArea = true;
  String? _savedDistrictName;
  String? _scopeId;
  Stream<List<WaterScheduleModel>>? _schedules;

  @override
  void initState() {
    super.initState();
    _loadArea();
  }

  Future<void> _loadArea() async {
    final saved = await SelectedAreaStorage.getSavedArea();
    final districtName = saved['districtName'];
    final scopeId = DistrictScope.fromName(districtName);

    if (!mounted) return;

    setState(() {
      _loadingArea = false;
      _savedDistrictName = districtName;
      _scopeId = scopeId;
      _schedules = scopeId == null ? null : _repository.watchPublished(scopeId);
    });
  }

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  String get _monthTitle {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[displayedMonth.month - 1]} ${displayedMonth.year}';
  }

  int get _daysInMonth =>
      DateTime(displayedMonth.year, displayedMonth.month + 1, 0).day;

  int get _firstWeekdayOffset =>
      DateTime(displayedMonth.year, displayedMonth.month, 1).weekday - 1;

  void _changeMonth(int amount) {
    setState(() {
      displayedMonth = DateTime(
        displayedMonth.year,
        displayedMonth.month + amount,
      );
      selectedDate = DateTime(
        displayedMonth.year,
        displayedMonth.month,
        1,
      );
    });
  }

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Supply Calendar'),
      ),
      body: SafeArea(
        child: _schedules == null
            ? _buildCalendar(const [], null)
            : StreamBuilder<List<WaterScheduleModel>>(
                stream: _schedules,
                builder: (context, snapshot) => _buildCalendar(
                  snapshot.data ?? const [],
                  snapshot,
                ),
              ),
      ),
    );
  }

  Widget _buildCalendar(
    List<WaterScheduleModel> schedules,
    AsyncSnapshot<List<WaterScheduleModel>>? snapshot,
  ) {
    final cells = _firstWeekdayOffset + _daysInMonth;
    final rowCount = (cells / 7).ceil();
    final selectedSchedules = schedules
        .where((schedule) => schedule.appliesOn(selectedDate))
        .toList();

    return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: AppTheme.primaryBlue,
                    size: 34,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Water Supply Calendar',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.darkBlue,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'View scheduled supply information for your area.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildStatusNotice(snapshot),
            const SizedBox(height: 20),
            Row(
              children: [
                IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous month',
                ),
                Expanded(
                  child: Text(
                    _monthTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next month',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: _weekdays
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            ...List.generate(rowCount, (row) {
              return Row(
                children: List.generate(7, (column) {
                  final dayNumber = row * 7 + column - _firstWeekdayOffset + 1;

                  if (dayNumber < 1 || dayNumber > _daysInMonth) {
                    return const Expanded(child: SizedBox(height: 46));
                  }

                  final date = DateTime(
                    displayedMonth.year,
                    displayedMonth.month,
                    dayNumber,
                  );
                  final isSelected = _isSameDay(date, selectedDate);
                  final isToday = _isSameDay(date, DateTime.now());

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            selectedDate = date;
                          });
                        },
                        child: Container(
                          height: 42,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryBlue
                                : isToday
                                    ? AppTheme.lightBlue
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: isToday && !isSelected
                                ? Border.all(color: AppTheme.primaryBlue)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              if (schedules.any((item) => item.appliesOn(date)))
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.primaryBlue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            }),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selectedDate.day} ${_monthName(selectedDate.month)} '
                      '${selectedDate.year}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (selectedSchedules.isEmpty)
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.event_note_rounded,
                            color: AppTheme.primaryBlue,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No published water schedule covers this date.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      )
                    else
                      ...selectedSchedules.map(_buildScheduleDetails),
                  ],
                ),
              ),
            ),
          ],
        );
  }

  Widget _buildStatusNotice(
    AsyncSnapshot<List<WaterScheduleModel>>? snapshot,
  ) {
    final IconData icon;
    final String message;
    Widget? action;

    if (_loadingArea) {
      icon = Icons.hourglass_top_rounded;
      message = 'Loading your saved area...';
    } else if (_savedDistrictName == null) {
      icon = Icons.location_off_rounded;
      message = 'Save your area in My Area to see published water schedules '
          'for your district.';
      action = TextButton(
        onPressed: () => context.go('/my-area'),
        child: const Text('Open My Area'),
      );
    } else if (_scopeId == null) {
      icon = Icons.help_outline_rounded;
      message = 'Your saved district "$_savedDistrictName" could not be '
          'matched to a Maharashtra district, so schedules cannot be shown.';
    } else if (snapshot != null && snapshot.hasError) {
      icon = Icons.cloud_off_rounded;
      message = 'Schedules for $_scopeId could not be loaded. Check your '
          'connection and try again.';
    } else if (snapshot == null || !snapshot.hasData) {
      icon = Icons.hourglass_top_rounded;
      message = 'Loading published schedules for $_scopeId...';
    } else if (snapshot.data!.isEmpty) {
      icon = Icons.info_outline_rounded;
      message = 'No water schedule has been published for $_scopeId yet. '
          'Dates with a published schedule are marked with a dot.';
    } else {
      icon = Icons.verified_rounded;
      message = 'Showing official schedules published for $_scopeId. '
          'Dates with a schedule are marked with a dot.';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Colors.orange),
              const SizedBox(width: 9),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _buildScheduleDetails(WaterScheduleModel schedule) {
    final end = schedule.effectiveTo;
    final dates = end == null
        ? 'From ${_formatDate(schedule.effectiveFrom)}'
        : '${_formatDate(schedule.effectiveFrom)} to ${_formatDate(end)}';

    final lines = <String>[
      schedule.type.label,
      if (schedule.areaDescription != null) 'Area: ${schedule.areaDescription}',
      if (schedule.damName != null) 'Dam: ${schedule.damName}',
      dates,
      if (schedule.timings != null) 'Timings: ${schedule.timings}',
      if (schedule.frequency != null) 'Frequency: ${schedule.frequency}',
      if (schedule.notes != null) schedule.notes!,
      'Source: ${schedule.dataSource}',
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.water_drop_rounded, color: AppTheme.primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                ...lines.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(line, style: const TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthName(date.month)} ${date.year}';

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return months[month - 1];
  }
}
