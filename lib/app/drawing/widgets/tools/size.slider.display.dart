import 'package:flutter/material.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/tools/size.bubble.painter.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/tools/size.slider.painter.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.colors.dart';
import 'package:kids_drawing_flutter/state/setting/setting.view-model.dart';
import 'package:provider/provider.dart';

/// Vertical brush-size slider. While it is dragged, a bubble beside the
/// handle previews the brush size, then fades out on release.
class SizeSliderDisplay extends StatefulWidget {
  const SizeSliderDisplay({
    super.key,
    required this.width,
    required this.height,
    required this.value,
    this.brushColor = AppColors.purple,
    this.onChanged,
  });

  final double width;
  final double height;

  /// 0 = bottom (thin), 1 = top (thick).
  final double value;
  final Color brushColor;
  final ValueChanged<double>? onChanged;

  @override
  State<SizeSliderDisplay> createState() => _SizeSliderDisplayState();
}

class _SizeSliderDisplayState extends State<SizeSliderDisplay> {
  static const _fadeOut = Duration(milliseconds: 250);
  static const _minHandle = 0.08;
  static const _maxHandle = 0.88;
  static const _bubbleOfWidth = 1.9;
  static const _tailOfBubble = 0.22;
  static const _bubbleGap = 2.0;

  final _link = LayerLink();
  final _bubble = OverlayPortalController();
  bool _dragging = false;

  /// Handle position from the top, kept off both ends so the bar stays visible.
  double get _handle => (1.0 - widget.value).clamp(_minHandle, _maxHandle);

  double get _bubbleSize => widget.width * _bubbleOfWidth;

  // ---------------------------------------------------------------- dragging

  void _onDragStart(DragStartDetails _) {
    _bubble.show();
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    final next = widget.value - details.delta.dy / widget.height;
    onChanged(next.clamp(0.0, 1.0));
  }

  void _onDragEnd(DragEndDetails _) => _onDragStop();

  void _onDragStop() => setState(() => _dragging = false);

  // ------------------------------------------------------------------ bubble

  /// Shows at once while dragging, fades out after release.
  double get _bubbleOpacity {
    if (_dragging) return 1;
    return 0;
  }

  Duration get _bubbleFade {
    if (_dragging) return Duration.zero;
    return _fadeOut;
  }

  void _onFadeEnd() {
    if (_dragging) return;
    _bubble.hide();
  }

  /// Puts the bubble's tail tip just right of the handle bar.
  Offset get _bubbleOffset {
    final handleY = widget.height * _handle;
    final x = widget.width * SizeSliderPainter.barRight + _bubbleGap;
    return Offset(x, handleY - _bubbleSize / 2);
  }

  Widget _buildBubble(BuildContext context) {
    final size = _bubbleSize;
    final tail = size * _tailOfBubble;
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        offset: _bubbleOffset,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: _bubbleOpacity,
            duration: _bubbleFade,
            onEnd: _onFadeEnd,
            child: CustomPaint(
              size: Size(size + tail, size + SizeBubblePainter.lip),
              painter: SizeBubblePainter(
                value: widget.value,
                dotColor: widget.brushColor,
                tail: tail,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ slider

  Widget _buildSlider(BuildContext context) {
    final label = context.read<SettingViewModel>().t('drawing.brush_size');
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: CustomPaint(
        size: Size(widget.width, widget.height),
        painter: SizeSliderPainter(handle: _handle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _bubble,
      overlayChildBuilder: _buildBubble,
      child: GestureDetector(
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        onVerticalDragCancel: _onDragStop,
        child: CompositedTransformTarget(
          link: _link,
          child: _buildSlider(context),
        ),
      ),
    );
  }
}
