import 'dart:async';

import '../../../core/l10n/strings.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../announcements/data/models/official_update_model.dart';
import '../../announcements/data/repositories/official_update_repository.dart';

enum NoticePriority { urgent, high, normal }

enum NoticeCategory { all, waterSupply, maintenance, safety, publicAdvisory }

class ImportantNotice {
  final String id;
  final String title;
  final String summary;
  final String details;
  final String area;
  final String publishedLabel;
  final NoticePriority priority;
  final NoticeCategory category;
  final String? source;

  const ImportantNotice({
    required this.id,
    required this.title,
    required this.summary,
    required this.details,
    required this.area,
    required this.publishedLabel,
    required this.priority,
    required this.category,
    this.source,
  });

  static const Map<String, NoticeCategory> _categories = {
    'water_supply': NoticeCategory.waterSupply,
    'maintenance': NoticeCategory.maintenance,
    'safety': NoticeCategory.safety,
    'public_advisory': NoticeCategory.publicAdvisory,
  };

  /// Builds the view from a published Firestore record.
  factory ImportantNotice.fromOfficial(OfficialUpdateModel update) {
    final published = update.publishedAt;
    final message = update.message;
    final region = update.isStatewide
        ? tx('All of Maharashtra')
        : update.scopeId;
    final locality = update.areaDescription;

    return ImportantNotice(
      id: update.id,
      title: update.title,
      summary: message.length <= 140
          ? message
          : '${message.substring(0, 137).trimRight()}...',
      details: message,
      area: locality == null ? region : '$locality, $region',
      publishedLabel: published == null
          ? tx('Published')
          : 'Published ${DateFormat('d MMM yyyy').format(published)}',
      priority: switch (update.priority) {
        OfficialUpdatePriority.urgent => NoticePriority.urgent,
        OfficialUpdatePriority.high => NoticePriority.high,
        OfficialUpdatePriority.normal => NoticePriority.normal,
      },
      category: _categories[update.category] ?? NoticeCategory.publicAdvisory,
      source: update.dataSource,
    );
  }
}

class ImportantNoticesScreen extends StatefulWidget {
  const ImportantNoticesScreen({super.key});

  @override
  State<ImportantNoticesScreen> createState() => _ImportantNoticesScreenState();
}

class _ImportantNoticesScreenState extends State<ImportantNoticesScreen> {
  NoticeCategory selectedCategory = NoticeCategory.all;

  final OfficialUpdateRepository _repository = OfficialUpdateRepository();
  StreamSubscription<List<OfficialUpdateModel>>? _subscription;

  List<ImportantNotice> _notices = const [];
  bool _loading = true;
  Object? _error;
  String? _districtScope;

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

    _districtScope = DistrictScope.fromName(saved['districtName']);

    _subscription = _repository
        .watchPublished(
          kind: OfficialUpdateKind.notice,
          districtScopeId: _districtScope,
        )
        .listen(
          (updates) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = null;
              _notices = updates.map(ImportantNotice.fromOfficial).toList();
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
    if (_loading) return 'Loading official notices...';
    if (_error != null) {
      return 'Notices could not be loaded. Check your connection and try '
          'again.';
    }
    final area = _districtScope == null
        ? tx(
            'state-wide notices only. Save your area in My Area to also see '
            'notices for your district',
          )
        : 'notices for $_districtScope and state-wide';
    return 'Showing official $area.';
  }

  List<ImportantNotice> get _filteredNotices {
    if (selectedCategory == NoticeCategory.all) return _notices;
    return _notices
        .where((notice) => notice.category == selectedCategory)
        .toList();
  }

  String _categoryLabel(NoticeCategory category) {
    switch (category) {
      case NoticeCategory.all:
        return 'All';
      case NoticeCategory.waterSupply:
        return 'Water Supply';
      case NoticeCategory.maintenance:
        return 'Maintenance';
      case NoticeCategory.safety:
        return 'Safety';
      case NoticeCategory.publicAdvisory:
        return 'Public Advisory';
    }
  }

  String _priorityLabel(NoticePriority priority) {
    switch (priority) {
      case NoticePriority.urgent:
        return 'Urgent';
      case NoticePriority.high:
        return 'Important';
      case NoticePriority.normal:
        return 'Update';
    }
  }

  Color _priorityColor(NoticePriority priority) {
    switch (priority) {
      case NoticePriority.urgent:
        return AppTheme.red;
      case NoticePriority.high:
        return AppTheme.orange;
      case NoticePriority.normal:
        return AppTheme.green;
    }
  }

  IconData _categoryIcon(NoticeCategory category) {
    switch (category) {
      case NoticeCategory.all:
        return Icons.notifications_active_outlined;
      case NoticeCategory.waterSupply:
        return Icons.water_drop_outlined;
      case NoticeCategory.maintenance:
        return Icons.build_outlined;
      case NoticeCategory.safety:
        return Icons.health_and_safety_outlined;
      case NoticeCategory.publicAdvisory:
        return Icons.info_outline_rounded;
    }
  }

  void _showNoticeDetails(ImportantNotice notice) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _categoryIcon(notice.category),
                    color: AppTheme.ink(AppTheme.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _categoryLabel(notice.category),
                      style: TextStyle(
                        color: AppTheme.ink(AppTheme.primary),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _PriorityPill(
                    label: _priorityLabel(notice.priority),
                    color: _priorityColor(notice.priority),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                notice.title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(notice.details),
              const SizedBox(height: 18),
              _NoticeMeta(icon: Icons.location_on_outlined, text: notice.area),
              const SizedBox(height: 8),
              _NoticeMeta(
                icon: Icons.calendar_today_outlined,
                text: notice.publishedLabel,
              ),
              if (notice.source != null) ...[
                const SizedBox(height: 8),
                _NoticeMeta(
                  icon: Icons.account_balance_outlined,
                  text: 'Issued by ${notice.source}',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notices = _filteredNotices;

    return Scaffold(
      appBar: AppBar(title: Text(tx('Important Notices'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.fill(Colors.white),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppTheme.line(const Color(0xFFDCE8D8)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_rounded,
                        color: AppTheme.ink(AppTheme.primary),
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        tx('How to read the colours'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink(AppTheme.dark),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  _ColourKey(
                    color: AppTheme.red,
                    icon: Icons.error_rounded,
                    title: tx('Urgent'),
                    text: tx('Supply stopped, burst pipeline or unsafe water.'),
                  ),
                  _ColourKey(
                    color: AppTheme.orange,
                    icon: Icons.notification_important_rounded,
                    title: tx('Important'),
                    text: tx('Advance notice: timing change or planned work.'),
                  ),
                  _ColourKey(
                    color: AppTheme.green,
                    icon: Icons.check_circle_rounded,
                    title: tx('Update'),
                    text: tx('Supply restored or general information.'),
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
              tx('Notice categories'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: NoticeCategory.values.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_categoryLabel(category)),
                      selected: selectedCategory == category,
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
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tx('Current notices'),
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${notices.length} items',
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
            else if (notices.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    _notices.isEmpty
                        ? tx(
                            'No official notices have been published for your '
                            'area yet.',
                          )
                        : 'No notices in this category.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ...notices.map(
              (notice) => _NoticeCard(
                notice: notice,
                categoryLabel: _categoryLabel(notice.category),
                priorityLabel: _priorityLabel(notice.priority),
                priorityColor: _priorityColor(notice.priority),
                onTap: () => _showNoticeDetails(notice),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final ImportantNotice notice;
  final String categoryLabel;
  final String priorityLabel;
  final Color priorityColor;
  final VoidCallback onTap;

  const _NoticeCard({
    required this.notice,
    required this.categoryLabel,
    required this.priorityLabel,
    required this.priorityColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.fill(priorityColor.withValues(alpha: 0.05)),
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: AppTheme.line(priorityColor), width: 5),
        ),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 8)],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      categoryLabel,
                      style: TextStyle(
                        color: AppTheme.ink(priorityColor),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _PriorityPill(label: priorityLabel, color: priorityColor),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                notice.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                notice.summary,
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
                      notice.area,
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

class _PriorityPill extends StatelessWidget {
  final String label;
  final Color color;

  const _PriorityPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.fill(color.withValues(alpha: 0.10)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: AppTheme.ink(color),
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _NoticeMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _NoticeMeta({required this.icon, required this.text});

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

class _ColourKey extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String text;

  const _ColourKey({
    required this.color,
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.fill(color.withValues(alpha: 0.12)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.ink(color), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink(color),
                    ),
                  ),
                  TextSpan(text: text),
                ],
              ),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
