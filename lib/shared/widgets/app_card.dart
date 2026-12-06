import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Two-tier unified card container specification:
/// - [AppCardVariant.primary]: 24dp radius, 0.5px border, soft diffused shadow
/// - [AppCardVariant.secondary]: 20dp radius, 0.5px border, flat (no heavy shadow)
enum AppCardVariant {
  primary,
  secondary,
}

class AppCard extends StatelessWidget {
  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final Clip clipBehavior;

  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.secondary,
    this.padding,
    this.margin,
    this.color,
    this.borderColor,
    this.clipBehavior = Clip.none,
  });

  double get _radius => variant == AppCardVariant.primary ? 24.0 : 20.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
          color: borderColor ?? AppColors.border,
          width: 0.5,
        ),
        boxShadow: variant == AppCardVariant.primary
            ? const [
                BoxShadow(
                  color: AppColors.shadowSoft,
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
