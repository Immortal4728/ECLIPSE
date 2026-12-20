import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';

class GradientContainer extends StatefulWidget {
  final Widget? child;
  final bool? opacity;
  const GradientContainer({required this.child, this.opacity});
  @override
  _GradientContainerState createState() => _GradientContainerState();
}

class _GradientContainerState extends State<GradientContainer> {
  @override
  Widget build(BuildContext context) {
    final isDark = EclipseColors.isDark(context);
    final colors = isDark
        ? (widget.opacity == true
            ? [
                EclipseColors.bgDark.withOpacity(0.85),
                EclipseColors.surfaceDimDark.withOpacity(0.95),
              ]
            : [
                EclipseColors.bgDark,
                EclipseColors.surfaceLowDark,
                EclipseColors.surfaceDimDark,
              ])
        : (widget.opacity == true
            ? [
                EclipseColors.bgLight.withOpacity(0.88),
                Colors.white.withOpacity(0.96),
              ]
            : [
                EclipseColors.bgLight,
                Colors.white,
              ]);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: widget.child,
    );
  }
}

class BottomGradientContainer extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  const BottomGradientContainer({
    required this.child,
    this.margin,
    this.padding,
    this.borderRadius,
  });
  @override
  _BottomGradientContainerState createState() =>
      _BottomGradientContainerState();
}

class _BottomGradientContainerState extends State<BottomGradientContainer> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: widget.margin ?? const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: widget.padding ?? const EdgeInsets.fromLTRB(12, 16, 12, 16),
      decoration: BoxDecoration(
        color: EclipseColors.cardElevated(context),
        borderRadius: widget.borderRadius ??
            const BorderRadius.all(Radius.circular(20.0)),
        border: Border.all(color: EclipseColors.border(context)),
      ),
      child: widget.child,
    );
  }
}

class GradientCard extends StatefulWidget {
  final Widget child;
  final BorderRadius? radius;
  final double? elevation;
  const GradientCard({
    required this.child,
    this.radius,
    this.elevation,
  });
  @override
  _GradientCardState createState() => _GradientCardState();
}

class _GradientCardState extends State<GradientCard> {
  @override
  Widget build(BuildContext context) {
    final radius = widget.radius ?? BorderRadius.circular(14.0);
    return Container(
      decoration: BoxDecoration(
        color: EclipseColors.card(context),
        borderRadius: radius,
        border: Border.all(
          color: EclipseColors.border(context).withOpacity(0.8),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: widget.child,
    );
  }
}
