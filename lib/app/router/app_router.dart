import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/welcome/presentation/welcome_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/my_area/presentation/my_area_screen.dart';
import '../../features/announcements/presentation/announcements_screen.dart';
import '../../features/water_calendar/presentation/water_calendar_screen.dart';
import '../../features/important_notices/presentation/important_notices_screen.dart';
import '../../features/nearby_dams/presentation/nearby_dams_screen.dart';
import '../../features/dams/presentation/screens/dam_details_screen.dart';
import '../../features/admin/presentation/screens/admin_login_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),

    GoRoute(
      path: '/admin-login',
      builder: (context, state) => const AdminLoginScreen(),
    ),

    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainNavigation(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/announcements',
              builder: (context, state) => const AnnouncementsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/reports',
              builder: (context, state) => const FeaturePlaceholderScreen(
                title: 'Reports',
                subtitle: 'Water supply reports and statistics',
                icon: Icons.bar_chart_rounded,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-area',
              builder: (context, state) => const MyAreaScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/complaints',
              builder: (context, state) => const FeaturePlaceholderScreen(
                title: 'Complaints',
                subtitle: 'Register and track water-related complaints',
                icon: Icons.report_problem_rounded,
              ),
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: '/water-calendar',
      builder: (context, state) => const WaterCalendarScreen(),
    ),

    GoRoute(
      path: '/important-notices',
      builder: (context, state) => const ImportantNoticesScreen(),
    ),

    GoRoute(
      path: '/nearby-dams',
      builder: (context, state) => const NearbyDamsScreen(),
    ),

    GoRoute(
      path: '/dam-details/:damId',
      builder: (context, state) {
        final damId = Uri.decodeComponent(state.pathParameters['damId']!);

        return DamDetailsScreen(damId: damId);
      },
    ),
  ],
);

class MainNavigation extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainNavigation({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: 'Updates',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on_rounded),
            label: 'My Area',
          ),
          NavigationDestination(
            icon: Icon(Icons.report_problem_outlined),
            selectedIcon: Icon(Icons.report_problem_rounded),
            label: 'Complaints',
          ),
        ],
      ),
    );
  }
}

class FeaturePlaceholderScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const FeaturePlaceholderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: const Color(0xFF0877C9)),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
