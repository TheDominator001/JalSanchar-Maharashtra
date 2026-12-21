
import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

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
                color: AppTheme.primaryBlue,
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 31,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.water_drop_rounded,
                      size: 36,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Jal Sanchar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'MAHARASHTRA',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 2,
                      fontSize: 11,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Water information and citizen services',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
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
                    title: 'Edit Profile',
                    onTap: () => _openPage(context, 'Edit Profile'),
                  ),
                  _DrawerItem(
                    icon: Icons.language,
                    title: 'Select Language',
                    onTap: () => _openPage(context, 'Select Language'),
                  ),
                  _DrawerItem(
                    icon: Icons.dark_mode_outlined,
                    title: 'Appearance',
                    onTap: () => _openPage(context, 'Appearance'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _DrawerItem(
                    icon: Icons.water_outlined,
                    title: 'Saved Dams',
                    onTap: () => _openPage(context, 'Saved Dams'),
                  ),
                  _DrawerItem(
                    icon: Icons.campaign_outlined,
                    title: 'Important Notices',
                    onTap: () => _openPage(context, 'Important Notices'),
                  ),
                  _DrawerItem(
                    icon: Icons.science_outlined,
                    title: 'Water Quality',
                    onTap: () => _openPage(context, 'Water Quality'),
                  ),
                  _DrawerItem(
                    icon: Icons.local_shipping_outlined,
                    title: 'Emergency Support',
                    onTap: () => _openPage(context, 'Emergency Support'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    onTap: () => _openPage(context, 'Settings'),
                  ),
                  _DrawerItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    onTap: () => _openPage(context, 'Privacy Policy'),
                  ),
                  _DrawerItem(
                    icon: Icons.feedback_outlined,
                    title: 'Feedback & Suggestions',
                    onTap: () => _openPage(
                      context,
                      'Feedback & Suggestions',
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Jal Sanchar Maharashtra',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _openPage(BuildContext context, String title) {
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title screen will be implemented next.'),
      ),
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
      leading: Icon(
        icon,
        color: AppTheme.primaryBlue,
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 19,
        color: Colors.black45,
      ),
      onTap: onTap,
    );
  }
}
