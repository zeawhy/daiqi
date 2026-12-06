import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../domain/models/pack_models.dart';
import '../../shared/widgets/brand_backpack_icon.dart';
import '../../shared/widgets/dashed_border.dart';

class ItemCardWidget extends StatelessWidget {
  final PackItemModel item;
  final bool isPlaceholder;
  final bool isDragged;

  const ItemCardWidget({
    super.key,
    required this.item,
    this.isPlaceholder = false,
    this.isDragged = false,
  });

  static const double minCardHeight = 96.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (isPlaceholder) {
      return CustomPaint(
        painter: DashedBorderPainter(
          color: AppColors.borderStrong,
          strokeWidth: 1.5,
          radius: 20.0,
          dashLength: 6.0,
          dashGap: 4.0,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: minCardHeight),
          decoration: BoxDecoration(
            color: AppColors.primaryLight.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.north_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    if (isDragged) {
      return Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(minHeight: minCardHeight),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.12),
                offset: const Offset(0, 14),
                blurRadius: 28,
              ),
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.05),
                offset: const Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: _buildCardContent(
            textTheme: textTheme,
            isPacked: false,
            isSkipped: false,
            isHighRisk: item.isHighRisk,
            isFloating: true,
          ),
        ),
      );
    }

    if (item.isPacked) {
      return CustomPaint(
        painter: DashedBorderPainter(
          color: AppColors.done.withValues(alpha: 0.45),
          strokeWidth: 1.2,
          radius: 20.0,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: minCardHeight),
          decoration: BoxDecoration(
            color: AppColors.doneLight.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Center(
                child: _buildCardContent(
                  textTheme: textTheme,
                  isPacked: true,
                  isSkipped: false,
                  isHighRisk: false,
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.done,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.onDark,
                    size: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (item.isSkipped) {
      return CustomPaint(
        painter: DashedBorderPainter(
          color: AppColors.borderStrong,
          strokeWidth: 1.2,
          radius: 20.0,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: minCardHeight),
          decoration: BoxDecoration(
            color: AppColors.cardPacked,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Center(
                child: _buildCardContent(
                  textTheme: textTheme,
                  isPacked: false,
                  isSkipped: true,
                  isHighRisk: false,
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Text(
                    '不带',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isHighRisk = item.isHighRisk;
    final borderColor = isHighRisk
        ? AppColors.danger.withValues(alpha: 0.65)
        : AppColors.border;

    return Container(
      constraints: const BoxConstraints(minHeight: minCardHeight),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: isHighRisk ? 1.2 : 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighRisk
                ? AppColors.danger.withValues(alpha: 0.08)
                : AppColors.shadowSoft,
            offset: const Offset(0, 4),
            blurRadius: 14,
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: _buildCardContent(
              textTheme: textTheme,
              isPacked: false,
              isSkipped: false,
              isHighRisk: isHighRisk,
            ),
          ),
          if (isHighRisk)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '必带',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.onDark,
                    fontSize: 11,
                    height: 1.15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardContent({
    required TextTheme textTheme,
    required bool isPacked,
    required bool isSkipped,
    required bool isHighRisk,
    bool isFloating = false,
  }) {
    final Color pillColor;
    if (isFloating) {
      pillColor = AppColors.primaryLight;
    } else if (isHighRisk) {
      pillColor = AppColors.dangerLight;
    } else if (isPacked) {
      pillColor = AppColors.doneLight;
    } else {
      // Muted warm stone so High-Risk Red and Packed Green stand out immediately
      pillColor = AppColors.secondaryBg;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: isPacked ? 0.50 : (isSkipped ? 0.50 : 1.0),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: pillColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: ChecklistAvatar(
                emoji: item.emoji,
                size: 21,
                strokeWidth: 1.8,
                strokeColor: isPacked ? AppColors.done : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.2,
              fontWeight: isPacked ? FontWeight.w500 : FontWeight.w600,
              decoration: isSkipped ? TextDecoration.lineThrough : null,
              color: isPacked
                  ? AppColors.done
                  : (isSkipped ? AppColors.textSecondary : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
