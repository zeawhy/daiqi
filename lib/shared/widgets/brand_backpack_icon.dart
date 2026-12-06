import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Vector brand backpack icon matching the finalized flat-line launcher icon:
/// - Uniform monochrome flat stroke (等粗单色扁平线条)
/// - Top arched handle (顶部拱形提手)
/// - Dual outward-curving shoulder straps on upper sides (两侧上肩带)
/// - Rounded arch main body (圆拱形包身)
/// - Dual rounded side pockets on lower left/right (双侧副袋)
/// - Rounded front pocket with horizontal zipper line & pull tab (圆弧前袋与横拉链)
/// - Optional center checkmark (居中对勾 ✓)
class BrandBackpackIcon extends StatelessWidget {
  final double size;
  final double? strokeWidth;
  final Color? strokeColor;
  final Color? hardwareColor;
  final Color? checkColor;
  final Color? fillColor;
  final bool showCheck;

  const BrandBackpackIcon({
    super.key,
    this.size = 28,
    this.strokeWidth,
    this.strokeColor,
    this.hardwareColor,
    this.checkColor,
    this.fillColor,
    this.showCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStroke = strokeColor ?? AppColors.primary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandBackpackPainter(
          strokeWidth: strokeWidth ?? (size * 0.068),
          strokeColor: effectiveStroke,
          hardwareColor: hardwareColor ?? effectiveStroke,
          checkColor: checkColor ?? effectiveStroke,
          fillColor: fillColor,
          showCheck: showCheck,
        ),
      ),
    );
  }
}

class _BrandBackpackPainter extends CustomPainter {
  final double strokeWidth;
  final Color strokeColor;
  final Color hardwareColor;
  final Color checkColor;
  final Color? fillColor;
  final bool showCheck;

  _BrandBackpackPainter({
    required this.strokeWidth,
    required this.strokeColor,
    required this.hardwareColor,
    required this.checkColor,
    this.fillColor,
    required this.showCheck,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double sw = strokeWidth;

    final uniformStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final detailStroke = Paint()
      ..color = hardwareColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Geometry aligned with app_icon_1024.png
    final double bodyLeft = w * 0.21;
    final double bodyRight = w * 0.79;
    final double bodyWidth = bodyRight - bodyLeft;
    final double archPeakY = h * 0.19;
    final double archBaseY = h * 0.44;
    final double bodyBottom = h * 0.90;
    final double bottomRadius = bodyWidth * 0.20;

    // 1. Top Arched Handle (顶部拱形提手)
    final double handleWidth = w * 0.19;
    final double handleHeight = h * 0.17;
    final handleRect = Rect.fromCenter(
      center: Offset(w / 2, archPeakY + handleHeight * 0.10),
      width: handleWidth,
      height: handleHeight,
    );
    canvas.drawArc(handleRect, pi, pi, false, detailStroke);

    // 2. Dual Upper Shoulder Straps (两侧外扩上肩带)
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
    canvas.drawPath(leftStrapPath, detailStroke);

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
    canvas.drawPath(rightStrapPath, detailStroke);

    // 3. Dual Side Pockets (双侧圆弧副袋)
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
    canvas.drawPath(leftSidePocket, detailStroke);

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
    canvas.drawPath(rightSidePocket, detailStroke);

    // 4. Main Body Path (圆拱顶 + 竖直侧边 + 圆角底)
    final Path bodyPath = Path();
    bodyPath.moveTo(bodyLeft, archBaseY);
    bodyPath.cubicTo(
      bodyLeft,
      archPeakY,
      bodyRight,
      archPeakY,
      bodyRight,
      archBaseY,
    );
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

    if (fillColor != null && fillColor != Colors.transparent) {
      canvas.drawPath(
        bodyPath,
        Paint()
          ..color = fillColor!
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(bodyPath, uniformStroke);

    // 5. Front Pocket (圆弧前袋与横拉链)
    final double pocketLeft = bodyLeft + bodyWidth * 0.13;
    final double pocketRight = bodyRight - bodyWidth * 0.13;
    final double pocketWidth = pocketRight - pocketLeft;
    final double pocketTop = h * 0.59;
    final double pocketBottom = bodyBottom - sw * 0.9;
    final double pocketRadius = bottomRadius * 0.85;

    final pocketRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(pocketLeft, pocketTop, pocketRight, pocketBottom),
      topLeft: Radius.circular(pocketRadius),
      topRight: Radius.circular(pocketRadius),
      bottomLeft: Radius.circular(bottomRadius * 0.65),
      bottomRight: Radius.circular(bottomRadius * 0.65),
    );
    canvas.drawRRect(pocketRect, detailStroke);

    // Horizontal zipper line across front pocket
    final double zipperY = pocketTop + (pocketBottom - pocketTop) * 0.34;
    canvas.drawLine(
      Offset(pocketLeft + pocketWidth * 0.12, zipperY),
      Offset(pocketRight - pocketWidth * 0.12, zipperY),
      detailStroke,
    );

    // Zipper pull tab hanging down on the left (when size >= 20)
    if (w >= 20) {
      final double pullTabX = pocketLeft + pocketWidth * 0.24;
      canvas.drawLine(
        Offset(pullTabX, zipperY),
        Offset(pullTabX, zipperY + (pocketBottom - zipperY) * 0.48),
        detailStroke,
      );
    }

    // 6. Optional Center Checkmark (居中对勾 ✓)
    if (showCheck) {
      final checkPaint = Paint()
        ..color = checkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 1.15
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final Path checkPath = Path()
        ..moveTo(w * 0.40, h * 0.41)
        ..lineTo(w * 0.47, h * 0.48)
        ..lineTo(w * 0.60, h * 0.34);
      canvas.drawPath(checkPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BrandBackpackPainter oldDelegate) {
    return oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.hardwareColor != hardwareColor ||
        oldDelegate.checkColor != checkColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.showCheck != showCheck;
  }
}

/// UI-level avatar that intercepts `'🎒'` emoji to render [BrandBackpackIcon],
/// while preserving all other category emojis and item card emojis untouched.
class ChecklistAvatar extends StatelessWidget {
  final String emoji;
  final double size;
  final double? iconSize;
  final double? strokeWidth;
  final Color? strokeColor;
  final Color? hardwareColor;
  final Color? checkColor;
  final bool showCheck;

  const ChecklistAvatar({
    super.key,
    required this.emoji,
    this.size = 24,
    this.iconSize,
    this.strokeWidth,
    this.strokeColor,
    this.hardwareColor,
    this.checkColor,
    this.showCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    if (emoji == '🎒') {
      return BrandBackpackIcon(
        size: iconSize ?? size,
        strokeWidth: strokeWidth,
        strokeColor: strokeColor,
        hardwareColor: hardwareColor,
        checkColor: checkColor,
        showCheck: showCheck,
      );
    }
    return Text(
      emoji,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: iconSize ?? size,
        height: 1.0,
      ),
    );
  }
}
