
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/services/selected_area_storage.dart';
import '../../../shared/widgets/jal_sanchar_drawer.dart';
import '../../info_directory/data/info_entry.dart';
import '../../info_directory/presentation/info_directory_screen.dart';
import '../../submissions/presentation/citizen_submissions_screen.dart';
import '../../tankers/presentation/citizen/tanker_support_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, String?> selectedArea = {};
  bool loadingArea = true;

  @override
  void initState() {
    super.initState();
    _loadSelectedArea();
  }

  Future<void> _loadSelectedArea() async {
    try {
      final area = await SelectedAreaStorage.getSavedArea();

      if (!mounted) return;

      setState(() {
        selectedArea = area;
        loadingArea = false;
      });
    } catch (error) {
      debugPrint('Home selected area error: $error');

      if (!mounted) return;

      setState(() {
        loadingArea = false;
      });
    }
  }

  String get areaDescription {
    if (loadingArea) {
      return 'Loading your saved area...';
    }

    final type = selectedArea['type'];

    if (type == 'Rural') {
      final district = selectedArea['districtName'];
      final taluka = selectedArea['talukaName'];
      final village = selectedArea['villageName'];

      if (district != null && taluka != null && village != null) {
        return '$district → $taluka → $village';
      }
    }

    if (type == 'Urban') {
      final district = selectedArea['districtName'];
      final urbanBody = selectedArea['urbanBodyName'];

      if (district != null && urbanBody != null) {
        return '$urbanBody, $district';
      }

      if (urbanBody != null) {
        return urbanBody;
      }
    }

    return 'Select your area to see local water information';
  }

  String? get areaTypeLabel {
    final type = selectedArea['type'];

    if (type == 'Rural') return 'Rural Area';
    if (type == 'Urban') return 'Urban Area';

    return null;
  }

  Future<void> _openMyArea() async {
    context.go('/my-area');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const JalSancharDrawer(),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jal Sanchar',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
                Text(
                  'MAHARASHTRA',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'Notifications',
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: RefreshIndicator(
              onRefresh: _loadSelectedArea,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Welcome to Jal Sanchar',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Water supply information and services, '
                    'all in one place.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Selected area card
                  InkWell(
                    onTap: _openMyArea,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.lightBlue,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.primaryBlue,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Your Selected Area',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  areaDescription,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                if (areaTypeLabel != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Text(
                                      areaTypeLabel!,
                                      style: const TextStyle(
                                        color: AppTheme.darkBlue,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Water Supply Status',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            height: 52,
                            width: 52,
                            decoration: BoxDecoration(
                              color: AppTheme.lightBlue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.water_drop_rounded,
                              color: AppTheme.primaryBlue,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Supply information',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Water supply schedules and updates '
                                  'for your selected area will appear here.',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Quick Services',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.45,
                    children: [
                      _ServiceCard(
                        icon: Icons.calendar_month_rounded,
                        title: 'Water Calendar',
                        onTap: () => context.push('/water-calendar'),
                      ),
                      _ServiceCard(
                        icon: Icons.campaign_rounded,
                        title: 'Important Notices',
                        onTap: () => context.push('/important-notices'),
                      ),

                      // Nearby Dams navigation fixed
                      _ServiceCard(
                        icon: Icons.water_rounded,
                        title: 'Nearby Dams',
                        onTap: () => context.push('/nearby-dams'),
                      ),

                      const _ServiceCard(
                        icon: Icons.science_rounded,
                        title: 'Water Quality',
                      ),
                      _ServiceCard(
                        icon: Icons.local_shipping_rounded,
                        title: 'Tanker Support',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const TankerSupportScreen(),
                          ),
                        ),
                      ),
                      _ServiceCard(
                        icon: Icons.rate_review_rounded,
                        title: 'Share and Feedback',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CitizenSubmissionsScreen(),
                          ),
                        ),
                      ),
                      _ServiceCard(
                        icon: Icons.account_balance_rounded,
                        title: 'Government Schemes',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const InfoDirectoryScreen(
                              kind: InfoKind.scheme,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.darkBlue,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Every Drop Matters',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Save water today for a better tomorrow.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const _ServiceCard({
    required this.icon,
    required this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 30,
                color: AppTheme.primaryBlue,
              ),
              const SizedBox(height: 9),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
