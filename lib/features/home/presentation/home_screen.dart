import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/widgets/jal_sanchar_drawer.dart';
import '../../../shared/widgets/jal_ui.dart';
import '../../announcements/data/models/official_update_model.dart';
import '../../announcements/data/repositories/official_update_repository.dart';
import '../../info_directory/data/info_entry.dart';
import '../../info_directory/presentation/info_directory_screen.dart';
import '../../submissions/presentation/citizen_submissions_screen.dart';
import '../../tankers/presentation/citizen/tanker_support_screen.dart';
import '../../water_schedule/data/models/water_schedule_model.dart';
import '../../water_schedule/data/repositories/water_schedule_repository.dart';

/// Where the home screen gets its live information. The default reads the
/// published records from Firestore; tests pass their own.
abstract class HomeFeeds {
  Future<Map<String, String?>> savedArea();
  Stream<List<WaterScheduleModel>> schedules(String scopeId);
  Stream<List<OfficialUpdateModel>> notices(String? scopeId);
  Stream<List<InfoEntry>> contacts(String? scopeId);
}

class FirestoreHomeFeeds implements HomeFeeds {
  const FirestoreHomeFeeds();

  @override
  Future<Map<String, String?>> savedArea() =>
      SelectedAreaStorage.getSavedArea();

  @override
  Stream<List<WaterScheduleModel>> schedules(String scopeId) =>
      WaterScheduleRepository().watchPublished(scopeId);

  @override
  Stream<List<OfficialUpdateModel>> notices(String? scopeId) =>
      OfficialUpdateRepository().watchPublished(
        kind: OfficialUpdateKind.notice,
        districtScopeId: scopeId,
      );

  @override
  Stream<List<InfoEntry>> contacts(String? scopeId) =>
      InfoDirectoryRepository().watchPublished(InfoKind.contact, scopeId);
}

class HomeScreen extends StatefulWidget {
  final HomeFeeds feeds;

  const HomeScreen({super.key, this.feeds = const FirestoreHomeFeeds()});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, String?> _area = {};
  bool _loadingArea = true;
  String? _scopeId;
  Stream<List<WaterScheduleModel>>? _schedules;
  late Stream<List<OfficialUpdateModel>> _notices;
  late Stream<List<InfoEntry>> _contacts;

  @override
  void initState() {
    super.initState();
    _notices = widget.feeds.notices(null);
    _contacts = widget.feeds.contacts(null);
    _loadArea();
  }

  Future<void> _loadArea() async {
    Map<String, String?> area = {};
    try {
      area = await widget.feeds.savedArea();
    } catch (error) {
      debugPrint('Home selected area error: $error');
    }
    if (!mounted) return;

    final scopeId = DistrictScope.fromName(area['districtName']);
    setState(() {
      _area = area;
      _loadingArea = false;
      _scopeId = scopeId;
      _schedules = scopeId == null ? null : widget.feeds.schedules(scopeId);
      _notices = widget.feeds.notices(scopeId);
      _contacts = widget.feeds.contacts(scopeId);
    });
  }

  String get _placeName {
    if (_loadingArea) return 'Loading your area...';
    if (_area['type'] == 'Rural' && _area['villageName'] != null) {
      return _area['villageName']!;
    }
    if (_area['type'] == 'Urban' && _area['urbanBodyName'] != null) {
      final ward = _area['wardName'];
      return ward == null
          ? _area['urbanBodyName']!
          : '${_area['urbanBodyName']}, $ward';
    }
    return 'Choose your area';
  }

  String? get _placeDetail {
    final district = _area['districtName'];
    if (district == null) return null;
    final taluka = _area['talukaName'];
    return taluka == null ? district : '$taluka, $district';
  }

  void _push(Widget screen) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => screen),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const JalSancharDrawer(),
      body: RefreshIndicator(
        onRefresh: _loadArea,
        child: ListView(
          padding: EdgeInsets.zero,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _header(),
            Transform.translate(
              offset: const Offset(0, -26),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _nextSupplyCard(),
                    _servicesGrid(),
                    _complaintBanner(),
                    _noticesSection(),
                    _contactsSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return CurvedHeader(
      bottomPadding: 44,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                  tooltip: 'Menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jal Sanchar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'जल संचार · Maharashtra',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: AppTheme.primaryBlue,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => context.go('/my-area'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _placeName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        if (_placeDetail != null)
                          Text(
                            _placeDetail!,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Text(
                    'Change',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The schedule in force today, if an official has published one.
  WaterScheduleModel? _currentSupply(List<WaterScheduleModel> all) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final active = all.where((s) {
      if (s.type != WaterScheduleType.waterSupply) return false;
      if (s.effectiveFrom.isAfter(now)) return false;
      final to = s.effectiveTo;
      return to == null || !to.isBefore(today);
    }).toList()
      ..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    return active.isEmpty ? null : active.first;
  }

  Widget _nextSupplyCard() {
    if (_schedules == null) {
      return _supplyShell(
        icon: Icons.add_location_alt_rounded,
        title: _loadingArea ? 'Loading...' : 'Choose your area',
        body: 'Select your village or city to see its water supply timing.',
        action: _loadingArea
            ? null
            : TextButton(
                onPressed: () => context.go('/my-area'),
                child: const Text('Select area'),
              ),
      );
    }

    return StreamBuilder<List<WaterScheduleModel>>(
      stream: _schedules,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _supplyShell(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load the schedule',
            body: 'Pull down to try again.',
          );
        }
        if (!snapshot.hasData) {
          return _supplyShell(
            icon: Icons.schedule_rounded,
            title: 'Loading water timing...',
            body: '',
          );
        }
        final supply = _currentSupply(snapshot.data!);
        if (supply == null) {
          return _supplyShell(
            icon: Icons.info_outline_rounded,
            title: 'No supply timing published yet',
            body: 'Your local water office has not published a schedule '
                'for this area in the app yet.',
            action: TextButton(
              onPressed: () => context.push('/water-calendar'),
              child: const Text('Open water calendar'),
            ),
          );
        }
        return _supplyCard(supply);
      },
    );
  }

  Widget _supplyShell({
    required IconData icon,
    required String title,
    required String body,
    Widget? action,
  }) {
    return _whiteCard(
      Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: const BoxDecoration(
              color: AppTheme.lightBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.primaryBlue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NEXT WATER SUPPLY',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (body.isNotEmpty)
                  Text(
                    body,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                if (action != null)
                  Align(alignment: Alignment.centerLeft, child: action),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _supplyCard(WaterScheduleModel supply) {
    final updated = supply.publishedAt ?? supply.updatedAt;
    return _whiteCard(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.water_drop_rounded, color: AppTheme.teal, size: 18),
              SizedBox(width: 6),
              Text(
                'NEXT WATER SUPPLY',
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            supply.timings ?? supply.title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkBlue,
              height: 1.15,
            ),
          ),
          if (supply.frequency != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: StatusChip(supply.frequency!, color: AppTheme.teal),
            ),
          const SizedBox(height: 8),
          Text(
            supply.areaDescription ?? supply.title,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
          if (supply.notes != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                supply.notes!,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    'Source: ${supply.dataSource}',
                    if (updated != null)
                      'Updated ${DateFormat('d MMM, h:mm a').format(updated)}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/water-calendar'),
                child: const Text('Calendar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _whiteCard(Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A123F7A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _servicesGrid() {
    final tiles = [
      IconTile(
        icon: Icons.calendar_month_rounded,
        label: 'Water Calendar',
        color: AppTheme.primaryBlue,
        onTap: () => context.push('/water-calendar'),
      ),
      IconTile(
        icon: Icons.campaign_rounded,
        label: 'Notices',
        color: AppTheme.orange,
        onTap: () => context.push('/important-notices'),
      ),
      IconTile(
        icon: Icons.water_rounded,
        label: 'Dam Levels',
        color: AppTheme.teal,
        onTap: () => context.push('/nearby-dams'),
      ),
      IconTile(
        icon: Icons.local_shipping_rounded,
        label: 'Water Tankers',
        color: AppTheme.purple,
        onTap: () => _push(const TankerSupportScreen()),
      ),
      IconTile(
        icon: Icons.report_problem_rounded,
        label: 'Complaint',
        color: AppTheme.red,
        onTap: () => context.go('/complaints'),
      ),
      IconTile(
        icon: Icons.account_balance_rounded,
        label: 'Schemes',
        color: AppTheme.green,
        onTap: () => _push(const InfoDirectoryScreen(kind: InfoKind.scheme)),
      ),
      IconTile(
        icon: Icons.support_agent_rounded,
        label: 'Help Contacts',
        color: AppTheme.pink,
        onTap: () => _push(const InfoDirectoryScreen(kind: InfoKind.contact)),
      ),
      IconTile(
        icon: Icons.video_library_rounded,
        label: 'Videos & Feedback',
        color: AppTheme.brown,
        onTap: () => _push(const CitizenSubmissionsScreen()),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Services', icon: Icons.apps_rounded),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childAspectRatio: 0.78,
          children: tiles,
        ),
      ],
    );
  }

  Widget _complaintBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E3), Color(0xFFFFE2BF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF6C98E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Water problem in your area?',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brown,
                  ),
                ),
              ),
              Icon(Icons.plumbing_rounded, color: AppTheme.orange, size: 34),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'No water, low pressure, leaking pipeline or dirty water? '
            'Tell your local water office.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF6B4A2B)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.brown,
                  ),
                  onPressed: () => context.go('/complaints'),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('Register'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.brown,
                    side: const BorderSide(color: AppTheme.brown),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => context.go('/complaints'),
                  icon: const Icon(Icons.track_changes_rounded),
                  label: const Text('Track'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Color noticeColor(OfficialUpdatePriority priority) {
    switch (priority) {
      case OfficialUpdatePriority.urgent:
        return AppTheme.red;
      case OfficialUpdatePriority.high:
        return AppTheme.orange;
      case OfficialUpdatePriority.normal:
        return AppTheme.green;
    }
  }

  Widget _noticesSection() {
    return StreamBuilder<List<OfficialUpdateModel>>(
      stream: _notices,
      builder: (context, snapshot) {
        final notices = (snapshot.data ?? const <OfficialUpdateModel>[])
            .take(3)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              'Latest Notices',
              icon: Icons.campaign_rounded,
              color: AppTheme.orange,
              trailing: TextButton(
                onPressed: () => context.push('/important-notices'),
                child: const Text('View all'),
              ),
            ),
            if (snapshot.hasError)
              const _EmptyLine('Notices could not be loaded.')
            else if (!snapshot.hasData)
              const _EmptyLine('Loading notices...')
            else if (notices.isEmpty)
              const _EmptyLine('No notices for your area right now.')
            else
              for (final notice in notices) _NoticeTile(notice: notice),
          ],
        );
      },
    );
  }

  Widget _contactsSection() {
    return StreamBuilder<List<InfoEntry>>(
      stream: _contacts,
      builder: (context, snapshot) {
        final contacts = (snapshot.data ?? const <InfoEntry>[])
            .where((c) => c.phone != null)
            .take(4)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              'Emergency Contacts',
              icon: Icons.phone_in_talk_rounded,
              color: AppTheme.red,
              trailing: TextButton(
                onPressed: () =>
                    _push(const InfoDirectoryScreen(kind: InfoKind.contact)),
                child: const Text('View all'),
              ),
            ),
            if (snapshot.hasError)
              const _EmptyLine('Contacts could not be loaded.')
            else if (!snapshot.hasData)
              const _EmptyLine('Loading contacts...')
            else if (contacts.isEmpty)
              _EmptyLine(
                _scopeId == null
                    ? 'Choose your area to see local help contacts.'
                    : 'No help contacts published for your district yet.',
              )
            else
              for (final contact in contacts) _ContactTile(entry: contact),
          ],
        );
      },
    );
  }
}

class _NoticeTile extends StatelessWidget {
  final OfficialUpdateModel notice;

  const _NoticeTile({required this.notice});

  @override
  Widget build(BuildContext context) {
    final color = _HomeScreenState.noticeColor(notice.priority);
    final when = notice.publishedAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 5)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 8),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                notice.category.isEmpty ? notice.priority.label : notice.category,
                color: color,
              ),
              const Spacer(),
              if (when != null)
                Text(
                  DateFormat('d MMM').format(when),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            notice.title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            notice.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final InfoEntry entry;

  const _ContactTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EAF3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  entry.phone!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: AppTheme.green),
            tooltip: 'Call',
            icon: const Icon(Icons.call_rounded, color: Colors.white),
            onPressed: () => launchUrl(Uri(scheme: 'tel', path: entry.phone)),
          ),
        ],
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  final String text;

  const _EmptyLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EAF3)),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, color: Colors.black54),
      ),
    );
  }
}
