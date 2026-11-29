import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:kids_drawing_flutter/core/ui/button/press.button.dart';
import 'package:kids_drawing_flutter/core/ui/button/press.sound.dart';
import 'package:kids_drawing_flutter/types/genre/genre.model.dart';

/// Leaves the gallery. The button is the genre's own icon — a bell for
/// school, a sun for seasons — with the arrow sitting on it. It fades into
/// the next genre's icon as the artworks scroll past, like the backdrop.
class GalleryBackButton extends StatelessWidget {
  const GalleryBackButton({
    super.key,
    required this.genre,
    required this.nextGenre,
    required this.blend,
    required this.onPressed,
  });

  /// Genre on screen now. Null until the gallery has loaded.
  final GenreModel? genre;

  /// Genre being scrolled towards.
  final GenreModel? nextGenre;

  /// 0 fully on [genre], 1 fully on [nextGenre].
  final double blend;

  final VoidCallback onPressed;

  static const double size = 32;

  /// Icons live here, one per genre slug.
  static const String iconFolder = 'assets/gallery/back';

  static const Color _arrowColor = Color(0xFFFFF6E3);
  static const double _arrowFraction = 0.34;
  static const double _pressedScale = 0.92;

  @override
  Widget build(BuildContext context) {
    return PressButton(
      sound: PressSound.exit,
      onPressed: onPressed,
      builder: (context, pressed) =>
          Transform.scale(scale: _scale(pressed), child: _buildFace(context)),
    );
  }

  double _scale(bool pressed) {
    if (pressed) {
      return _pressedScale;
    }
    return 1;
  }

  Widget _buildFace(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [?_buildIcon(), _buildArrow(context)],
      ),
    );
  }

  /// Next genre underneath, current one fading off it.
  Widget? _buildIcon() {
    final current = genre;
    if (current == null) {
      return null;
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildGenreImage(nextGenre ?? current),
        Opacity(opacity: _currentOpacity(), child: _buildGenreImage(current)),
      ],
    );
  }

  double _currentOpacity() {
    return (1 - blend).clamp(0.0, 1.0);
  }

  Widget _buildGenreImage(GenreModel genre) {
    return Image.asset(
      '$iconFolder/${genre.id}.png',
      fit: BoxFit.contain,
      errorBuilder: (context, error, stack) => _buildFallback(genre),
    );
  }

  /// Until a genre has its own icon, its round picture stands in.
  Widget _buildFallback(GenreModel genre) {
    return ClipOval(
      child: Image(image: genre.imageProvider, fit: BoxFit.cover),
    );
  }

  Widget _buildArrow(BuildContext context) {
    return Icon(
      _arrowIcon(context),
      size: size * _arrowFraction,
      color: _arrowColor,
    );
  }

  /// The arrow points the way out: left in English, right in Arabic or Urdu.
  IconData _arrowIcon(BuildContext context) {
    if (Directionality.of(context) == TextDirection.rtl) {
      return Icons.arrow_forward_rounded;
    }
    return Icons.arrow_back_rounded;
  }
}
