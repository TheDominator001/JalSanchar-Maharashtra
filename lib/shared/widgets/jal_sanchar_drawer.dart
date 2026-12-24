import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/app_settings.dart';
import '../../features/info_directory/data/info_entry.dart';
import '../../features/info_directory/presentation/info_directory_screen.dart';
import '../../features/privacy/privacy_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/submissions/presentation/citizen_submissions_screen.dart';
import '../../features/submissions/presentation/video_gallery_screen.dart';

import '../../app/theme/app_theme.dart';
import '../../core/l10n/strings.dart';

class JalSancharDrawer extends StatelessWidget {
  const JalSancharDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 310,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 31,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.water_drop_rounded,
                      size: 36,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tx('Jal Sanchar'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tx('MAHARASHTRA'),
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 2,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('drawer.tagline'),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerItem(
                    icon: Icons.person_outline,
                    title: tr('drawer.account'),
                    onTap: () => _push(context, const ProfileScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.language,
                    title: tr('drawer.language'),
                    onTap: () => _push(context, const LanguageScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.dark_mode_outlined,
                    title: tr('drawer.appearance'),
                    onTap: () => _push(context, const _AppearanceScreen()),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _DrawerItem(
                    icon: Icons.water_outlined,
                    title: tr('drawer.savedDams'),
                    onTap: () => _openPage(context, 'Saved Dams'),
                  ),
                  _DrawerItem(
                    icon: Icons.campaign_outlined,
                    title: tr('drawer.notices'),
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/important-notices');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.video_library_outlined,
                    title: tr('drawer.videos'),
                    onTap: () => _push(context, const VideoGalleryScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.science_outlined,
                    title: tr('drawer.quality'),
                    onTap: () => _openPage(context, 'Water Quality'),
                  ),
                  _DrawerItem(
                    icon: Icons.local_shipping_outlined,
                    title: tr('drawer.emergency'),
                    onTap: () => _push(
                      context,
                      const InfoDirectoryScreen(kind: InfoKind.contact),
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    title: tr('drawer.settings'),
                    onTap: () => _push(context, const _AppearanceScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.privacy_tip_outlined,
                    title: tr('drawer.privacy'),
                    onTap: () => _push(context, const PrivacyScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.feedback_outlined,
                    title: tr('drawer.feedback'),
                    onTap: () =>
                        _push(context, const CitizenSubmissionsScreen()),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                tx('Jal Sanchar Maharashtra'),
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  static void _openPage(BuildContext context, String title) {
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title is coming in a later update.')),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryBlue),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: const Icon(
        Icons.chevron_right,
        size: 19,
        color: Colors.black45,
      ),
      onTap: onTap,
    );
  }
}

/// White or black interface mode (module 31).
class _AppearanceScreen extends StatelessWidget {
  const _AppearanceScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tx('Appearance'))),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppSettings.themeMode,
        builder: (context, mode, _) => RadioGroup<ThemeMode>(
          groupValue: mode,
          onChanged: (value) =>
              AppSettings.setDarkMode(value == ThemeMode.dark),
          child: Column(
            children: [
              RadioListTile<ThemeMode>(
                value: ThemeMode.light,
                title: Text(tx('White')),
                subtitle: Text(tx('Light background')),
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.dark,
                title: Text(tx('Black')),
                subtitle: Text(tx('Dark background, easier at night')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Language choice (module 30).
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('language.title'))),
      body: ValueListenableBuilder<String>(
        valueListenable: AppSettings.language,
        builder: (context, current, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final entry in appLanguages.entries)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: current == entry.key
                        ? AppTheme.primaryBlue
                        : const Color(0xFFE3EAF3),
                    width: current == entry.key ? 2 : 1,
                  ),
                ),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.lightBlue,
                    child: Text(
                      entry.value.characters.first,
                      style: const TextStyle(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: current == entry.key
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryBlue,
                        )
                      : null,
                  onTap: () => AppSettings.setLanguage(entry.key),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              tr('language.note'),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
