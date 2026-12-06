import 'dart:js_interop';

@JS('getPlayNedInstallStatus')
external JSString? _jsGetInstallStatus();

bool isStandaloneAppImpl() {
  if (Uri.base.queryParameters['mode'] == 'app') {
    return true;
  }
  try {
    return _jsGetInstallStatus()?.toDart == 'already_installed';
  } catch (_) {
    return false;
  }
}
