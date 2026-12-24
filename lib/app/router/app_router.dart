import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/start/start_screen.dart';
import '../../features/welcome/presentation/welcome_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/my_area/presentation/my_village_screen.dart';
import '../../features/announcements/presentation/announcements_screen.dart';
import '../../features/water_calendar/presentation/water_calendar_screen.dart';
import '../../features/important_notices/presentation/important_notices_screen.dart';
import '../../features/nearby_dams/presentation/nearby_dams_screen.dart';
import '../../features/dams/presentation/screens/dam_details_screen.dart';
import '../../features/admin/presentation/screens/admin_login_screen.dart';
import '../../features/complaints/presentation/citizen_complaints_screen.dart';
import '../../core/l10n/strings.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/start',
  routes: [
    GoRoute(path: '/start', builder: (context, state) => const StartScreen()),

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
              path: '/my-area',
              builder: (context, state) => const MyVillageScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/complaints',
              builder: (context, state) => const CitizenComplaintsScreen(),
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
        height: 76,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: tr('nav.home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.campaign_outlined),
            selectedIcon: const Icon(Icons.campaign_rounded),
            label: tr('nav.updates'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.holiday_village_outlined),
            selectedIcon: const Icon(Icons.holiday_village_rounded),
            label: tr('nav.myArea'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.report_problem_outlined),
            selectedIcon: const Icon(Icons.report_problem_rounded),
            label: tr('nav.complaint'),
          ),
        ],
      ),
    );
  }
}
