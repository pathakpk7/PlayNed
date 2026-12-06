import 'package:flutter/foundation.dart';
import 'app_mode_helper_stub.dart'
    if (dart.library.js_interop) 'app_mode_helper_web.dart';

/// Distinguishes between browsing the PlayNed platform website and running
/// the downloaded/installed standalone PlayNed App.
class AppModeService {
  @visibleForTesting
  static bool? debugOverrideStandaloneApp;

  static bool get isStandaloneApp =>
      debugOverrideStandaloneApp ?? isStandaloneAppImpl();
}
