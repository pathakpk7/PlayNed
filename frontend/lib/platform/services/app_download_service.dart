import 'download_helper_stub.dart'
    if (dart.library.js_interop) 'download_helper_web.dart';

enum AppDownloadTarget {
  pwaInstall,
  androidPackage,
  desktopApp,
}

enum AppInstallOutcome {
  installedNativePwa,
  alreadyInstalled,
  manualInstructions,
}

class AppDownloadPackageInfo {
  final AppDownloadTarget target;
  final String title;
  final String subtitle;
  final String version;
  final String packageSpec;
  final List<String> steps;

  const AppDownloadPackageInfo({
    required this.target,
    required this.title,
    required this.subtitle,
    required this.version,
    required this.packageSpec,
    required this.steps,
  });
}

class AppDownloadService {
  static const String currentVersion = 'v1.5.0';

  static const List<AppDownloadPackageInfo> targets = [
    AppDownloadPackageInfo(
      target: AppDownloadTarget.androidPackage,
      title: 'Android App (APK / Home Screen)',
      subtitle: 'Install PlayNed onto Android phones & tablets',
      version: currentVersion,
      packageSpec: 'Android Chrome WebAPK & Native APK Build Support',
      steps: [
        'In Android Chrome, tap Install / Get App below (or open Chrome ⋮ Menu → "Add to Home screen" → "Install") to install PlayNed as a real Android app with its own launcher icon.',
        'For a sideloadable `.apk` / Play Store `.aab` package: build from source with `flutter build apk --release` in `frontend/`.',
        'Opens straight into the game-only PlayNed Arcade Launcher (`/?mode=app`)—never a copy of the marketing website.',
      ],
    ),
    AppDownloadPackageInfo(
      target: AppDownloadTarget.pwaInstall,
      title: 'Instant Device App (PWA)',
      subtitle: 'Works on Android Chrome, iOS Safari & Edge',
      version: currentVersion,
      packageSpec: 'Offline-Ready Game-Only Standalone App',
      steps: [
        'Tap Install / Get App below to trigger your browser\'s built-in standalone app installer.',
        'On iPhone/iPad Safari: tap Share → "Add to Home Screen". On Chrome/Edge: click the Install icon in the address bar.',
        'Launches directly into PlayNed Game Hub (`/?mode=app`) focused strictly on playing games.',
      ],
    ),
    AppDownloadPackageInfo(
      target: AppDownloadTarget.desktopApp,
      title: 'Desktop Standalone App',
      subtitle: 'Windows / macOS / Linux Dedicated App Window',
      version: currentVersion,
      packageSpec: 'Standalone App Window • 60 FPS Hardware Canvas',
      steps: [
        'In Chrome or Edge on desktop, tap Install / Get App (or click the Install icon in the address bar / ⋮ → "Cast, save, and share" → "Install PlayNed") to add PlayNed to your Start Menu / Dock.',
        'You can also compile a native desktop binary locally via `flutter build windows --release` (or `macos`/`linux`).',
        'Opens in its own standalone game launcher window (`/?mode=app`) with zero browser tabs.',
      ],
    ),
  ];

  static bool get isWebPlatform => isWebPlatformImpl;

  static String get installStatus => getWebInstallStatusImpl();

  /// Triggers the real browser/OS app installation prompt when available.
  /// Never writes or downloads dummy `.json` files.
  static Future<AppInstallOutcome> installOrDownloadBundle(
    AppDownloadPackageInfo info,
  ) async {
    final status = getWebInstallStatusImpl();
    if (status == 'already_installed' || status == 'native') {
      return AppInstallOutcome.alreadyInstalled;
    }

    final accepted = await triggerWebPwaInstallImpl();
    if (accepted) {
      return AppInstallOutcome.installedNativePwa;
    }

    return AppInstallOutcome.manualInstructions;
  }
}
