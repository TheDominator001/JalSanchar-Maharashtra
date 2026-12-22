import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Blue header with a curved bottom edge, used at the top of the main
/// citizen screens. A [footer], such as a card or buttons, sits below the
/// header content and hangs [overlap] pixels below the blue background.
/// Everything stays inside the header's own bounds, so taps on the
/// overlapping part work.
class CurvedHeader extends StatelessWidget {
  final Widget child;
  final double bottomPadding;
  final Widget? footer;
  final double overlap;

  const CurvedHeader({
    super.key,
    required this.child,
    this.bottomPadding = 28,
    this.footer,
    this.overlap = 0,
  });

  @override
  Widget build(BuildContext context) {
    final horizontal = footer == null ? 16.0 : 0.0;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: footer == null ? 0 : overlap,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppTheme.headerGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 8,
            16,
            footer == null ? bottomPadding : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              child,
              if (footer != null) ...[
                SizedBox(height: bottomPadding),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: footer,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Section title with a short coloured underline.
class SectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Color color;
  final Widget? trailing;

  const SectionTitle(
    this.title, {
    super.key,
    this.icon,
    this.color = AppTheme.primaryBlue,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: color == AppTheme.primaryBlue
                        ? AppTheme.darkBlue
                        : color,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 3,
                  width: 46,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Round coloured icon with a label underneath, used for shortcut grids.
class IconTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const IconTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.13),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, color: color, size: 27),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                height: 1.25,
                color: Color(0xFF2B3445),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rounded label, such as a status or category.
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const StatusChip(this.label, {super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
