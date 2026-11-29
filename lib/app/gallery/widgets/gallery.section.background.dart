import 'package:flutter/cupertino.dart';
import 'package:kids_drawing_flutter/types/gallery/gallery.section.spot.dart';

/// Reads the gallery scroller: which genre section is on screen, and how far
/// it has blended into the next one. The backdrop and the back button both
/// follow that one reading, so they change together.
class GallerySectionBackground {
  const GallerySectionBackground({
    required this.sectionIds,
    required this.sectionWidth,
  });

  final List<String> sectionIds;
  final double Function(String sectionId) sectionWidth;

  static const Color fallbackColor = Color(0xFF7EC8E3);

  /// Backdrop colour per genre slug.
  static const Map<String, Color> sectionColors = {
    'school': Color(0xFF7EC8E3),
    'animals': Color(0xFF7CB88B),
    'music': Color(0xFF8B7CB8),
    'transport': Color(0xFFE8C87C),
    'seasons': Color(0xFF81D4FA),
    'princes': Color(0xFFFF4D94),
    'fruit-garden': Color(0xFFFF8A3D),
  };

  /// Section under the middle of the screen, or null when nothing is loaded.
  GallerySectionSpot? spotAt({
    required double scrollOffset,
    required double screenWidth,
  }) {
    if (sectionIds.isEmpty) {
      return null;
    }
    final (index, offsetInSection) = _locate(scrollOffset, screenWidth);
    final sectionId = sectionIds[index];
    if (_isLast(index)) {
      return GallerySectionSpot(
        sectionId: sectionId,
        nextSectionId: sectionId,
        blend: 0,
      );
    }
    return GallerySectionSpot(
      sectionId: sectionId,
      nextSectionId: sectionIds[index + 1],
      blend: _blend(sectionId, offsetInSection, screenWidth),
    );
  }

  /// Backdrop colour at [spot], mid-fade between two sections.
  Color colorFor(GallerySectionSpot? spot) {
    if (spot == null) {
      return fallbackColor;
    }
    final from = _colorOf(spot.sectionId);
    final to = _colorOf(spot.nextSectionId);
    return Color.lerp(from, to, spot.blend)!;
  }

  /// Walks the sections to the screen centre, returning the section's index
  /// and how far into it the centre falls.
  (int, double) _locate(double scrollOffset, double screenWidth) {
    var offset = scrollOffset + screenWidth / 2;
    var index = 0;
    while (!_isLast(index)) {
      final width = sectionWidth(sectionIds[index]);
      if (offset < width) {
        break;
      }
      offset = offset - width;
      index = index + 1;
    }
    return (index, offset);
  }

  /// The fade starts one screen before the section ends, so the change lands
  /// as the next section comes into view.
  double _blend(String sectionId, double offsetInSection, double screenWidth) {
    final width = sectionWidth(sectionId);
    final fadeStart = _fadeStart(width, screenWidth);
    final fadeLength = width - fadeStart;
    if (fadeLength <= 0) {
      return 0;
    }
    if (offsetInSection < fadeStart) {
      return 0;
    }
    return ((offsetInSection - fadeStart) / fadeLength).clamp(0.0, 1.0);
  }

  double _fadeStart(double width, double screenWidth) {
    final start = width - screenWidth;
    if (start < 0) {
      return 0;
    }
    return start;
  }

  Color _colorOf(String sectionId) {
    return sectionColors[sectionId] ?? fallbackColor;
  }

  bool _isLast(int index) {
    return index == sectionIds.length - 1;
  }
}
