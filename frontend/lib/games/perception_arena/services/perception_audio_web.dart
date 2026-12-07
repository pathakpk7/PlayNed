import 'dart:js_interop';

@JS('playNedTone')
external void _jsPlayNedTone(JSNumber freq, JSNumber durationMs, JSString wave, JSNumber gain);

void playToneWebImpl(double frequencyHz, int durationMs, {String wave = 'sine', double gain = 0.14}) {
  try {
    _jsPlayNedTone(frequencyHz.toJS, durationMs.toJS, wave.toJS, gain.toJS);
  } catch (_) {}
}

bool get isAudioSupportedImpl => true;
