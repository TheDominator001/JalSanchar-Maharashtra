import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

enum AnnouncementCategory {
  all,
  supply,
  interruption,
  emergency,
  general,
}

class WaterAnnouncement {
  final String id;
  final String title;
  final String message;
  final String area;
  final String publishedLabel;
  final String? effectiveLabel;
  final AnnouncementCategory category;
  final bool isImportant;

  const WaterAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.area,
    required this.publishedLabel,
    this.effectiveLabel,
    required this.category,
    this.isImportant = false,
  });
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  AnnouncementCategory selectedCategory = AnnouncementCategory.all;

  // Sample content for interface development only. These are not official notices.
  static const List<WaterAnnouncement> _sampleAnnouncements = [
    WaterAnnouncement(
      id: 'sample-001',
      title: 'Scheduled water supply maintenance',
      message:
          'This is sample development content. A local water authority may '
          'publish maintenance details, affected areas and expected restoration '
          'time here after the information source is connected and verified.',
      area: 'Sample area – Maharashtra',
      publishedLabel: 'Sample notice',
      effectiveLabel: 'Schedule to be confirmed',
      category: AnnouncementCategory.interruption,
      isImportant: true,
    ),
    WaterAnnouncement(
      id: 'sample-002',
      title: 'Water conservation advisory',
      message:
          'Use water carefully, repair leaking taps and avoid unnecessary '
          'wastage. This sample advisory demonstrates how general public '
          'information will appear in Jal Sanchar.',
      area: 'All areas – sample',
      publishedLabel: 'Sample notice',
      category: AnnouncementCategory.general,
    ),
    WaterAnnouncement(
      id: 'sample-003',
      title: 'Water supply information',
      message:
          'Area-specific supply updates will be displayed here when verified '
          'schedules and announcements are connected. No live supply status '
          'is being reported in this development version.',
      area: 'Selected area – sample',
      publishedLabel: 'Sample notice',
      effectiveLabel: 'No live schedule connected',
      category: AnnouncementCategory.supply,
    ),
  ];

  List<WaterAnnouncement> get _filteredAnnouncements {
    if (selectedCategory == AnnouncementCategory.all) {
      return _sampleAnnouncements;
    }
    return _sampleAnnouncements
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
                      color: AppTheme.primaryBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _categoryLabel(announcement.category),
                        style: const TextStyle(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (announcement.isImportant)
                      const Chip(
                        label: Text('Important'),
                        avatar: Icon(Icons.priority_high_rounded, size: 16),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  announcement.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final announcements = _filteredAnnouncements;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Announcements'),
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
                    Icons.campaign_rounded,
                    color: AppTheme.primaryBlue,
                    size: 34,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Water Supply Announcements',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.darkBlue,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Updates, planned interruptions and important '
                          'water-related information.',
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
                      'Sample announcements are shown for development. '
                      'They are not live or official water-supply updates.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Filter announcements',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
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
                const Expanded(
                  child: Text(
                    'Latest updates',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${announcements.length} items',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (announcements.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text('No announcements in this category.'),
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
                  Icon(categoryIcon, color: AppTheme.primaryBlue, size: 19),
                  const SizedBox(width: 7),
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
                  if (announcement.isImportant)
                    const Text(
                      'IMPORTANT',
                      style: TextStyle(
                        color: Colors.deepOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                announcement.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                announcement.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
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
                      announcement.area,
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

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({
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
