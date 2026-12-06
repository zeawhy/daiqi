import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../features/pack/backpack_painter.dart';

class MiniBackpack extends ConsumerWidget {
  final double progress;
  final double size;

  const MiniBackpack({
    super.key,
    required this.progress,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reducedMotion = ref.watch(reducedMotionProvider) ||
        MediaQuery.disableAnimationsOf(context);
    final clamped = progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reducedMotion ? clamped : 0.0, end: clamped),
      duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, _) {
        final isDone = animatedProgress >= 1.0;
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: BackpackPainter(
              progress: animatedProgress,
              isOpen: false,
              isDone: isDone,
              doneTransition: isDone ? 1.0 : 0.0,
              zipperProgress: 1.0,
              smileOpacity: isDone ? 1.0 : 0.0,
              showGlow: false,
              wavePhase: reducedMotion ? 0.0 : 0.8,
            ),
          ),
        );
      },
    );
  }
}
