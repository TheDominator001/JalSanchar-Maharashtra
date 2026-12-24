import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/widgets/jal_sanchar_drawer.dart';
import '../../announcements/data/models/official_update_model.dart';
import '../../announcements/data/repositories/official_update_repository.dart';
import '../../info_directory/data/info_entry.dart';
import '../../info_directory/presentation/info_directory_screen.dart';
import '../../submissions/presentation/video_gallery_screen.dart';
import '../../tankers/presentation/citizen/tanker_support_screen.dart';
import '../../water_schedule/data/models/water_schedule_model.dart';
import '../../water_schedule/data/repositories/water_schedule_repository.dart';
import '../../water_schedule/data/supply_timing.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/settings/app_settings.dart';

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

  /// The current time; tests pass a fixed one.
  final DateTime Function() clock;

  const HomeScreen({
    super.key,
    this.feeds = const FirestoreHomeFeeds(),
    this.clock = DateTime.now,
  });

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
    return tr('home.chooseArea');
  }

  String? get _placeDetail {
    final district = _area['districtName'];
    if (district == null) return null;
    final taluka = _area['talukaName'];
    return taluka == null ? district : '$taluka, $district';
  }

  void _push(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _servicesGrid(),
                  _complaintBanner(),
                  _noticesSection(),
                  _contactsSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The sky is light in both display modes, so the status bar is dark.
      value: SystemUiOverlayStyle.dark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final sceneHeight = (box.maxWidth * 0.8)
                  .clamp(0, 360)
                  .roundToDouble();
              return Stack(
                children: [
                  Container(
                    color: AppTheme.sky,
                    height: sceneHeight + top,
                    alignment: Alignment.bottomCenter,
                    child: SvgPicture.asset(
                      'assets/images/village_scene.svg',
                      width: box.maxWidth,
                      height: sceneHeight,
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true,
                    ),
                  ),
                  // Hides the hairline between the picture and the panel below.
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 2,
                    child: ColoredBox(color: AppTheme.primary),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(6, top + 8, 16, 0),
                    child: _placeBar(),
                  ),
                ],
              );
            },
          ),
          Container(
            color: AppTheme.primary,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _nextSupply(),
                const SizedBox(height: 16),
                FilledButton(
                  style: _bigButton(Colors.white, AppTheme.primary),
                  onPressed: () => context.push('/water-calendar'),
                  child: Text(tr('home.openCalendar')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeBar() {
    return Row(
      children: [
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppTheme.dark),
            tooltip: tx('Menu'),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _placeName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.dark,
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (_placeDetail != null)
                Text(
                  _placeDetail!,
                  style: const TextStyle(color: AppTheme.dark, fontSize: 14),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.dark,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => context.go('/my-area'),
          child: Text(
            _placeDetail == null ? tr('home.selectArea') : tr('home.change'),
          ),
        ),
      ],
    );
  }

  static ButtonStyle _bigButton(Color background, Color foreground) =>
      FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      );

  /// The schedule in force today, if an official has published one.
  WaterScheduleModel? _currentSupply(List<WaterScheduleModel> all) {
    final now = widget.clock();
    final today = DateTime(now.year, now.month, now.day);
    final active = all.where((s) {
      if (s.type != WaterScheduleType.waterSupply) return false;
      if (s.effectiveFrom.isAfter(now)) return false;
      final to = s.effectiveTo;
      return to == null || !to.isBefore(today);
    }).toList()..sort((a, b) => b.effectiveFrom.compareTo(a.effectiveFrom));
    return active.isEmpty ? null : active.first;
  }

  Widget _nextSupply() {
    if (_schedules == null) {
      return _supplyMessage(
        title: _loadingArea ? tx('Loading...') : tr('home.chooseArea'),
        body: tr('home.chooseAreaBody'),
      );
    }

    return StreamBuilder<List<WaterScheduleModel>>(
      stream: _schedules,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _supplyMessage(
            title: tx('Could not load the schedule'),
            body: tx('Pull down to try again.'),
          );
        }
        if (!snapshot.hasData) {
          return _supplyMessage(title: tx('Loading water timing...'));
        }
        final supply = _currentSupply(snapshot.data!);
        if (supply == null) {
          return _supplyMessage(
            title: tr('home.noSchedule'),
            body: tr('home.noScheduleBody'),
          );
        }
        return _supplyDetails(supply);
      },
    );
  }

  Widget _supplyLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppTheme.lime,
    ),
  );

  Widget _supplyMessage({required String title, String body = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _supplyLabel(tr('home.nextSupply')),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        if (body.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 15, color: Colors.white)),
        ],
      ],
    );
  }

  Widget _supplyDetails(WaterScheduleModel supply) {
    final now = widget.clock();
    final next = supply.nextSupply(now);
    final updated = supply.publishedAt ?? supply.updatedAt;
    final onNow = next != null && next.isOnAt(now);
    final frequency = _frequencyText(supply);
    const small = TextStyle(fontSize: 13, color: Color(0xFFDCEBDD));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _supplyLabel(tr(onNow ? 'home.supplyNow' : 'home.nextSupply')),
        const SizedBox(height: 4),
        if (next == null)
          // Timing written in words: shown as the official wrote it.
          Text(
            supply.timings ?? supply.title,
            style: const TextStyle(
              fontSize: 27,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          )
        else
          Wrap(
            spacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _digits(SupplyTiming.clock(next.range.start)),
                style: const TextStyle(
                  fontSize: 76,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_dayText(next.day, now)}\n${_partOfDay(next.range.start)}',
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (frequency != null) _supplyChip(frequency),
            if (next?.range.end case final end?)
              _supplyChip(tr('home.until').replaceFirst('{time}', _time(end))),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          supply.areaDescription ?? supply.title,
          style: const TextStyle(fontSize: 15, color: Colors.white),
        ),
        if (supply.notes != null)
          Text(
            supply.notes!,
            style: const TextStyle(fontSize: 14, color: Colors.white),
          ),
        const SizedBox(height: 8),
        Text('${tr('home.source')}: ${supply.dataSource}', style: small),
        if (updated != null)
          Text('${tr('home.updated')}: ${_dateTime(updated)}', style: small),
      ],
    );
  }

  Widget _supplyChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: AppTheme.lime,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppTheme.dark,
      ),
    ),
  );

  String? _frequencyText(WaterScheduleModel supply) {
    final days = SupplyTiming.parseInterval(supply.frequency);
    return switch (days) {
      null => supply.frequency,
      1 => tr('home.daily'),
      7 => tr('home.weekly'),
      _ => tr('home.everyDays').replaceFirst('{n}', _digits('$days')),
    };
  }

  static String _dayText(DateTime day, DateTime now) {
    if (DateUtils.isSameDay(day, now)) return tr('home.today');
    if (DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day + 1))) {
      return tr('home.tomorrow');
    }
    return _date('EEE, d MMM', day);
  }

  static String _partOfDay(int minutes) => switch (minutes ~/ 60 % 24) {
    < 4 => tr('home.night'),
    < 12 => tr('home.morning'),
    < 16 => tr('home.afternoon'),
    < 20 => tr('home.evening'),
    _ => tr('home.night'),
  };

  static String _date(String pattern, DateTime date) {
    final language = AppSettings.language.value;
    final known = DateFormat.localeExists(language);
    return DateFormat(pattern, known ? language : null).format(date);
  }

  static String _dateTime(DateTime at) {
    final minutes = at.hour * 60 + at.minute;
    return '${_date('d MMM', at)}, ${_time(minutes)}';
  }

  /// "9:00 AM" in English; the other languages name the part of the day.
  static String _time(int minutes) => AppSettings.language.value == 'en'
      ? SupplyTiming.formatTime(minutes)
      : '${_partOfDay(minutes)} ${_digits(SupplyTiming.clock(minutes))}';

  /// Marathi numbers are written in Devanagari, as in the app's dates.
  static String _digits(String text) => AppSettings.language.value != 'mr'
      ? text
      : text.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => String.fromCharCode(0x0966 + int.parse(m[0]!)),
        );

  Widget _servicesGrid() {
    final tiles = [
      _ServiceTile(
        icon: Icons.campaign_outlined,
        label: tr('tile.notices'),
        onTap: () => context.push('/important-notices'),
      ),
      _ServiceTile(
        icon: Icons.water_rounded,
        label: tr('tile.dams'),
        onTap: () => context.push('/nearby-dams'),
      ),
      _ServiceTile(
        icon: Icons.local_shipping_outlined,
        label: tr('tile.tankers'),
        onTap: () => _push(const TankerSupportScreen()),
      ),
      _ServiceTile(
        icon: Icons.report_problem_outlined,
        label: tr('tile.complaint'),
        onTap: () => context.go('/complaints'),
      ),
      _ServiceTile(
        icon: Icons.account_balance_outlined,
        label: tr('tile.schemes'),
        onTap: () => _push(const InfoDirectoryScreen(kind: InfoKind.scheme)),
      ),
      _ServiceTile(
        icon: Icons.support_agent_rounded,
        label: tr('tile.contacts'),
        onTap: () => _push(const InfoDirectoryScreen(kind: InfoKind.contact)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(tr('home.services')),
        for (var i = 0; i < tiles.length; i += 3) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final tile in tiles.skip(i).take(3)) Expanded(child: tile),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        _ServiceTile(
          icon: Icons.play_circle_outline_rounded,
          label: tr('tile.videos'),
          wide: true,
          onTap: () => _push(const VideoGalleryScreen()),
        ),
      ],
    );
  }

  Widget _complaintBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 26),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.terracotta,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('home.problemTitle'),
            style: const TextStyle(
              fontSize: 20,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr('home.problemBody'),
            style: const TextStyle(fontSize: 15, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: FilledButton(
                  style: _bigButton(AppTheme.sun, const Color(0xFF3B1A08)),
                  onPressed: () => context.go('/complaints'),
                  child: Text(tr('home.register')),
                ),
              ),
              Expanded(
                child: FilledButton(
                  style: _bigButton(Colors.white, AppTheme.terracotta),
                  onPressed: () => context.go('/complaints'),
                  child: Text(tr('home.track')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
            _SectionHeading(
              tr('home.latestNotices'),
              trailing: TextButton(
                onPressed: () => context.push('/important-notices'),
                child: Text(tr('home.viewAll')),
              ),
            ),
            if (snapshot.hasError)
              _EmptyLine(tx('Notices could not be loaded.'))
            else if (!snapshot.hasData)
              _EmptyLine(tx('Loading notices...'))
            else if (notices.isEmpty)
              _EmptyLine(tr('home.noNotices'))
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
            _SectionHeading(
              tr('home.emergencyContacts'),
              trailing: TextButton(
                onPressed: () =>
                    _push(const InfoDirectoryScreen(kind: InfoKind.contact)),
                child: Text(tr('home.viewAll')),
              ),
            ),
            if (snapshot.hasError)
              _EmptyLine(tx('Contacts could not be loaded.'))
            else if (!snapshot.hasData)
              _EmptyLine(tx('Loading contacts...'))
            else if (contacts.isEmpty)
              _EmptyLine(
                _scopeId == null
                    ? tx('Choose your area to see local help contacts.')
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

/// Pale green in the light mode, dark green in the black mode.
Color _tileColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF16261B)
    : AppTheme.light;

/// Green for icons and links that stays readable in both modes.
Color _accent(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppTheme.lime
    : AppTheme.primary;

class _SectionHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeading(this.title, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool wide;
  final VoidCallback onTap;

  const _ServiceTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final image = Icon(icon, size: 36, color: _accent(context));
    final text = Text(
      label,
      textAlign: wide ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: wide ? 16 : 14.5,
        height: 1.25,
        fontWeight: FontWeight.w600,
      ),
    );
    return Material(
      color: _tileColor(context),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: wide
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    image,
                    Expanded(child: text),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
                child: Column(spacing: 8, children: [image, text]),
              ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  final OfficialUpdateModel notice;

  const _NoticeTile({required this.notice});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (notice.priority) {
      OfficialUpdatePriority.urgent => (
        AppTheme.terracotta,
        Icons.error_rounded,
      ),
      OfficialUpdatePriority.high => (
        const Color(0xFF8A5A00),
        Icons.warning_rounded,
      ),
      OfficialUpdatePriority.normal => (AppTheme.water, Icons.campaign_rounded),
    };
    final when = notice.publishedAt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 25),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        notice.categoryLabel,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                    if (when != null)
                      Text(
                        _HomeScreenState._date('d MMM', when),
                        style: const TextStyle(fontSize: 13.5),
                      ),
                  ],
                ),
                Text(
                  notice.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.3,
                  ),
                ),
                Text(
                  notice.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _tileColor(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Text(entry.phone!, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: const Icon(Icons.call_rounded),
            label: Text(tx('Call')),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _tileColor(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(text, style: const TextStyle(fontSize: 14.5)),
    );
  }
}
