import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Unified top floating white capsule button used across Pack, Done, and Onboarding.
/// Enforces consistent 36dp height, 18dp capsule radius, 0.5px hairline border,
/// and rounded icon family (`Icons.chevron_left_rounded` for back navigation).
class FloatingPillButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData? icon;
  final String? label;
  final String? semanticsLabel;
  final bool showBackChevron;

  const FloatingPillButton({
    super.key,
    required this.onTap,
    this.icon,
    this.label,
    this.semanticsLabel,
    this.showBackChevron = false,
  });

  /// Standard back capsule with `Icons.chevron_left_rounded` and optional text label.
  const FloatingPillButton.back({
    super.key,
    required this.onTap,
    this.label,
    this.semanticsLabel = '返回',
  })  : icon = Icons.chevron_left_rounded,
        showBackChevron = true;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLabel = label != null && label!.isNotEmpty;
    final hasIcon = icon != null;

    return Semantics(
      button: true,
      label: semanticsLabel ?? label,
      child: Material(
        color: AppColors.glassSurface,
        shape: StadiumBorder(
          side: BorderSide(
            color: AppColors.border.withValues(alpha: 0.9),
            width: 0.5,
          ),
        ),
        elevation: 0,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.glassSurface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowLight,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36, minWidth: 36),
              child: Padding(
                padding: EdgeInsets.only(
                  left: showBackChevron
                      ? (hasLabel ? 8 : 6)
                      : (hasLabel ? 14 : 10),
                  right: hasLabel ? 14 : (showBackChevron ? 8 : 10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasIcon) ...[
                      Icon(
                        icon,
                        size: showBackChevron ? 22 : 18,
                        color: AppColors.textPrimary,
                      ),
                      if (hasLabel) SizedBox(width: showBackChevron ? 2 : 5),
                    ],
                    if (hasLabel)
                      Text(
                        label!,
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
