import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.colors.dart';

/// Speech bubble whose tail points left at the slider handle. The dot
/// inside shows the live brush size in the brush colour.
class SizeBubblePainter extends CustomPainter {
  const SizeBubblePainter({
    required this.value,
    required this.dotColor,
    required this.tail,
  });

  /// Brush size, 0 = thinnest, 1 = thickest.
  final double value;
  final Color dotColor;

  /// Length of the pointer on the left.
  final double tail;

  /// Height of the darker lip under the bubble.
  static const double lip = 3;

  static const _lipColor = Color(0xFFB9A5EC);
  static const _glossColor = Color(0x99FFFFFF);
  static const _minDot = 2.0;
  static const _maxDotOfRadius = 0.55;
  static const _tailWidthOfRadius = 0.45;
  static const _minDotForGloss = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = _radius(size);
    final center = Offset(tail + radius, radius);
    final bubble = _bubblePath(center, radius);
    canvas.drawPath(
      bubble.shift(const Offset(0, lip)),
      Paint()..color = _lipColor,
    );
    canvas.drawPath(bubble, Paint()..color = AppColors.lavender);
    _drawDot(canvas, center, _dotRadius(radius));
  }

  double _radius(Size size) => (size.width - tail) / 2;

  double _dotRadius(double radius) {
    final t = value.clamp(0.0, 1.0);
    return lerpDouble(_minDot, radius * _maxDotOfRadius, t)!;
  }

  Path _bubblePath(Offset center, double radius) {
    final circle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    return Path.combine(PathOperation.union, circle, _tailPath(radius));
  }

  Path _tailPath(double radius) {
    final baseX = tail + radius * 0.5;
    final halfWidth = radius * _tailWidthOfRadius;
    return Path()
      ..moveTo(0, radius)
      ..lineTo(baseX, radius - halfWidth)
      ..lineTo(baseX, radius + halfWidth)
      ..close();
  }

  void _drawDot(Canvas canvas, Offset center, double dot) {
    canvas.drawCircle(center, dot, Paint()..color = dotColor);
    if (dot <= _minDotForGloss) return;
    _drawGloss(canvas, center, dot);
  }

  /// Small highlight at the top-left so the dot looks like a shiny bead.
  void _drawGloss(Canvas canvas, Offset center, double dot) {
    final spot = center.translate(-dot * 0.35, -dot * 0.35);
    canvas.drawCircle(spot, dot * 0.28, Paint()..color = _glossColor);
  }

  @override
  bool shouldRepaint(SizeBubblePainter oldDelegate) {
    if (oldDelegate.value != value) return true;
    if (oldDelegate.dotColor != dotColor) return true;
    return oldDelegate.tail != tail;
  }
}
