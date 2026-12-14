import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Reusable Tactile 3D Claymorphism container widget.
///
/// Educational note:
/// Claymorphism on dark surfaces (#090D16) is achieved by combining:
/// 1. A slightly brighter card fill (#131A2B or #1A233A) with rounded corners.
/// 2. A subtle top-left inner highlight border simulating overhead soft light.
/// 3. A soft, wide dark drop shadow underneath plus an optional subtle accent glow.
///
/// Important layout safety rule:
/// This widget never uses Spacer or unbounded Expanded children internally,
/// making it completely safe inside ListView and SingleChildScrollView.
class ClayContainer extends StatelessWidget {
  const ClayContainer({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.borderRadius = 22,
    this.color = AppColors.surface,
    this.borderColor,
    this.accentGlow,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final Color color;
  final Color? borderColor;
  final Color? accentGlow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final decoration = BoxDecoration(
      borderRadius: radius,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, 0.04) ?? color,
          color,
          Color.lerp(color, Colors.black, 0.14) ?? color,
        ],
      ),
      border: Border.all(
        color: borderColor ?? AppColors.clayBorder,
        width: 1.15,
      ),
      boxShadow: [
        // Deep bottom-right elevation shadow for 3D clay lift
        const BoxShadow(
          color: AppColors.clayShadowDark,
          offset: Offset(0, 10),
          blurRadius: 22,
          spreadRadius: -4,
        ),
        // Subtle top-left rim glow to separate surface from #090D16 midnight base
        const BoxShadow(
          color: AppColors.clayHighlight,
          offset: Offset(-2, -2),
          blurRadius: 8,
          spreadRadius: -3,
        ),
        if (accentGlow != null)
          BoxShadow(
            color: accentGlow!.withValues(alpha: 0.18),
            offset: const Offset(0, 6),
            blurRadius: 18,
            spreadRadius: -4,
          ),
      ],
    );

    final content = Container(
      margin: margin,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    return content;
  }
}

/// Responsive section header with optional trailing widget.
/// Uses MainAxisAlignment.spaceBetween / Flexible instead of Spacer so it
/// stays safe inside scrollable views and narrow mobile screens.
class ClaySectionHeader extends StatelessWidget {
  const ClaySectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}
