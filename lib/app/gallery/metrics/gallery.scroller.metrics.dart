import 'package:flutter/widgets.dart';
import 'package:kids_drawing_flutter/app/gallery/widgets/gallery.back.button.dart';

/// Widths and scroll offsets of the gallery's horizontal scroller.
///
/// Every genre's width is measured once per build, so reading the scroll
/// position never walks the artwork lists again.
@immutable
class GalleryScrollerMetrics {
  /// Genre slugs, in the order they scroll past.
  final List<String> sectionIds;

  /// Width each genre's grid takes, by slug.
  final Map<String, double> sectionWidths;

  /// Breathing room around each genre's grid.
  static const double gridPadding = 32;

  /// Space above the back button. Nothing below it, so the artworks sit
  /// straight under the bar.
  static const double topBarPadding = 12;

  /// The top bar is as tall as the button it holds, plus the space above it.
  static const double topBarHeight = GalleryBackButton.size + topBarPadding;

  const GalleryScrollerMetrics._({
    required this.sectionIds,
    required this.sectionWidths,
  });

  /// Measures every genre against the height left under the top bar.
  factory GalleryScrollerMetrics.of(
    BuildContext context, {
    required List<String> sectionIds,
    required int Function(String sectionId) artworkCount,
  }) {
    final gridHeight = MediaQuery.sizeOf(context).height - topBarHeight;
    final widths = <String, double>{};
    for (final sectionId in sectionIds) {
      widths[sectionId] = _widthFor(artworkCount(sectionId), gridHeight);
    }
    return GalleryScrollerMetrics._(
      sectionIds: sectionIds,
      sectionWidths: Map.unmodifiable(widths),
    );
  }

  double widthOf(String sectionId) {
    return sectionWidths[sectionId] ?? 0;
  }

  /// Scroll offset that brings [sectionId] to the start of the screen. An id
  /// that is not a section, such as `coloring-arts`, starts at the beginning.
  double offsetOf(String sectionId) {
    var offset = 0.0;
    for (final id in sectionIds) {
      if (id == sectionId) {
        return offset;
      }
      offset = offset + widthOf(id);
    }
    return 0;
  }

  /// Artworks stack two to a column, so a genre is one column wider per
  /// pair of them.
  static double _widthFor(int artworkCount, double gridHeight) {
    final padding = gridPadding * 2;
    final cellSize = (gridHeight - padding) / 2;
    return padding + _columnsFor(artworkCount) * cellSize;
  }

  /// An empty genre still takes one column, so it never collapses.
  static int _columnsFor(int artworkCount) {
    final columns = (artworkCount / 2).ceil();
    if (columns < 1) {
      return 1;
    }
    return columns;
  }
}
