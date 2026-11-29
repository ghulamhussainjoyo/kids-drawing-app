import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// The little buzz under a tap, and one steady buzz for as long as a stroke
/// is being drawn.
///
/// Flutter's HapticFeedback only fires single taps, which feel like jolts in
/// a row, so the stroke buzz is one continuous vibration from finger down to
/// finger up (Core Haptics on iOS, a one-shot VibrationEffect on Android).
class TouchHaptics {
  /// shortcut: a stroke longer than this goes quiet (iOS caps one continuous
  /// event at 30 s); loop it if kids ever draw that long without lifting.
  static const _strokeBuzzMs = 30000;

  /// Gentle but clearly felt, 0–255.
  static const _strokeAmplitude = 90;

  /// Low sharpness keeps the iOS buzz soft and rumbly rather than clicky.
  static const _strokeSharpness = 0.2;

  bool _enabled = true;
  bool _buzzing = false;

  void setEnabled(bool value) {
    _enabled = value;
    if (!value) strokeEnded();
  }

  /// A button went down.
  void tap() {
    if (!_enabled) {
      return;
    }
    HapticFeedback.selectionClick();
  }

  /// Something was picked from a list.
  void select() {
    if (!_enabled) {
      return;
    }
    HapticFeedback.selectionClick();
  }

  void strokeBegan(Offset point) {
    if (!_enabled) {
      return;
    }
    _buzzing = true;
    Vibration.vibrate(
      duration: _strokeBuzzMs,
      amplitude: _strokeAmplitude,
      sharpness: _strokeSharpness,
    );
  }

  void strokeEnded() {
    if (!_buzzing) {
      return;
    }
    _buzzing = false;
    Vibration.cancel();
  }
}
