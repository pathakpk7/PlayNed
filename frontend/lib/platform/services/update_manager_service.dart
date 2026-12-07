import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangman_reimagined/core/config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'update_helper_stub.dart'
    if (dart.library.js_interop) 'update_helper_web.dart';

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  mandatoryRequired,
  updating,
  readyToRestart,
  failed,
}

final updateManagerProvider = ChangeNotifierProvider<UpdateManagerService>((ref) {
  final svc = UpdateManagerService();
  svc.init();
  return svc;
});

/// Centralized PlayNed Update Manager shared across all games on the platform.
class UpdateManagerService extends ChangeNotifier {
  static const String installedVersion = '1.5.0';
  static const String _prefAutoCheck = 'playned_update_auto_check';
  static const String _prefDismissedVersion = 'playned_update_dismissed_ver';
  static const String _prefLastChecked = 'playned_update_last_checked';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
    ),
  );

  UpdateStatus _status = UpdateStatus.idle;
  String _latestVersion = installedVersion;
  bool _isMandatory = false;
  bool _isCompatible = true;
  bool _autoCheckEnabled = true;
  bool _isMatchActive = false;
  String? _dismissedVersion;
  DateTime? _lastCheckedAt;
  String? _errorMessage;
  Map<String, dynamic>? _latestRelease;
  Map<String, dynamic>? _platformDelivery;
  List<Map<String, dynamic>> _releases = [];

  UpdateStatus get status => _status;
  String get latestVersion => _latestVersion;
  bool get isMandatory => _isMandatory;
  bool get isCompatible => _isCompatible;
  bool get autoCheckEnabled => _autoCheckEnabled;
  bool get isMatchActive => _isMatchActive;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get latestRelease => _latestRelease;
  Map<String, dynamic>? get platformDelivery => _platformDelivery;
  List<Map<String, dynamic>> get releases => _releases;

  bool get hasUpdate =>
      _status == UpdateStatus.updateAvailable ||
      _status == UpdateStatus.mandatoryRequired ||
      _status == UpdateStatus.readyToRestart;

  /// Never interrupt an active multiplayer or challenge match with update prompts.
  bool get shouldShowNotificationBanner =>
      hasUpdate &&
      !_isMatchActive &&
      (_isMandatory || _dismissedVersion != _latestVersion);

  String get currentPlatform {
    if (kIsWeb) return detectPlatformImpl();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'desktop';
    }
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _autoCheckEnabled = prefs.getBool(_prefAutoCheck) ?? true;
      _dismissedVersion = prefs.getString(_prefDismissedVersion);
      final ts = prefs.getString(_prefLastChecked);
      if (ts != null) _lastCheckedAt = DateTime.tryParse(ts);
    } catch (_) {}

    if (_autoCheckEnabled) {
      await checkForUpdates();
    }
  }

  void setMatchActive(bool active) {
    if (_isMatchActive == active) return;
    _isMatchActive = active;
    notifyListeners();
  }

  Future<void> setAutoCheck(bool enabled) async {
    _autoCheckEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefAutoCheck, enabled);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> remindMeLater() async {
    if (_isMandatory) return;
    _dismissedVersion = _latestVersion;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefDismissedVersion, _latestVersion);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> checkForUpdates({String? overrideInstalledVersion}) async {
    _status = UpdateStatus.checking;
    _errorMessage = null;
    notifyListeners();

    final currentVer = overrideInstalledVersion ?? installedVersion;
    try {
      final res = await _dio.get('/updates/check', queryParameters: {
        'current_version': currentVer,
        'platform': currentPlatform,
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      _latestVersion = data['latest_version']?.toString() ?? installedVersion;
      _isMandatory = data['is_mandatory'] == true;
      _isCompatible = data['is_compatible'] != false;
      _latestRelease = data['latest_release'] != null
          ? Map<String, dynamic>.from(data['latest_release'] as Map)
          : null;
      _platformDelivery = data['platform_delivery'] != null
          ? Map<String, dynamic>.from(data['platform_delivery'] as Map)
          : null;
      _releases = (data['releases'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final available = data['update_available'] == true;
      _status = available
          ? (_isMandatory ? UpdateStatus.mandatoryRequired : UpdateStatus.updateAvailable)
          : UpdateStatus.upToDate;
      _lastCheckedAt = DateTime.now();

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefLastChecked, _lastCheckedAt!.toIso8601String());
      } catch (_) {}
    } catch (e) {
      _status = UpdateStatus.failed;
      _errorMessage = 'Unable to reach PlayNed update service.';
    }
    notifyListeners();
  }

  /// Applies safe platform-appropriate update when user accepts Update Now.
  /// Never forces silent installs on restricted mobile/desktop OSes.
  Future<bool> applyUpdateNow() async {
    if (_isMatchActive) {
      _errorMessage = 'Finish your active match before applying an update.';
      notifyListeners();
      return false;
    }

    _status = UpdateStatus.updating;
    _errorMessage = null;
    notifyListeners();

    if (kIsWeb) {
      final applied = await applyWebUpdateImpl();
      _status = applied ? UpdateStatus.readyToRestart : UpdateStatus.updateAvailable;
      notifyListeners();
      return applied;
    }

    // Native Android/iOS/Desktop: surface official store / release guidance without fabricating silent install
    _status = UpdateStatus.updateAvailable;
    notifyListeners();
    return false;
  }
}
