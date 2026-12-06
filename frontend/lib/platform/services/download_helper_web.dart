import 'dart:js_interop';

@JS('triggerPlayNedInstall')
external JSPromise<JSBoolean>? _jsTriggerInstall();

@JS('getPlayNedInstallStatus')
external JSString? _jsGetInstallStatus();

Future<bool> triggerWebPwaInstallImpl() async {
  try {
    final promise = _jsTriggerInstall();
    if (promise == null) return false;
    final res = await promise.toDart;
    return res.toDart;
  } catch (_) {
    return false;
  }
}

String getWebInstallStatusImpl() {
  try {
    return _jsGetInstallStatus()?.toDart ?? 'manual_browser';
  } catch (_) {
    return 'manual_browser';
  }
}

bool get isWebPlatformImpl => true;
