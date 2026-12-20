import 'package:flutter/material.dart';

/// Shared design tokens exported from the Eclipse Stitch design system.
/// Harmonizes both dark (default obsidian-violet) and light themes.
class EclipseColors {
  // Dark obsidian-violet palette (exact Stitch tokens)
  static const Color bgDark = Color(0xFF0D0B14);
  static const Color surfaceDimDark = Color(0xFF09070F);
  static const Color surfaceLowestDark = Color(0xFF120E1C);
  static const Color surfaceLowDark = Color(0xFF14101E);
  static const Color surfaceCardDark = Color(0xFF191525);
  static const Color surfaceHighDark = Color(0xFF29203B);
  static const Color surfaceHighestDark = Color(0xFF332949);
  static const Color primary = Color(0xFF9855F5);
  static const Color primaryContainerDark = Color(0xFF2F2347);
  static const Color secondary = Color(0xFFC6A5FF);
  static const Color textPrimaryDark = Color(0xFFF7F3FF);
  static const Color textSecondaryDark = Color(0xFFA69BB8);
  static const Color outlineDark = Color(0xFF7A6F8E);
  static const Color borderDark = Color(0xFF342A4A);
  static const Color error = Color(0xFFFF6B8B);

  // Matching light palette
  static const Color bgLight = Color(0xFFF7F5FC);
  static const Color surfaceCardLight = Color(0xFFFFFFFF);
  static const Color surfaceHighLight = Color(0xFFEEE9FA);
  static const Color primaryLight = Color(0xFF7C3AED);
  static const Color textPrimaryLight = Color(0xFF14101E);
  static const Color textSecondaryLight = Color(0xFF5F5670);
  static const Color borderLight = Color(0xFFE3DCEE);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext context) => isDark(context) ? bgDark : bgLight;

  static Color navBg(BuildContext context) =>
      isDark(context) ? surfaceLowestDark : surfaceCardLight;

  static Color card(BuildContext context) =>
      isDark(context) ? surfaceCardDark : surfaceCardLight;

  static Color cardElevated(BuildContext context) =>
      isDark(context) ? surfaceHighDark : surfaceHighLight;

  static Color border(BuildContext context) =>
      isDark(context) ? borderDark : borderLight;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? textPrimaryDark : textPrimaryLight;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? textSecondaryDark : textSecondaryLight;

  static Color accent(BuildContext context) =>
      isDark(context) ? secondary : primaryLight;

  static Color accentBg(BuildContext context) =>
      isDark(context) ? primaryContainerDark : const Color(0xFFEDE4FF);

  static Color primaryCta(BuildContext context) =>
      isDark(context) ? primary : primaryLight;

  static Color onPrimaryCta(BuildContext context) =>
      isDark(context) ? bgDark : Colors.white;
}

/// Reusable Stitch-style header with uppercase eyebrow and bold display title.
class EclipseHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? leading;
  final Widget? trailing;

  const EclipseHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: EclipseColors.accent(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: EclipseColors.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Circular back or action icon button matching the Stitch design system.
class EclipseIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;

  const EclipseIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: EclipseColors.cardElevated(context),
      shape: CircleBorder(
        side: BorderSide(color: EclipseColors.border(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? EclipseColors.textSecondary(context),
          ),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
  }
}

/// Grouped surface card container with rounded corners and subtle border.
class EclipseCard extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  const EclipseCard({
    super.key,
    required this.children,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: EclipseColors.cardElevated(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: EclipseColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              EclipseColors.isDark(context) ? 0.22 : 0.04,
            ),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Subtle uppercase section title placed above grouped EclipseCards.
class EclipseSectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const EclipseSectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: EclipseColors.textSecondary(context),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

