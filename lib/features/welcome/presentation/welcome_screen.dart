import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/settings/app_settings.dart';

/// First choice in the app: citizen or official.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.primary,
        body: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              // Sky fills the space that is left above the choices.
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _sky(context, box.maxWidth)),
                    _choices(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sky(BuildContext context, double width) {
    final sceneHeight = (width * 0.62).clamp(0, 340).roundToDouble();
    return ColoredBox(
      color: AppTheme.sky,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 8,
              16,
              0,
            ),
            child: const Align(
              alignment: Alignment.centerRight,
              child: _LanguageButton(),
            ),
          ),
          SvgPicture.asset(
            'assets/images/logo.svg',
            height: 92,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 4),
          Text(
            tx('Jal Sanchar'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 42,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppTheme.dark,
            ),
          ),
          Text(
            tx('Maharashtra'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.dark,
            ),
          ),
          const Spacer(),
          SizedBox(
            height: sceneHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SvgPicture.asset(
                  'assets/images/village_scene.svg',
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                  excludeFromSemantics: true,
                ),
                // Hides the hairline between the picture and the panel below.
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 2,
                  child: ColoredBox(color: AppTheme.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _choices(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tx('Water information for your village and city'),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          _RoleButton(
            icon: Icons.groups_rounded,
            title: tx('Citizen'),
            subtitle: tx('Water timing, notices and complaints'),
            filled: true,
            onTap: () => context.go('/home'),
          ),
          const SizedBox(height: 12),
          _RoleButton(
            icon: Icons.badge_rounded,
            title: tx('Official'),
            subtitle: tx('Log in to add information'),
            filled: false,
            onTap: () => context.push('/admin-login'),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              TextButton(
                style: _link,
                onPressed: () => _showInformation(
                  context,
                  tx('About Jal Sanchar'),
                  '${tx('Jal Sanchar is a water information and public '
                  'service platform designed to connect citizens with '
                  'water-related information and services across '
                  'Maharashtra.')}\n\n${tx('Version 1.0.0')}',
                ),
                child: Text(tx('About Jal Sanchar')),
              ),
              TextButton(
                style: _link,
                onPressed: () => _showInformation(
                  context,
                  tx('Contact Us'),
                  tx('Jal Sanchar support contact details will be added here.'),
                ),
                child: Text(tx('Contact Us')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static final ButtonStyle _link = TextButton.styleFrom(
    foregroundColor: Colors.white,
    minimumSize: const Size(0, 48),
  );

  void _showInformation(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message, style: const TextStyle(fontSize: 17)),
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

/// Shows the current language and offers the others.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tr('language.title'),
      onSelected: AppSettings.setLanguage,
      itemBuilder: (context) => [
        for (final MapEntry(key: code, value: name) in appLanguages.entries)
          PopupMenuItem(
            value: code,
            child: Text(name, style: const TextStyle(fontSize: 18)),
          ),
      ],
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const Icon(Icons.translate_rounded, color: AppTheme.dark, size: 22),
            Text(
              appLanguages[AppSettings.language.value]!,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppTheme.dark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool filled;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = filled ? AppTheme.dark : Colors.white;
    return Material(
      color: filled ? Colors.white : AppTheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: filled
            ? BorderSide.none
            : const BorderSide(color: AppTheme.lime, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            spacing: 16,
            children: [
              Icon(icon, size: 40, color: filled ? AppTheme.primary : color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 16, color: color),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
