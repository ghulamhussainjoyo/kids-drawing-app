import 'dart:ui' as ui;

import '../../types/brush.type.dart';
import '../../types/drawing.stroke.dart';
import '../engine/dab.tip.dart';
import '../engine/stroke.dabber.dart';
import 'drawing.tool.dart';
import 'marker.drawing.tool.dart';
import 'marker.textures.dart';

/// Rubs paint away with a crisp round tip, back to the paper.
///
/// shortcut: erases by painting paper white (same as LayerManager's paper);
/// switch to dstOut on the paint image if the paper ever stops being plain white.
class EraserTool extends DrawingTool {
  EraserTool() : textures = MarkerTextures(softEdge: MarkerTool.crispEdge);

  final MarkerTextures textures;

  static const ui.Color paper = ui.Color(0xFFFFFFFF);

  @override
  BrushType get type => BrushType.eraser;

  @override
  DabTip get tip => MarkerTool.markerTip;

  @override
  StrokeDabber createDabber(DrawingStroke stroke) {
    return StrokeDabber(
      tip: tip,
      width: stroke.brush.size,
      seed: stroke.seed,
      colorAt: (_) => paper,
    );
  }

  @override
  void paint(ui.Canvas canvas, StrokeDabber dabber) {
    if (dabber.isEmpty) return;
    stampDabs(canvas, textures.tips, dabber);
  }

  @override
  void dispose() {
    textures.dispose();
  }
}
