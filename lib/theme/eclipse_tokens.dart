import 'package:flutter/material.dart';

/// Shared design tokens exported from the Eclipse Stitch design system.
/// Harmonizes both dark (default obsidian-violet) and light themes.
class EclipseColors {
  // Dark Apple Warm Titanium palette
  static const Color bgDark = Color(0xFF353432);
  static const Color surfaceDimDark = Color(0xFF302F2D);
  static const Color surfaceLowestDark = Color(0xFF302F2D);
  static const Color surfaceLowDark = Color(0xFF353432);
  static const Color surfaceCardDark = Color(0xFF42413E);
  static const Color surfaceSecondaryDark = Color(0xFF494844);
  static const Color surfaceHighDark = Color(0xFF514F4B);
  static const Color surfaceHighestDark = Color(0xFF514F4B);
  static const Color primary = Color(0xFFD0C9BE);
  static const Color primaryContainerDark = Color(0xFF494844);
  static const Color secondary = Color(0xFFBEB7AB);
  static const Color textPrimaryDark = Color(0xFFF6F5F2);
  static const Color textSecondaryDark = Color(0xFFB8B4AC);
  static const Color textTertiaryDark = Color(0xFF918D86);
  static const Color outlineDark = Color(0xFF918D86);
  static const Color borderDark = Color(0xFF5A5752);
  static const Color separatorDark = Color(0xFF494743);
  static const Color disabledDark = Color(0xFF77736C);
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

  static Color cardSecondary(BuildContext context) =>
      isDark(context) ? surfaceSecondaryDark : surfaceHighLight;

  static Color border(BuildContext context) =>
      isDark(context) ? borderDark : borderLight;

  static Color separator(BuildContext context) =>
      isDark(context) ? separatorDark : borderLight;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? textPrimaryDark : textPrimaryLight;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? textSecondaryDark : textSecondaryLight;

  static Color textTertiary(BuildContext context) =>
      isDark(context) ? textTertiaryDark : textSecondaryLight;

  static Color disabled(BuildContext context) =>
      isDark(context) ? disabledDark : borderLight;

  static Color accent(BuildContext context) =>
      isDark(context) ? primary : primaryLight;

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
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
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
      child: Material(
        color: EclipseColors.cardElevated(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: EclipseColors.border(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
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

