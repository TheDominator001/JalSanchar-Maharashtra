import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/supply_log_storage.dart';
import '../../../shared/widgets/jal_ui.dart';
import '../../announcements/data/models/official_update_model.dart';
import '../../complaints/data/complaint_repository.dart';
import '../../home/presentation/home_screen.dart';
import '../../info_directory/data/info_entry.dart';
import '../../water_calendar/presentation/water_calendar_screen.dart';
import '../../water_schedule/data/models/water_schedule_model.dart';
import '../../water_schedule/data/supply_timing.dart';
import 'my_area_screen.dart';
import '../../../core/l10n/strings.dart';

/// Feeds for My Village: the home feeds plus the citizen's own complaints.
class VillageFeeds extends FirestoreHomeFeeds {
  const VillageFeeds();

  /// The signed-in citizen's complaints, or null when not signed in.
  Stream<List<Complaint>>? myComplaints() {
    final user = FirebaseAuth.instance.currentUser;
    return user == null ? null : ComplaintRepository().watchMine(user.uid);
  }
}

/// The "My Area" tab: a summary of the citizen's village or city, its
/// water status today, disruptions, their own complaints from there and
/// help contacts. Without a saved area it shows the area picker.
class MyVillageScreen extends StatefulWidget {
  final VillageFeeds feeds;

  const MyVillageScreen({super.key, this.feeds = const VillageFeeds()});

  @override
  State<MyVillageScreen> createState() => _MyVillageScreenState();
}

class _MyVillageScreenState extends State<MyVillageScreen> {
  Map<String, String?>? _area;
  Map<String, SupplyMark> _log = {};
  Stream<List<WaterScheduleModel>>? _schedules;
  Stream<List<OfficialUpdateModel>>? _notices;
  Stream<List<InfoEntry>>? _contacts;
  Stream<List<Complaint>>? _complaints;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final area = await widget.feeds.savedArea();
    final log = await SupplyLogStorage.load();
    final scopeId = DistrictScope.fromName(area['districtName']);
    if (!mounted) return;
    setState(() {
      _area = area;
      _log = log;
      _schedules = scopeId == null ? null : widget.feeds.schedules(scopeId);
      // Used by two sections, so it must allow more than one listener.
      _notices = scopeId == null
          ? null
          : widget.feeds.notices(scopeId).asBroadcastStream();
      _contacts = scopeId == null ? null : widget.feeds.contacts(scopeId);
      _complaints = widget.feeds.myComplaints();
    });
  }

  bool get _urban => _area?['type'] == 'Urban';

  bool get _hasArea =>
      _area != null &&
      (_area!['villageName'] != null || _area!['urbanBodyName'] != null);

  Future<void> _change() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) =>
            MyAreaScreen(onSaved: () => Navigator.of(routeContext).pop()),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_area == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_hasArea) return MyAreaScreen(onSaved: _load);

    return Scaffold(
      body: StatusBarStrip(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _disruptions(),
                    _complaintSection(),
                    _contactSection(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final a = _area!;
    final name = _urban ? a['urbanBodyName']! : a['villageName']!;
    final rows = <(IconData, String, String?)>[
      (Icons.map_outlined, 'District', a['districtName']),
      if (!_urban) (Icons.account_tree_outlined, 'Taluka', a['talukaName']),
      if (!_urban)
        (
          Icons.account_balance_outlined,
          'Gram Panchayat',
          a['gramPanchayatName'],
        ),
      if (_urban) (Icons.grid_view_rounded, 'Ward', a['wardName']),
    ];
    return CurvedHeader(
      bottomPadding: 16,
      overlap: 64,
      footer: _statusCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(_urban ? 'village.myCity' : 'village.myVillage'),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: AppTheme.fill(
                    Colors.white.withValues(alpha: 0.15),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _change,
                icon: const Icon(Icons.edit_location_alt_rounded, size: 18),
                label: Text(tx('Change')),
              ),
            ],
          ),
          Text(
            name.split(' - ').first,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final (icon, label, value) in rows)
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      '${tx(label)}: ',
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _statusCard() {
    return StreamBuilder<List<WaterScheduleModel>>(
      stream: _schedules,
      builder: (context, scheduleSnap) => StreamBuilder<List<OfficialUpdateModel>>(
        stream: _notices,
        builder: (context, noticeSnap) {
          final today = dayInfo(
            DateTime.now(),
            scheduleSnap.data ?? const [],
            noticeSnap.data ?? const [],
            _log,
          );
          final upcoming = (scheduleSnap.data ?? const <WaterScheduleModel>[])
              .where((s) => s.type == WaterScheduleType.waterSupply)
              .map((s) => s.nextSupply(DateTime.now()))
              .nonNulls
              .sortedByStart
              .firstOrNull;
          final urgent = today.problems.any(
            (n) => n.priority == OfficialUpdatePriority.urgent,
          );
          final (color, icon, title, body) = urgent
              ? (
                  AppTheme.red,
                  Icons.error_rounded,
                  'Supply disruption today',
                  today.problems.first.title,
                )
              : today.supply.isNotEmpty
              ? (
                  AppTheme.green,
                  Icons.water_drop_rounded,
                  'Supply scheduled today',
                  today.supply.first.timings ?? today.supply.first.title,
                )
              : upcoming != null
              ? (
                  AppTheme.water,
                  Icons.event_rounded,
                  tx('No supply scheduled today'),
                  '${tx('Next supply')}: '
                      '${DateFormat('EEE, d MMM').format(upcoming.day)}, '
                      '${SupplyTiming.formatTime(upcoming.range.start)}',
                )
              : (
                  AppTheme.water,
                  Icons.info_rounded,
                  'No schedule published for today',
                  'Your water office has not published one in the app.',
                );
          final monthKey =
              '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
          final came = _log.entries
              .where((e) => e.key.startsWith(monthKey))
              .where((e) => e.value == SupplyMark.came)
              .length;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.fill(Colors.white),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A17351F),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.fill(
                        color.withValues(alpha: 0.12),
                      ),
                      child: Icon(icon, color: AppTheme.ink(color)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink(color),
                            ),
                          ),
                          Text(body, style: const TextStyle(fontSize: 15)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      color: AppTheme.ink(AppTheme.primary),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${tx('Days you marked water this month')}: $came',
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/water-calendar'),
                      child: Text(tx('Calendar')),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _disruptions() {
    return StreamBuilder<List<OfficialUpdateModel>>(
      stream: _notices,
      builder: (context, snapshot) {
        final now = DateTime.now();
        final all = snapshot.data ?? const <OfficialUpdateModel>[];
        final dated = dayInfo(now, const [], all, const {}).problems;
        // Undated urgent or important notices from the last 3 days count
        // as current too.
        final recent = all.where(
          (n) =>
              n.effectiveFrom == null &&
              n.effectiveTo == null &&
              n.priority != OfficialUpdatePriority.normal &&
              n.publishedAt != null &&
              now.difference(n.publishedAt!).inDays < 3,
        );
        final active = [...dated, ...recent];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              tr('village.disruptions'),
              icon: Icons.water_damage_rounded,
              color: AppTheme.red,
            ),
            if (active.isEmpty)
              _emptyCard(
                Icons.check_circle_rounded,
                AppTheme.green,
                snapshot.hasData
                    ? tx('No disruption notices for your district today.')
                    : 'Loading...',
              )
            else
              for (final n in active)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.fill(Colors.white),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.line(
                        noticeColor(n.priority).withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.report_rounded,
                        color: AppTheme.ink(noticeColor(n.priority)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              n.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(
                        n.priority.label,
                        color: noticeColor(n.priority),
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }

  bool _fromHere(Complaint c) {
    final a = _area!;
    return _urban
        ? c.urbanBodyCode != null && c.urbanBodyCode == a['urbanBodyCode']
        : c.villageCode != null && c.villageCode == a['villageCode'];
  }

  Widget _complaintSection() {
    Widget counts(int total, int pending, int resolved) {
      Widget row(String label, int value, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.fill(Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.line(color.withValues(alpha: 0.45)),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.circle, size: 12, color: AppTheme.ink(color)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label, style: TextStyle(color: AppTheme.ink(color))),
            ),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink(color),
              ),
            ),
          ],
        ),
      );
      return Column(
        children: [
          row(tx('My complaints from here'), total, AppTheme.water),
          row(tx('Pending'), pending, AppTheme.orange),
          row(tx('Resolved'), resolved, AppTheme.green),
        ],
      );
    }

    final register = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.fill(AppTheme.terracotta),
      ),
      onPressed: () => context.go('/complaints'),
      icon: const Icon(Icons.edit_note_rounded),
      label: Text(tx('Register a complaint')),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          tr('village.complaints'),
          icon: Icons.assignment_rounded,
          color: AppTheme.orange,
        ),
        if (_complaints == null) ...[
          _emptyCard(
            Icons.lock_outline_rounded,
            AppTheme.primary,
            'Sign in with your mobile number on the Complaint tab to see '
            'your complaints from here.',
          ),
          const SizedBox(height: 10),
          register,
        ] else
          StreamBuilder<List<Complaint>>(
            stream: _complaints,
            builder: (context, snapshot) {
              final mine = (snapshot.data ?? const <Complaint>[])
                  .where(_fromHere)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  counts(
                    mine.length,
                    mine.where((c) => c.status.isOpen).length,
                    mine
                        .where((c) => c.status == ComplaintStatus.resolved)
                        .length,
                  ),
                  const SizedBox(height: 4),
                  register,
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _contactSection() {
    return StreamBuilder<List<InfoEntry>>(
      stream: _contacts,
      builder: (context, snapshot) {
        final contacts = (snapshot.data ?? const <InfoEntry>[])
            .where((c) => c.phone != null)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              tr('village.contacts'),
              icon: Icons.support_agent_rounded,
              color: AppTheme.teal,
            ),
            if (contacts.isEmpty)
              _emptyCard(
                Icons.contact_phone_outlined,
                AppTheme.teal,
                snapshot.hasData
                    ? tx('No contacts published for your district yet.')
                    : 'Loading...',
              ),
            for (final c in contacts)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                decoration: BoxDecoration(
                  color: AppTheme.fill(Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.line(AppTheme.teal.withValues(alpha: 0.4)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx('Office'),
                            style: TextStyle(
                              fontSize: 15,
                              color: AppTheme.ink(AppTheme.muted),
                            ),
                          ),
                          Text(
                            c.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink(AppTheme.dark),
                            ),
                          ),
                          if (c.description.isNotEmpty)
                            Text(
                              c.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15),
                            ),
                          Text(
                            c.phone!,
                            style: TextStyle(
                              color: AppTheme.ink(AppTheme.primary),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.fill(AppTheme.green),
                      ),
                      tooltip: tx('Call'),
                      icon: const Icon(Icons.call_rounded, color: Colors.white),
                      onPressed: () =>
                          launchUrl(Uri(scheme: 'tel', path: c.phone)),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _emptyCard(IconData icon, Color color, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line(const Color(0xFFDCE8D8))),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.ink(color)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.ink(AppTheme.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
