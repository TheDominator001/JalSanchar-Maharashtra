import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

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

  const ImportantNotice({
    required this.id,
    required this.title,
    required this.summary,
    required this.details,
    required this.area,
    required this.publishedLabel,
    required this.priority,
    required this.category,
  });
}

class ImportantNoticesScreen extends StatefulWidget {
  const ImportantNoticesScreen({super.key});

  @override
  State<ImportantNoticesScreen> createState() =>
      _ImportantNoticesScreenState();
}

class _ImportantNoticesScreenState extends State<ImportantNoticesScreen> {
  NoticeCategory selectedCategory = NoticeCategory.all;

  // Sample development content only. These are not official public notices.
  static const List<ImportantNotice> _notices = [
    ImportantNotice(
      id: 'notice-sample-001',
      title: 'Water supply interruption advisory',
      summary:
          'Example of a high-priority notice for a planned interruption.',
      details:
          'This is sample content to demonstrate the notice layout. In the '
          'live app, the authorized water authority notice should provide the '
          'affected locations, reason for interruption, start time, expected '
          'restoration time and contact information. No real interruption is '
          'being announced here.',
      area: 'Sample area – Maharashtra',
      publishedLabel: 'Sample development notice',
      priority: NoticePriority.high,
      category: NoticeCategory.waterSupply,
    ),
    ImportantNotice(
      id: 'notice-sample-002',
      title: 'Water infrastructure maintenance',
      summary:
          'Example of a maintenance notice with affected-area information.',
      details:
          'This sample demonstrates how maintenance details will be shown. '
          'Verified notices can include the work description, affected '
          'service areas, planned date and updates from the responsible '
          'authority.',
      area: 'Sample area – Maharashtra',
      publishedLabel: 'Sample development notice',
      priority: NoticePriority.normal,
      category: NoticeCategory.maintenance,
    ),
    ImportantNotice(
      id: 'notice-sample-003',
      title: 'Drinking water safety advisory',
      summary:
          'Example of a public advisory related to drinking water safety.',
      details:
          'This is illustrative content only, not a current health or water '
          'quality warning. Official advisories should identify the issuing '
          'authority, affected area, date, recommended precautions and '
          'verified contact information.',
      area: 'Sample area – Maharashtra',
      publishedLabel: 'Sample development notice',
      priority: NoticePriority.urgent,
      category: NoticeCategory.safety,
    ),
    ImportantNotice(
      id: 'notice-sample-004',
      title: 'Public water conservation message',
      summary:
          'Example of a general public information notice.',
      details:
          'This sample shows where general public advisories will appear. '
          'The production version can display verified conservation '
          'instructions and information published by the relevant authority.',
      area: 'All areas – sample',
      publishedLabel: 'Sample development notice',
      priority: NoticePriority.normal,
      category: NoticeCategory.publicAdvisory,
    ),
  ];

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
        return 'URGENT';
      case NoticePriority.high:
        return 'HIGH PRIORITY';
      case NoticePriority.normal:
        return 'GENERAL';
    }
  }

  Color _priorityColor(NoticePriority priority) {
    switch (priority) {
      case NoticePriority.urgent:
        return Colors.red.shade700;
      case NoticePriority.high:
        return Colors.deepOrange.shade700;
      case NoticePriority.normal:
        return AppTheme.primaryBlue;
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
                    color: AppTheme.primaryBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _categoryLabel(notice.category),
                      style: const TextStyle(
                        color: AppTheme.primaryBlue,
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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Text(notice.details),
              const SizedBox(height: 18),
              _NoticeMeta(
                icon: Icons.location_on_outlined,
                text: notice.area,
              ),
              const SizedBox(height: 8),
              _NoticeMeta(
                icon: Icons.calendar_today_outlined,
                text: notice.publishedLabel,
              ),
              const SizedBox(height: 18),
              const Text(
                'Development sample — not an official government notice.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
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
      appBar: AppBar(
        title: const Text('Important Notices'),
      ),
      body: SafeArea(
        child: ListView(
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
                    Icons.notifications_active_rounded,
                    color: AppTheme.primaryBlue,
                    size: 34,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Important Notices',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.darkBlue,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Priority water-service information and public '
                          'advisories.',
                          style: TextStyle(fontSize: 12),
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
                color: Colors.amber.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.amber.withValues(alpha: 0.5),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: Colors.orange),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'These are sample notices for app development. '
                      'They are not live alerts or official government notices.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Notice categories',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                const Expanded(
                  child: Text(
                    'Current notices',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${notices.length} items',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                  Expanded(
                    child: Text(
                      categoryLabel,
                      style: const TextStyle(
                        color: AppTheme.primaryBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _PriorityPill(
                    label: priorityLabel,
                    color: priorityColor,
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                notice.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                notice.summary,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      notice.area,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: Colors.black54,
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

  const _PriorityPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _NoticeMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _NoticeMeta({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: Colors.black54),
        const SizedBox(width: 9),
        Expanded(child: Text(text)),
      ],
    );
  }
}
