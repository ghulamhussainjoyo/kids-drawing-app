import 'package:flutter/material.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.colors.dart';

/// Vertical brush-size slider: lavender track above the handle, purple
/// taper below it, and the handle bar on top.
class SizeSliderPainter extends CustomPainter {
  const SizeSliderPainter({required this.handle});

  /// Handle position as a fraction of the height, 0 = top.
  final double handle;

  static const _barOuter = Color(0xFFB991F5);
  static const _barInner = Color(0xFF6A28CF);

  // Horizontal layout, as fractions of the width.
  static const _trackLeft = 0.2;
  static const _trackRight = 0.8;
  static const _tipLeft = 0.4;
  static const _tipRight = 0.6;
  static const _barLeft = 0.06;

  /// Right edge of the handle bar; the bubble's tail starts here.
  static const barRight = 0.94;

  // Vertical layout, as fractions of the height.
  static const _barHalfHeight = 0.03;
  static const _barBorder = 0.012;
  static const _trackOverlap = 0.02;
  static const _tipStart = 0.95;

  @override
  void paint(Canvas canvas, Size size) {
    _drawTrack(canvas, size);
    _drawTaper(canvas, size);
    _drawHandleBar(canvas, size);
  }

  double _handleY(Size size) => size.height * handle;

  void _drawTrack(Canvas canvas, Size size) {
    final w = size.width;
    final bottom = _handleY(size) + size.height * _trackOverlap;
    final corner = Radius.circular(w * 0.3);
    final track = RRect.fromRectAndCorners(
      Rect.fromLTRB(w * _trackLeft, 0, w * _trackRight, bottom),
      topLeft: corner,
      topRight: corner,
    );
    canvas.drawRRect(track, Paint()..color = AppColors.lavender);
  }

  void _drawTaper(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final top = _handleY(size);
    final taper = Path()
      ..moveTo(w * _trackLeft, top)
      ..lineTo(w * _trackRight, top)
      ..lineTo(w * _tipRight, h * _tipStart)
      ..quadraticBezierTo(w * 0.5, h, w * _tipLeft, h * _tipStart)
      ..close();
    canvas.drawPath(taper, Paint()..color = AppColors.purple);
  }

  void _drawHandleBar(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final y = _handleY(size);
    final half = h * _barHalfHeight;
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * _barLeft, y - half, w * barRight, y + half),
      Radius.circular(half),
    );
    canvas.drawRRect(bar, Paint()..color = _barOuter);
    canvas.drawRRect(bar.deflate(h * _barBorder), Paint()..color = _barInner);
  }

  @override
  bool shouldRepaint(SizeSliderPainter oldDelegate) {
    return oldDelegate.handle != handle;
  }
}
