import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../domain/models/pack_models.dart';

class MnemonicBar extends StatelessWidget {
  final String mnemonic;
  final List<PackItemModel> items;
  final bool reducedMotion;

  const MnemonicBar({
    super.key,
    required this.mnemonic,
    required this.items,
    this.reducedMotion = false,
  });

  @override
  Widget build(BuildContext context) {
    final chars = mnemonic.characters.toList();
    if (chars.isEmpty || items.isEmpty || chars.length > items.length) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowSoft,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(chars.length, (index) {
            final char = chars[index];
            final item = items.firstWhere(
              (i) => i.sortOrder == index,
              orElse: () => items[index],
            );

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _MnemonicCharWidget(
                char: char,
                index: index,
                isPacked: item.isPacked,
                isSkipped: item.isSkipped,
                reducedMotion: reducedMotion,
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _MnemonicCharWidget extends StatefulWidget {
  final String char;
  final int index;
  final bool isPacked;
  final bool isSkipped;
  final bool reducedMotion;

  const _MnemonicCharWidget({
    required this.char,
    required this.index,
    required this.isPacked,
    required this.isSkipped,
    required this.reducedMotion,
  });

  @override
  State<_MnemonicCharWidget> createState() => _MnemonicCharWidgetState();
}

class _MnemonicCharWidgetState extends State<_MnemonicCharWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.28), weight: 45),
      TweenSequenceItem(tween: Tween<double>(begin: 1.28, end: 0.94), weight: 30),
      TweenSequenceItem(tween: Tween<double>(begin: 0.94, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant _MnemonicCharWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPacked && !oldWidget.isPacked && !widget.reducedMotion) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pastelBg =
        AppColors.pastelPills[widget.index % AppColors.pastelPills.length];

    final Color bgColor;
    final Color fgColor;
    if (widget.isPacked) {
      bgColor = AppColors.done;
      fgColor = AppColors.onDark;
    } else if (widget.isSkipped) {
      bgColor = AppColors.secondaryBg;
      fgColor = AppColors.textSecondary;
    } else {
      bgColor = pastelBg;
      fgColor = AppColors.textPrimary;
    }

    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.reducedMotion ? 1.0 : _scaleAnimation.value,
          child: AnimatedContainer(
            duration: widget.reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: widget.isPacked
                  ? [
                      BoxShadow(
                        color: AppColors.done.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : const [],
            ),
            alignment: Alignment.center,
            child: Text(
              widget.char,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: fgColor,
                decoration: widget.isSkipped ? TextDecoration.lineThrough : null,
                decorationColor: AppColors.textSecondary,
              ),
            ),
          ),
        );
      },
    );
  }
}
