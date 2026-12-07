import 'dart:js_interop';

@JS('applyPlayNedSwUpdate')
external JSPromise<JSBoolean>? _jsApplyUpdate();

Future<bool> applyWebUpdateImpl() async {
  try {
    final promise = _jsApplyUpdate();
    if (promise == null) return false;
    final res = await promise.toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}

String detectPlatformImpl() => 'pwa';
