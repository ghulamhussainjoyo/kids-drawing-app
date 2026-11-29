import 'dart:ui';

/// A closed, independently paintable part of an artwork.
///
/// [path] is the raw region shape in artwork coordinates (for hit-testing,
/// outlines, edge sampling). The [clipPath] is computed lazily by the engine
/// — it subtracts every region in front so paint clips correctly.
class DrawingRegion {
  DrawingRegion({
    required this.id,
    required this.name,
    required this.path,
  });

  final String id;
  final String name;
  final Path path;

  Path? _clipPath;
  bool _clipComputed = false;

  bool get hasClipPath => _clipComputed;

  Path get clipPath => _clipComputed ? _clipPath! : path;

  void setClipPath(Path clip) {
    _clipPath = clip;
    _clipComputed = true;
  }
}
