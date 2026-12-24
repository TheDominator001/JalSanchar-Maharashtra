import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_theme.dart';

/// The Jal Sanchar water tank. It stands on a white tile where the
/// background is dark: in the black look, or with [onWhite].
class AppLogo extends StatelessWidget {
  final double size;
  final bool onWhite;

  const AppLogo({super.key, required this.size, this.onWhite = false});

  @override
  Widget build(BuildContext context) {
    final tile = onWhite || AppTheme.isBlack;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(tile ? size * 0.1 : 0),
      decoration: tile
          ? BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(size * 0.24),
            )
          : null,
      child: SvgPicture.asset(
        'assets/images/logo.svg',
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Keeps a strip of [color] behind the phone's status bar, so that a page
/// scrolls below the clock and icons and never through them.
class StatusBarStrip extends StatelessWidget {
  final Widget child;
  final Color color;
  final SystemUiOverlayStyle style;

  const StatusBarStrip({
    super.key,
    required this.child,
    this.color = AppTheme.primary,
    this.style = SystemUiOverlayStyle.light,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: style,
      child: Column(
        children: [
          Container(height: MediaQuery.paddingOf(context).top, color: color),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Green header with a curved bottom edge, used at the top of the main
/// citizen screens. A [footer], such as a card or buttons, sits below the
/// header content and hangs [overlap] pixels below the green background.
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
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.fill(AppTheme.primary),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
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
    this.color = AppTheme.primary,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppTheme.ink(color), size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink(
                      color == AppTheme.primary ? AppTheme.dark : color,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 3,
                  width: 46,
                  decoration: BoxDecoration(
                    color: AppTheme.fill(color),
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
                color: AppTheme.fill(color.withValues(alpha: 0.13)),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.line(color.withValues(alpha: 0.35)),
                ),
              ),
              child: Icon(icon, color: AppTheme.ink(color), size: 27),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.25,
                color: AppTheme.ink(Color(0xFF17351F)),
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
        color: AppTheme.fill(color.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line(color.withValues(alpha: 0.5))),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.ink(color),
        ),
      ),
    );
  }
}
