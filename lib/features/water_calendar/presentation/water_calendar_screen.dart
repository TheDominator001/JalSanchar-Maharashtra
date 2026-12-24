import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/services/supply_log_storage.dart';
import '../../../shared/widgets/jal_ui.dart';
import '../../announcements/data/models/official_update_model.dart';
import '../../announcements/data/repositories/official_update_repository.dart';
import '../../water_schedule/data/models/water_schedule_model.dart';
import '../../water_schedule/data/repositories/water_schedule_repository.dart';
import '../../../core/l10n/strings.dart';

/// Where the calendar gets published schedules and notices. Tests pass
/// their own.
abstract class CalendarFeeds {
  Future<Map<String, String?>> savedArea();
  Stream<List<WaterScheduleModel>> schedules(String scopeId);
  Stream<List<OfficialUpdateModel>> notices(String scopeId);
}

class FirestoreCalendarFeeds implements CalendarFeeds {
  const FirestoreCalendarFeeds();

  @override
  Future<Map<String, String?>> savedArea() =>
      SelectedAreaStorage.getSavedArea();

  @override
  Stream<List<WaterScheduleModel>> schedules(String scopeId) =>
      WaterScheduleRepository().watchPublished(scopeId);

  @override
  Stream<List<OfficialUpdateModel>> notices(String scopeId) =>
      OfficialUpdateRepository().watchPublished(
        kind: OfficialUpdateKind.notice,
        districtScopeId: scopeId,
      );
}

/// What the calendar shows for one day.
class DayInfo {
  final List<WaterScheduleModel> supply;
  final List<WaterScheduleModel> releases;
  final List<OfficialUpdateModel> problems;
  final SupplyMark? mark;

  const DayInfo({
    this.supply = const [],
    this.releases = const [],
    this.problems = const [],
    this.mark,
  });
}

bool _covers(DateTime? from, DateTime? to, DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  if (from != null && d.isBefore(DateTime(from.year, from.month, from.day))) {
    return false;
  }
  if (to != null && d.isAfter(DateTime(to.year, to.month, to.day))) {
    return false;
  }
  return from != null || to != null;
}

/// Works out the colours of a day from published records and the citizen's
/// own log. A notice with dates counts as a supply problem on those days.
DayInfo dayInfo(
  DateTime day,
  List<WaterScheduleModel> schedules,
  List<OfficialUpdateModel> notices,
  Map<String, SupplyMark> log,
) {
  return DayInfo(
    supply: schedules
        .where(
          (s) => s.type == WaterScheduleType.waterSupply && s.appliesOn(day),
        )
        .toList(),
    releases: schedules
        .where(
          (s) => s.type == WaterScheduleType.damRelease && s.appliesOn(day),
        )
        .toList(),
    problems: notices
        .where((n) => _covers(n.effectiveFrom, n.effectiveTo, day))
        .toList(),
    mark: log[SupplyLogStorage.dayKey(day)],
  );
}

class WaterCalendarScreen extends StatefulWidget {
  final CalendarFeeds feeds;

  const WaterCalendarScreen({
    super.key,
    this.feeds = const FirestoreCalendarFeeds(),
  });

  @override
  State<WaterCalendarScreen> createState() => _WaterCalendarScreenState();
}

class _WaterCalendarScreenState extends State<WaterCalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  bool _loadingArea = true;
  String? _placeName;
  Stream<List<WaterScheduleModel>>? _schedules;
  Stream<List<OfficialUpdateModel>>? _notices;
  Map<String, SupplyMark> _log = {};

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await widget.feeds.savedArea();
    final log = await SupplyLogStorage.load();
    final scopeId = DistrictScope.fromName(saved['districtName']);
    if (!mounted) return;
    setState(() {
      _loadingArea = false;
      _log = log;
      _placeName =
          saved['villageName'] ??
          saved['urbanBodyName'] ??
          saved['districtName'];
      _schedules = scopeId == null ? null : widget.feeds.schedules(scopeId);
      _notices = scopeId == null ? null : widget.feeds.notices(scopeId);
    });
  }

  Future<void> _mark(SupplyMark? mark) async {
    final log = await SupplyLogStorage.set(_selected, mark);
    if (mounted) setState(() => _log = log);
  }

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('calendar.title'))),
      body: StreamBuilder<List<WaterScheduleModel>>(
        stream: _schedules,
        builder: (context, scheduleSnap) =>
            StreamBuilder<List<OfficialUpdateModel>>(
              stream: _notices,
              builder: (context, noticeSnap) => _body(
                scheduleSnap.data ?? const [],
                noticeSnap.data ?? const [],
                failed: scheduleSnap.hasError || noticeSnap.hasError,
              ),
            ),
      ),
    );
  }

  Widget _body(
    List<WaterScheduleModel> schedules,
    List<OfficialUpdateModel> notices, {
    required bool failed,
  }) {
    final now = DateTime.now();
    final monthLog = _log.entries.where(
      (e) => e.key.startsWith(
        '${_month.year}-${_month.month.toString().padLeft(2, '0')}',
      ),
    );
    final came = monthLog.where((e) => e.value == SupplyMark.came).length;
    final missed = monthLog.where((e) => e.value == SupplyMark.missed).length;
    final gap = SupplyLogStorage.averageGap(_log, now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _areaChip(),
        if (failed)
          Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              tx(
                'Some official information could not be loaded. '
                'Pull down or open the calendar again.',
              ),
              style: TextStyle(color: AppTheme.ink(AppTheme.red), fontSize: 15),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat(tx('Water came'), '$came', 'days this month', AppTheme.green),
            const SizedBox(width: 10),
            _stat(tx('No water'), '$missed', 'days this month', AppTheme.red),
          ],
        ),
        const SizedBox(height: 10),
        _gapCard(gap),
        const SizedBox(height: 14),
        _calendarCard(schedules, notices),
        const SizedBox(height: 14),
        _dayPanel(dayInfo(_selected, schedules, notices, _log)),
      ],
    );
  }

  Widget _areaChip() {
    return InkWell(
      onTap: () => context.go('/my-area'),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.fill(AppTheme.light),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on_rounded,
              color: AppTheme.ink(AppTheme.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _loadingArea
                    ? tx('Loading...')
                    : _placeName ?? tx('Choose your area to see its schedule'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, String note, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.fill(Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.line(color.withValues(alpha: 0.35)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink(color),
              ),
            ),
            Text(
              note,
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.ink(AppTheme.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gapCard(double? gap) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line(const Color(0xFFDCE8D8))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.fill(AppTheme.light),
            child: Icon(
              Icons.timelapse_rounded,
              color: AppTheme.ink(AppTheme.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx('Water comes every'),
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.ink(AppTheme.muted),
                  ),
                ),
                Text(
                  gap == null
                      ? tx('Mark 2 or more water days to see')
                      : '${gap.toStringAsFixed(gap % 1 == 0 ? 0 : 1)} days on average',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink(AppTheme.dark),
                  ),
                ),
                Text(
                  tx('From your own marks over the last 60 days'),
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.ink(AppTheme.muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarCard(
    List<WaterScheduleModel> schedules,
    List<OfficialUpdateModel> notices,
  ) {
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = DateTime(_month.year, _month.month).weekday - 1;
    final rows = ((offset + days) / 7).ceil();

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14123F7A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: tx('Previous month'),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(_month),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink(AppTheme.dark),
                  ),
                ),
              ),
              IconButton(
                tooltip: tx('Next month'),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink(
                          d == 'Sun' ? AppTheme.red : AppTheme.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _dayCell(
                      r * 7 + c - offset + 1,
                      days,
                      schedules,
                      notices,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _Legend(
                color: AppTheme.green,
                label: tx('Water came (your mark)'),
              ),
              _Legend(color: AppTheme.red, label: tx('No water (your mark)')),
              _Legend(
                color: AppTheme.water,
                label: tx('Supply scheduled'),
                ring: true,
              ),
              _Legend(color: AppTheme.orange, label: tx('Official notice')),
              _Legend(
                color: AppTheme.purple,
                label: tx('Dam release'),
                ring: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayCell(
    int day,
    int days,
    List<WaterScheduleModel> schedules,
    List<OfficialUpdateModel> notices,
  ) {
    if (day < 1 || day > days) return const SizedBox(height: 46);
    final date = DateTime(_month.year, _month.month, day);
    final info = dayInfo(date, schedules, notices, _log);
    final selected = _same(date, _selected);
    final today = _same(date, DateTime.now());

    Color? fill;
    if (info.mark == SupplyMark.came) fill = AppTheme.green;
    if (info.mark == SupplyMark.missed) fill = AppTheme.red;
    final ring = info.supply.isNotEmpty
        ? AppTheme.water
        : info.releases.isNotEmpty
        ? AppTheme.purple
        : null;

    return GestureDetector(
      onTap: () => setState(() => _selected = date),
      child: SizedBox(
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color:
                    fill ??
                    (today
                        ? AppTheme.fill(const Color(0xFFFFE7A8))
                        : selected
                        ? AppTheme.fill(AppTheme.light)
                        : null),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.line(
                    selected ? AppTheme.dark : ring ?? Colors.transparent,
                  ),
                  width: selected ? 2.2 : 2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: today || selected || fill != null
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: AppTheme.ink(
                    fill != null ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
            if (info.problems.isNotEmpty)
              Positioned(
                top: 2,
                right: 6,
                child: Container(
                  height: 10,
                  width: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.fill(AppTheme.orange),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            if (info.mark == SupplyMark.came)
              Positioned(
                bottom: 0,
                right: 4,
                child: Icon(
                  Icons.check_circle,
                  size: 14,
                  color: AppTheme.ink(AppTheme.dark),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dayPanel(DayInfo info) {
    final isFuture = _selected.isAfter(DateTime.now());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line(const Color(0xFFDCE8D8))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(_selected),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink(AppTheme.dark),
            ),
          ),
          const SizedBox(height: 10),
          if (!isFuture) ...[
            Text(
              tx('Did water come on this day?'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _markButton(
                    'Water came',
                    Icons.water_drop_rounded,
                    AppTheme.green,
                    SupplyMark.came,
                    info.mark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _markButton(
                    'No water',
                    Icons.format_color_reset_rounded,
                    AppTheme.red,
                    SupplyMark.missed,
                    info.mark,
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                tx('Your marks stay on this phone only.'),
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.ink(AppTheme.muted),
                ),
              ),
            ),
            const Divider(height: 24),
          ],
          if (info.supply.isEmpty &&
              info.releases.isEmpty &&
              info.problems.isEmpty)
            Text(
              tx('No official schedule or notice for this day.'),
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.ink(AppTheme.muted),
              ),
            ),
          for (final s in [...info.supply, ...info.releases]) _scheduleTile(s),
          for (final n in info.problems) _noticeTile(n),
        ],
      ),
    );
  }

  Widget _markButton(
    String label,
    IconData icon,
    Color color,
    SupplyMark mark,
    SupplyMark? current,
  ) {
    final on = current == mark;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTheme.fill(on ? color : Colors.white),
        foregroundColor: AppTheme.ink(on ? Colors.white : color),
        side: BorderSide(color: AppTheme.line(color)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: () => _mark(on ? null : mark),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  Widget _scheduleTile(WaterScheduleModel s) {
    final release = s.type == WaterScheduleType.damRelease;
    final color = release ? AppTheme.purple : AppTheme.water;
    final lines = [
      if (s.timings != null) 'Time: ${s.timings}',
      if (s.frequency != null) 'How often: ${s.frequency}',
      if (s.areaDescription != null) 'Area: ${s.areaDescription}',
      if (s.damName != null) 'Dam: ${s.damName}',
      if (s.notes != null) s.notes!,
      'Source: ${s.dataSource}',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.fill(color.withValues(alpha: 0.06)),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: AppTheme.line(color), width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusChip(s.type.label, color: color),
          const SizedBox(height: 6),
          Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          for (final l in lines) Text(l, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _noticeTile(OfficialUpdateModel n) {
    final color = noticeColor(n.priority);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.fill(color.withValues(alpha: 0.06)),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: AppTheme.line(color), width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusChip(n.categoryLabel, color: color),
          const SizedBox(height: 6),
          Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(n.message, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}

/// Notice colours by priority: red urgent, orange important, green normal.
Color noticeColor(OfficialUpdatePriority priority) => switch (priority) {
  OfficialUpdatePriority.urgent => AppTheme.red,
  OfficialUpdatePriority.high => AppTheme.orange,
  OfficialUpdatePriority.normal => AppTheme.green,
};

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool ring;

  const _Legend({required this.color, required this.label, this.ring = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 12,
          width: 12,
          decoration: BoxDecoration(
            color: ring ? null : color,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.line(color), width: 2),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 15)),
      ],
    );
  }
}
