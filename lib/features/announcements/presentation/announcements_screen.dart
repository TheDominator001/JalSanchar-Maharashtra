import 'dart:async';

import '../../../core/l10n/strings.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../data/models/official_update_model.dart';
import '../data/repositories/official_update_repository.dart';

enum AnnouncementCategory { all, supply, interruption, emergency, general }

class WaterAnnouncement {
  final String id;
  final String title;
  final String message;
  final String area;
  final String publishedLabel;
  final String? effectiveLabel;
  final AnnouncementCategory category;
  final bool isImportant;
  final String? source;

  const WaterAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.area,
    required this.publishedLabel,
    this.effectiveLabel,
    required this.category,
    this.isImportant = false,
    this.source,
  });

  /// Builds the view from a published Firestore record.
  factory WaterAnnouncement.fromOfficial(OfficialUpdateModel update) {
    final dateFormat = DateFormat('d MMM yyyy');
    final published = update.publishedAt;
    final from = update.effectiveFrom;
    final to = update.effectiveTo;

    String? effective;
    if (from != null && to != null) {
      effective =
          'Effective ${dateFormat.format(from)} to ${dateFormat.format(to)}';
    } else if (from != null) {
      effective = 'Effective from ${dateFormat.format(from)}';
    } else if (to != null) {
      effective = 'Effective until ${dateFormat.format(to)}';
    }

    final region = update.isStatewide
        ? tx('All of Maharashtra')
        : update.scopeId;
    final locality = update.areaDescription;

    return WaterAnnouncement(
      id: update.id,
      title: update.title,
      message: update.message,
      area: locality == null ? region : '$locality, $region',
      publishedLabel: published == null
          ? tx('Published')
          : 'Published ${dateFormat.format(published)}',
      effectiveLabel: effective,
      category: AnnouncementCategory.values.firstWhere(
        (category) => category.name == update.category,
        orElse: () => AnnouncementCategory.general,
      ),
      isImportant: update.priority != OfficialUpdatePriority.normal,
      source: update.dataSource,
    );
  }
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  AnnouncementCategory selectedCategory = AnnouncementCategory.all;

  final OfficialUpdateRepository _repository = OfficialUpdateRepository();
  StreamSubscription<List<OfficialUpdateModel>>? _subscription;

  List<WaterAnnouncement> _announcements = const [];
  bool _loading = true;
  Object? _error;
  String? _districtScope;
  String? _savedDistrictName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final saved = await SelectedAreaStorage.getSavedArea();
    if (!mounted) return;

    _savedDistrictName = saved['districtName'];
    _districtScope = DistrictScope.fromName(_savedDistrictName);

    _subscription = _repository
        .watchPublished(
          kind: OfficialUpdateKind.announcement,
          districtScopeId: _districtScope,
        )
        .listen(
          (updates) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = null;
              _announcements = updates
                  .map(WaterAnnouncement.fromOfficial)
                  .toList();
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = error;
            });
          },
        );
  }

  String get _statusMessage {
    if (_loading) return 'Loading official announcements...';
    if (_error != null) {
      return 'Announcements could not be loaded. Check your connection and '
          'try again.';
    }
    final area = _districtScope == null
        ? tx(
            'state-wide announcements only. Save your area in My Area to '
            'also see announcements for your district',
          )
        : 'announcements for $_districtScope and state-wide';
    return 'Showing official $area.';
  }

  List<WaterAnnouncement> get _filteredAnnouncements {
    if (selectedCategory == AnnouncementCategory.all) {
      return _announcements;
    }
    return _announcements
        .where((item) => item.category == selectedCategory)
        .toList();
  }

  String _categoryLabel(AnnouncementCategory category) {
    switch (category) {
      case AnnouncementCategory.all:
        return 'All';
      case AnnouncementCategory.supply:
        return 'Supply';
      case AnnouncementCategory.interruption:
        return 'Interruptions';
      case AnnouncementCategory.emergency:
        return 'Emergency';
      case AnnouncementCategory.general:
        return 'General';
    }
  }

  IconData _categoryIcon(AnnouncementCategory category) {
    switch (category) {
      case AnnouncementCategory.all:
        return Icons.list_alt_rounded;
      case AnnouncementCategory.supply:
        return Icons.water_drop_rounded;
      case AnnouncementCategory.interruption:
        return Icons.construction_rounded;
      case AnnouncementCategory.emergency:
        return Icons.warning_amber_rounded;
      case AnnouncementCategory.general:
        return Icons.info_outline_rounded;
    }
  }

  void _showAnnouncementDetails(WaterAnnouncement announcement) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _categoryIcon(announcement.category),
                      color: AppTheme.ink(AppTheme.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _categoryLabel(announcement.category),
                        style: TextStyle(
                          color: AppTheme.ink(AppTheme.primary),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (announcement.isImportant)
                      Chip(
                        label: Text(tx('Important')),
                        avatar: Icon(Icons.priority_high_rounded, size: 16),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  announcement.title,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(announcement.message),
                const SizedBox(height: 18),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  text: announcement.area,
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: Icons.calendar_today_outlined,
                  text: announcement.publishedLabel,
                ),
                if (announcement.effectiveLabel != null) ...[
                  const SizedBox(height: 8),
                  _DetailRow(
                    icon: Icons.schedule_rounded,
                    text: announcement.effectiveLabel!,
                  ),
                ],
                if (announcement.source != null) ...[
                  const SizedBox(height: 8),
                  _DetailRow(
                    icon: Icons.account_balance_outlined,
                    text: 'Issued by ${announcement.source}',
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final announcements = _filteredAnnouncements;

    return Scaffold(
      appBar: AppBar(title: Text(tx('Water Announcements'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.fill(AppTheme.light),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.campaign_rounded,
                    color: AppTheme.ink(AppTheme.primary),
                    size: 34,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx('Water Supply Announcements'),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.ink(AppTheme.dark),
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          tx(
                            'Updates, planned interruptions and important '
                            'water-related information.',
                          ),
                          style: TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.fill(Colors.amber.withValues(alpha: 0.13)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.line(Colors.amber.withValues(alpha: 0.5)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppTheme.ink(Colors.orange),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _statusMessage,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              tx('Filter announcements'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AnnouncementCategory.values.map((category) {
                  final selected = selectedCategory == category;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_categoryLabel(category)),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx('Latest updates'),
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${announcements.length} items',
                  style: TextStyle(
                    color: AppTheme.ink(AppTheme.muted),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (announcements.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    _announcements.isEmpty
                        ? tx(
                            'No official announcements have been published '
                            'for your area yet.',
                          )
                        : 'No announcements in this category.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...announcements.map(
                (announcement) => _AnnouncementCard(
                  announcement: announcement,
                  categoryLabel: _categoryLabel(announcement.category),
                  categoryIcon: _categoryIcon(announcement.category),
                  onTap: () => _showAnnouncementDetails(announcement),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final WaterAnnouncement announcement;
  final String categoryLabel;
  final IconData categoryIcon;
  final VoidCallback onTap;

  const _AnnouncementCard({
    required this.announcement,
    required this.categoryLabel,
    required this.categoryIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    categoryIcon,
                    color: AppTheme.ink(AppTheme.primary),
                    size: 19,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      categoryLabel,
                      style: TextStyle(
                        color: AppTheme.ink(AppTheme.primary),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (announcement.isImportant)
                    Text(
                      tx('IMPORTANT'),
                      style: TextStyle(
                        color: AppTheme.ink(Colors.deepOrange),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                announcement.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                announcement.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.ink(AppTheme.muted),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppTheme.ink(AppTheme.muted),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      announcement.area,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.ink(AppTheme.muted),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: AppTheme.ink(AppTheme.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppTheme.ink(AppTheme.muted)),
        const SizedBox(width: 9),
        Expanded(child: Text(text)),
      ],
    );
  }
}
