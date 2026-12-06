import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Unified flat-line backpack painter matching the finalized launcher icon:
/// - Uniform monochrome stroke (charcoal -> forest green on completion)
/// - Top arched handle, dual upper shoulder straps, dual side pockets
/// - Rounded arch body with dynamic liquid progress fill (no 3D highlights or bubbles)
/// - Front rounded pocket with horizontal zipper & animated pull tab
/// - Flat centered checkmark on completion
class BackpackPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final bool isOpen; // Dragging card hover over backpack
  final bool isDone; // All packed
  final double doneTransition; // 0.0 to 1.0 (charcoal to green)
  final double zipperProgress; // 0.0 (left) to 1.0 (right closed)
  final double smileOpacity; // 0.0 to 1.0 (checkmark fade in)
  final bool showGlow;
  final double wavePhase; // Continuous phase (0 to 2*pi) for dynamic wave sloshing

  BackpackPainter({
    required this.progress,
    this.isOpen = false,
    this.isDone = false,
    this.doneTransition = 0.0,
    this.zipperProgress = 1.0,
    this.smileOpacity = 0.0,
    this.showGlow = false,
    this.wavePhase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Equal-weight monochrome stroke scaled cleanly to canvas width
    final double sw = max(1.8, w * 0.042);

    // Interpolated monochrome palette (Charcoal -> Forest Green)
    final Color strokeColor = Color.lerp(
      AppColors.primary,
      AppColors.done,
      doneTransition,
    )!;

    final Color bodyBgColor = Color.lerp(
      AppColors.card,
      AppColors.doneLight,
      doneTransition,
    )!;

    final Color waterColor = Color.lerp(
      AppColors.primary.withValues(alpha: 0.88),
      AppColors.done.withValues(alpha: 0.90),
      doneTransition,
    )!;

    final Color backWaveColor = Color.lerp(
      AppColors.primary.withValues(alpha: 0.28),
      AppColors.doneAccent.withValues(alpha: 0.36),
      doneTransition,
    )!;

    final Paint linePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Unified geometry aligned with app_icon_1024.png & BrandBackpackIcon
    final double bodyLeft = w * 0.21;
    final double bodyRight = w * 0.79;
    final double bodyWidth = bodyRight - bodyLeft;
    final double archPeakY = h * 0.19;
    final double archBaseY = h * 0.44;
    final double bodyBottom = h * 0.90;
    final double bodyHeight = bodyBottom - archPeakY;
    final double bottomRadius = bodyWidth * 0.20;

    // 1. Main Body Path (拱顶 + 竖直侧边 + 圆角底)
    final Path bodyPath = Path();
    bodyPath.moveTo(bodyLeft, archBaseY);
    if (isOpen) {
      bodyPath.quadraticBezierTo(
        w / 2,
        archBaseY + min(14.0, h * 0.07),
        bodyRight,
        archBaseY,
      );
    } else {
      bodyPath.cubicTo(
        bodyLeft,
        archPeakY,
        bodyRight,
        archPeakY,
        bodyRight,
        archBaseY,
      );
    }
    bodyPath.lineTo(bodyRight, bodyBottom - bottomRadius);
    bodyPath.arcToPoint(
      Offset(bodyRight - bottomRadius, bodyBottom),
      radius: Radius.circular(bottomRadius),
    );
    bodyPath.lineTo(bodyLeft + bottomRadius, bodyBottom);
    bodyPath.arcToPoint(
      Offset(bodyLeft, bodyBottom - bottomRadius),
      radius: Radius.circular(bottomRadius),
    );
    bodyPath.lineTo(bodyLeft, archBaseY);
    bodyPath.close();

    // 2. Soft diffused glow only when actively hovered or done
    if (showGlow || isOpen || doneTransition > 0.2) {
      final Color glowColor = doneTransition > 0.2
          ? AppColors.done.withValues(alpha: 0.16 * doneTransition)
          : AppColors.textPrimary.withValues(alpha: 0.08);
      final Paint glowPaint = Paint()
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawPath(bodyPath, glowPaint);
    }

    // 3. Top Arched Handle (顶部拱形提手)
    final double handleWidth = w * 0.19;
    final double handleHeight = h * 0.17;
    final handleRect = Rect.fromCenter(
      center: Offset(w / 2, archPeakY + handleHeight * 0.10),
      width: handleWidth,
      height: handleHeight,
    );
    canvas.drawArc(handleRect, pi, pi, false, linePaint);

    // 4. Dual Upper Shoulder Straps (两侧外扩上肩带)
    final Path leftStrapPath = Path()
      ..moveTo(bodyLeft + bodyWidth * 0.14, archPeakY + h * 0.03)
      ..cubicTo(
        w * 0.14,
        h * 0.10,
        w * 0.10,
        h * 0.30,
        bodyLeft - w * 0.03,
        h * 0.50,
      );
    canvas.drawPath(leftStrapPath, linePaint);

    final Path rightStrapPath = Path()
      ..moveTo(bodyRight - bodyWidth * 0.14, archPeakY + h * 0.03)
      ..cubicTo(
        w * 0.86,
        h * 0.10,
        w * 0.90,
        h * 0.30,
        bodyRight + w * 0.03,
        h * 0.50,
      );
    canvas.drawPath(rightStrapPath, linePaint);

    // 5. Dual Side Pockets (双侧圆弧副袋)
    final double sideTop = h * 0.55;
    final double sideBottom = bodyBottom - bottomRadius * 0.55;
    final double sideOut = w * 0.09;
    final double sideR = (sideBottom - sideTop) * 0.36;

    final Path leftSidePocket = Path()
      ..moveTo(bodyLeft, sideTop)
      ..cubicTo(
        bodyLeft - sideOut * 1.15,
        sideTop + sideR * 0.2,
        bodyLeft - sideOut * 1.15,
        sideBottom - sideR * 0.2,
        bodyLeft,
        sideBottom,
      );
    canvas.drawPath(leftSidePocket, linePaint);

    final Path rightSidePocket = Path()
      ..moveTo(bodyRight, sideTop)
      ..cubicTo(
        bodyRight + sideOut * 1.15,
        sideTop + sideR * 0.2,
        bodyRight + sideOut * 1.15,
        sideBottom - sideR * 0.2,
        bodyRight,
        sideBottom,
      );
    canvas.drawPath(rightSidePocket, linePaint);

    // 6. Body Background Fill
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = bodyBgColor
        ..style = PaintingStyle.fill,
    );

    // 7. Flat Liquid Progress Fill (clean dual sine-wave, no bubbles or 3D highlight)
    final double clampedProgress = progress.clamp(0.0, 1.0);
    if (clampedProgress > 0.0) {
      canvas.save();
      canvas.clipPath(bodyPath);

      final fillHeight = (bodyHeight - 2) * clampedProgress;
      final waterTop = bodyBottom - fillHeight;

      if (fillHeight > 0) {
        final double waveAmp = (clampedProgress > 0.02 && clampedProgress < 0.98)
            ? (h * 0.020)
            : (h * 0.004);

        // Back wave
        final Path backWavePath = Path()..moveTo(0, bodyBottom);
        for (double x = 0; x <= w; x += 4) {
          final double y = waterTop +
              sin((x / w * 2 * pi) - wavePhase + 1.2) * (waveAmp * 1.1);
          backWavePath.lineTo(x, y);
        }
        backWavePath.lineTo(w, bodyBottom);
        backWavePath.close();
        canvas.drawPath(backWavePath, Paint()..color = backWaveColor);

        // Front wave
        final Path frontWavePath = Path()..moveTo(0, bodyBottom);
        for (double x = 0; x <= w; x += 4) {
          final double y =
              waterTop + sin((x / w * 2 * pi) + wavePhase) * waveAmp;
          frontWavePath.lineTo(x, y);
        }
        frontWavePath.lineTo(w, bodyBottom);
        frontWavePath.close();
        canvas.drawPath(frontWavePath, Paint()..color = waterColor);
      }
      canvas.restore();
    }

    // 8. Front Pocket & Horizontal Zipper (圆弧前袋与横拉链，替代旧顶部拉链)
    final double pocketLeft = bodyLeft + bodyWidth * 0.13;
    final double pocketRight = bodyRight - bodyWidth * 0.13;
    final double pocketWidth = pocketRight - pocketLeft;
    final double pocketTop = h * 0.59;
    final double pocketBottom = bodyBottom - sw * 1.0;
    final double pocketRadius = bottomRadius * 0.85;

    final RRect pocketRRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(pocketLeft, pocketTop, pocketRight, pocketBottom),
      topLeft: Radius.circular(pocketRadius),
      topRight: Radius.circular(pocketRadius),
      bottomLeft: Radius.circular(bottomRadius * 0.65),
      bottomRight: Radius.circular(bottomRadius * 0.65),
    );

    // When liquid covers the lower pocket, switch pocket lines to crisp onDark so they stay legible
    final bool liquidCoversPocket = clampedProgress > 0.35;
    final Color pocketLineColor = liquidCoversPocket
        ? AppColors.onDark.withValues(alpha: 0.90)
        : strokeColor;

    final Paint pocketPaint = Paint()
      ..color = pocketLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw * 0.92
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(pocketRRect, pocketPaint);

    // Horizontal zipper line inside front pocket
    final double zipperY = pocketTop + (pocketBottom - pocketTop) * 0.34;
    final double zipperLeft = pocketLeft + pocketWidth * 0.12;
    final double zipperRight = pocketRight - pocketWidth * 0.12;
    canvas.drawLine(
      Offset(zipperLeft, zipperY),
      Offset(zipperRight, zipperY),
      pocketPaint,
    );

    // Animated zipper pull tab along the front pocket horizontal zipper
    if (w >= 28) {
      // At rest (zipperProgress == 1.0) or default, sits on left side like app_icon_1024;
      // during all-packed zipper slide (0 -> 1), glides across the front pocket zipper.
      final double pullX = isOpen
          ? zipperLeft + (zipperRight - zipperLeft) * 0.12
          : zipperLeft + (zipperRight - zipperLeft) * (0.14 + 0.72 * (1.0 - zipperProgress.clamp(0.0, 1.0)));
      final double pullLen = (pocketBottom - zipperY) * 0.48;
      canvas.drawLine(
        Offset(pullX, zipperY),
        Offset(pullX, zipperY + pullLen),
        pocketPaint,
      );
    }

    // 9. Flat Centered Checkmark when done (无圆底边框，与定稿图标一致)
    if (smileOpacity > 0.0) {
      final Color checkColor = clampedProgress > 0.55
          ? AppColors.onDark.withValues(alpha: smileOpacity)
          : AppColors.done.withValues(alpha: smileOpacity);

      final Path checkPath = Path()
        ..moveTo(w * 0.40, h * 0.41)
        ..lineTo(w * 0.47, h * 0.48)
        ..lineTo(w * 0.60, h * 0.34);

      final Paint checkPaint = Paint()
        ..color = checkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2.2, sw * 1.15)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(checkPath, checkPaint);
    }

    // 10. Crisp Main Body Outline Stroke
    canvas.drawPath(bodyPath, linePaint);
  }

  @override
  bool shouldRepaint(covariant BackpackPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isOpen != isOpen ||
        oldDelegate.isDone != isDone ||
        oldDelegate.doneTransition != doneTransition ||
        oldDelegate.zipperProgress != zipperProgress ||
        oldDelegate.smileOpacity != smileOpacity ||
        oldDelegate.showGlow != showGlow ||
        oldDelegate.wavePhase != wavePhase;
  }
}
