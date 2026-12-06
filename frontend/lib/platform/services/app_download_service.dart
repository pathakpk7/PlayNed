import 'dart:convert';
import 'download_helper_stub.dart'
    if (dart.library.js_interop) 'download_helper_web.dart';

enum AppDownloadTarget {
  pwaInstall,
  androidPackage,
  desktopApp,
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
      title: 'Android App (APK / TWA)',
      subtitle: 'Play offline & online on Android phones and tablets',
      version: currentVersion,
      packageSpec: 'Android 8.0+ • Play Store & Direct APK Bundle Ready',
      steps: [
        'Tap Install / Download Package to fetch the PlayNed Android App Bundle manifest or trigger instant Android Home Screen app installation.',
        'For local Play Store / APK packaging: run `flutter build apk --release` in `frontend/` to generate `app-release.apk`.',
        'Opens straight into the game-only PlayNed Arcade Launcher—no marketing sections, just your games!',
      ],
    ),
    AppDownloadPackageInfo(
      target: AppDownloadTarget.pwaInstall,
      title: 'Instant Device App (PWA)',
      subtitle: 'Zero-Wait Install for Android Chrome, iOS Safari & Edge',
      version: currentVersion,
      packageSpec: 'Standalone Game-Only App Mode • < 5 MB Cache',
      steps: [
        'Click Install on Device now to trigger the browser standalone installer.',
        'On iOS Safari: tap Share → "Add to Home Screen". On Chrome/Edge: click the Install icon in the address bar.',
        'Launches directly into PlayNed Game Hub (`/?mode=app`), focused strictly on your games and matches.',
      ],
    ),
    AppDownloadPackageInfo(
      target: AppDownloadTarget.desktopApp,
      title: 'Desktop Arcade App',
      subtitle: 'Windows 11 / macOS / Linux Standalone Window',
      version: currentVersion,
      packageSpec: 'Desktop Game-Only App • 60 FPS Hardware Canvas',
      steps: [
        'Install directly into your OS app launcher via Chrome/Edge standalone desktop app mode, or build natively via `flutter build windows --release`.',
        'Launch PlayNed from Start Menu / Dock as a dedicated game library with zero website clutter.',
        'Host 1–6 player rooms smoothly on large displays.',
      ],
    ),
  ];

  static bool get isWebPlatform => isWebPlatformImpl;

  static Future<bool> installOrDownloadBundle(AppDownloadPackageInfo info) async {
    final triggeredNativePwa = await triggerWebPwaInstallImpl();
    if (!triggeredNativePwa) {
      final manifestPayload = const JsonEncoder.withIndent('  ').convert({
        'app': 'PlayNed Arcade Platform',
        'version': currentVersion,
        'target': info.target.name,
        'packageSpec': info.packageSpec,
        'features': [
          '15 Playable Strategy, Board, Party, Word & Sports Games',
          'Offline Local Pass & Play + Adaptive AI + Live Online Rooms',
          'Paper-and-Pencil 1-25 Bingo, Hand Cricket 0-6, Quoridor, Hangman & more',
        ],
        'installSteps': info.steps,
      });
      downloadTextAssetImpl('playned-${info.target.name}-$currentVersion.json', manifestPayload);
    }
    return triggeredNativePwa;
  }
}
