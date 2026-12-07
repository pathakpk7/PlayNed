import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'perception_audio_stub.dart'
    if (dart.library.js_interop) 'perception_audio_web.dart';

final perceptionPreferencesProvider =
    ChangeNotifierProvider<PerceptionPreferences>((ref) => PerceptionPreferences());

class PerceptionPreferences extends ChangeNotifier {
  bool soundEnabled = true;
  bool ambienceEnabled = false;
  bool reducedMotion = false;
  bool accessibleLabels = false;

  void toggleSound() {
    soundEnabled = !soundEnabled;
    notifyListeners();
  }

  void toggleAmbience() {
    ambienceEnabled = !ambienceEnabled;
    notifyListeners();
  }

  void toggleReducedMotion() {
    reducedMotion = !reducedMotion;
    notifyListeners();
  }

  void toggleAccessibleLabels() {
    accessibleLabels = !accessibleLabels;
    notifyListeners();
  }

  void playBeat({double freqHz = 520}) {
    if (!soundEnabled) return;
    HapticFeedback.selectionClick();
    playToneWebImpl(freqHz, 85, wave: 'triangle', gain: 0.18);
  }

  void playTap() {
    if (!soundEnabled) return;
    HapticFeedback.lightImpact();
    playToneWebImpl(440, 65, wave: 'sine', gain: 0.14);
  }

  void playSuccess() {
    if (!soundEnabled) return;
    HapticFeedback.mediumImpact();
    playToneWebImpl(523.25, 110, wave: 'triangle', gain: 0.14);
    Future.delayed(const Duration(milliseconds: 90), () {
      if (soundEnabled) playToneWebImpl(659.25, 140, wave: 'triangle', gain: 0.14);
    });
  }

  void playError() {
    if (!soundEnabled) return;
    HapticFeedback.heavyImpact();
    playToneWebImpl(220, 180, wave: 'sawtooth', gain: 0.09);
  }

  bool get hasWebAudio => isAudioSupportedImpl;
}
