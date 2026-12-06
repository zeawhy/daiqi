import 'package:flutter/material.dart';
import '../../app/theme.dart';
import 'app_card.dart';
import 'brand_backpack_icon.dart';

/// Unified empty state template across Home, Pack, and Forgot screens:
/// Primary [AppCard] + flat-line [BrandBackpackIcon] + title + subtitle + optional footer.
class EmptyStateCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showCheck;
  final Color? iconColor;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  const EmptyStateCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.showCheck = false,
    this.iconColor,
    this.action,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final effectiveColor = iconColor ??
        (showCheck ? AppColors.done : AppColors.primary);

    return AppCard(
      variant: AppCardVariant.primary,
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: showCheck ? AppColors.doneLight : AppColors.secondaryBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: BrandBackpackIcon(
                size: 36,
                strokeColor: effectiveColor,
                checkColor: effectiveColor,
                showCheck: showCheck,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            action!,
          ],
        ],
      ),
    );
  }
}
