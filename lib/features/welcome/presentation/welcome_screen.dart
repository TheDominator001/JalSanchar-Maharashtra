import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color primaryGreen = Color(0xFF1E5B34);
  static const Color darkGreen = Color(0xFF17351F);
  static const Color lightGreen = Color(0xFFE9F4E4);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAF3),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  // App header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 20,
                    ),
                    decoration: const BoxDecoration(
                      color: lightGreen,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(30),
                        top: Radius.circular(20),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: 76,
                          width: 76,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            size: 48,
                            color: primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tx('JAL SANCHAR'),
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            color: darkGreen,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          tx('MAHARASHTRA'),
                          style: TextStyle(
                            fontSize: 13,
                            letterSpacing: 3,
                            color: darkGreen,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 38),

                  Text(
                    tx('Welcome to Jal Sanchar'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF222222),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    tx('Water Information and Services\nfor Maharashtra'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 35),

                  // Role selection
                  Row(
                    children: [
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.groups_rounded,
                          title: tx('Citizen'),
                          subtitle: tx('Public User'),
                          onTap: () => context.go('/home'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.admin_panel_settings_rounded,
                          title: tx('Official'),
                          subtitle: tx('Administrator'),
                          onTap: () => context.push('/admin-login'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // About button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showInformation(
                          context,
                          'About Jal Sanchar',
                          'Jal Sanchar is a water information and public '
                              'service platform designed to connect '
                              'citizens with water-related information '
                              'and services across Maharashtra.',
                        );
                      },
                      icon: const Icon(Icons.info_outline_rounded),
                      label: Text(tx('About Jal Sanchar')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: darkGreen,
                        side: const BorderSide(color: primaryGreen),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Contact button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _showInformation(
                          context,
                          'Contact Us',
                          'Jal Sanchar support contact details '
                              'will be added here.',
                        );
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: Text(tx('Contact Us')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: darkGreen,
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 35),

                  Text(
                    tx('Jal Sanchar Maharashtra'),
                    style: TextStyle(fontSize: 12, color: Colors.black45),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    tx('Version 1.0.0'),
                    style: TextStyle(fontSize: 11, color: Colors.black38),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showInformation(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tx('Close')),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 155,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFDCE8D8)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: const Color(0xFF1E5B34)),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
