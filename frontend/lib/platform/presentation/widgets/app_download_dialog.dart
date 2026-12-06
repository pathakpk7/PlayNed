import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../../services/app_download_service.dart';
import 'playned_components.dart';
import 'playned_glyph.dart';
import 'playned_motion_primitives.dart';

/// Claymorphic + Skeuomorphic Device Installer & App Download Modal.
/// Applies Hick's Law (3 clear targets), Doherty Threshold (<300ms transition),
/// and Peak-End Rule (celebratory install confirmation state).
class AppDownloadDialog extends StatefulWidget {
  final AppDownloadTarget? initialTarget;

  const AppDownloadDialog({super.key, this.initialTarget});

  static Future<void> show(
    BuildContext context, {
    AppDownloadTarget? initialTarget,
  }) {
    return showDialog(
      context: context,
      builder: (_) => AppDownloadDialog(initialTarget: initialTarget),
    );
  }

  @override
  State<AppDownloadDialog> createState() => _AppDownloadDialogState();
}

class _AppDownloadDialogState extends State<AppDownloadDialog> {
  late AppDownloadTarget _selectedTarget;
  bool _isProcessing = false;
  AppInstallOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    _selectedTarget = widget.initialTarget ?? AppDownloadTarget.androidPackage;
  }

  AppDownloadPackageInfo get _activePackage => AppDownloadService.targets.firstWhere(
        (t) => t.target == _selectedTarget,
        orElse: () => AppDownloadService.targets.first,
      );

  Future<void> _handleDownloadOrInstall() async {
    setState(() => _isProcessing = true);
    final outcome =
        await AppDownloadService.installOrDownloadBundle(_activePackage);
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _activePackage;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          padding: const EdgeInsets.all(PlayNedTokens.space24),
          decoration: PlayNedTokens.skeuoBezelDecoration(
            accent: PlayNedTokens.brandGold,
            radius: PlayNedTokens.radiusXl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: PlayNedTokens.clayDecoration(
                        color: PlayNedTokens.brandGold,
                        accentRim: Colors.white,
                        radius: PlayNedTokens.radiusSm,
                        depth: 4,
                      ),
                      child: const PlayNedGlyph(
                        PlayNedIconType.downloadApp,
                        color: PlayNedTokens.textInverse,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Download PlayNed App',
                            style: PlayNedTokens.gameTitle.copyWith(fontSize: 22),
                          ),
                          Text(
                            'Opens a dedicated game-only arcade launcher on your device',
                            style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const PlayNedGlyph(PlayNedIconType.close,
                          size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),

                const SizedBox(height: PlayNedTokens.space20),

                // Hick's Law: Recessed neumorphic platform switcher (3 choices)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: PlayNedTokens.neuDecoration(
                    recessed: true,
                    radius: PlayNedTokens.radiusMd,
                  ),
                  child: Row(
                    children: AppDownloadService.targets.map((item) {
                      final selected = item.target == _selectedTarget;
                      final glyph = item.target == AppDownloadTarget.androidPackage
                          ? PlayNedIconType.android
                          : (item.target == AppDownloadTarget.pwaInstall
                              ? PlayNedIconType.mobileInstall
                              : PlayNedIconType.desktop);
                      final shortLabel = item.target == AppDownloadTarget.androidPackage
                          ? 'Android'
                          : (item.target == AppDownloadTarget.pwaInstall
                              ? 'Web App'
                              : 'Desktop');

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                            onTap: () => setState(() {
                              _selectedTarget = item.target;
                              _outcome = null;
                            }),
                            child: AnimatedContainer(
                              duration: PlayNedTokens.animDoherty,
                              curve: PlayNedTokens.animSlowInOut,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 8),
                              decoration: selected
                                  ? PlayNedTokens.clayDecoration(
                                      color: PlayNedTokens.brandGold,
                                      accentRim: Colors.white,
                                      radius: PlayNedTokens.radiusSm,
                                      depth: 3,
                                    )
                                  : null,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  PlayNedGlyph(
                                    glyph,
                                    size: 16,
                                    color: selected
                                        ? PlayNedTokens.textInverse
                                        : PlayNedTokens.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      shortLabel,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.fredoka(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? PlayNedTokens.textInverse
                                            : PlayNedTokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: PlayNedTokens.space16),

                // Arc transition between selected package cards
                ArcMotionSwitcher(
                  arcHeight: 10,
                  child: Container(
                    key: ValueKey(_selectedTarget),
                    padding: const EdgeInsets.all(PlayNedTokens.space16),
                    decoration: PlayNedTokens.clayDecoration(
                      color: PlayNedTokens.surfaceElevated,
                      accentRim: PlayNedTokens.brandElectric,
                      radius: PlayNedTokens.radiusMd,
                      depth: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                active.title,
                                style: GoogleFonts.fredoka(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PlayNedTokens.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: PlayNedTokens.neuDecoration(
                                recessed: true,
                                radius: PlayNedTokens.radiusPill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SkeuoLedIndicator(
                                      color: PlayNedTokens.sageGreen, size: 7),
                                  const SizedBox(width: 6),
                                  Text(
                                    active.version,
                                    style: GoogleFonts.fredoka(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: PlayNedTokens.sageGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          active.packageSpec,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: PlayNedTokens.brandElectric,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...active.steps.asMap().entries.map((e) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  margin: const EdgeInsets.only(right: 10, top: 1),
                                  decoration: BoxDecoration(
                                    color: PlayNedTokens.brandGold.withOpacity(0.18),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: PlayNedTokens.brandGold, width: 1.5),
                                  ),
                                  child: Text(
                                    '${e.key + 1}',
                                    style: GoogleFonts.fredoka(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: PlayNedTokens.brandGold,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    e.value,
                                    style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: PlayNedTokens.space16),

                // Peak-End Feedback once triggered!
                if (_outcome != null) ...[
                  PeakEndCelebrationCard(
                    title: switch (_outcome!) {
                      AppInstallOutcome.installedNativePwa =>
                        'PlayNed Installed on Your Device!',
                      AppInstallOutcome.alreadyInstalled =>
                        'PlayNed App Ready to Launch!',
                      AppInstallOutcome.manualInstructions =>
                        'Install via Browser Menu or Home Screen',
                    },
                    subtitle: switch (_outcome!) {
                      AppInstallOutcome.installedNativePwa =>
                        'Launch PlayNed from your Home Screen or App Launcher for the dedicated game-only mode.',
                      AppInstallOutcome.alreadyInstalled =>
                        'Open the game-only PlayNed Arcade Launcher right below.',
                      AppInstallOutcome.manualInstructions =>
                        'Use Chrome/Edge "Install PlayNed" in the address bar (or Safari Share → Add to Home Screen), or open Game-Only App Mode now.',
                    },
                    glyph: PlayNedIconType.celebrate,
                    accent: PlayNedTokens.sageGreen,
                  )
                      .animate()
                      .scale(
                        begin: const Offset(0.92, 0.92),
                        end: const Offset(1, 1),
                        duration: PlayNedTokens.animFollowThrough,
                        curve: PlayNedTokens.animOvershoot,
                      )
                      .fadeIn(duration: PlayNedTokens.animMicro),
                  const SizedBox(height: PlayNedTokens.space12),
                  PlayNedButton(
                    label: 'Open Game-Only App Launcher',
                    glyph: PlayNedIconType.play,
                    variant: PlayNedButtonVariant.outlined,
                    customAccent: PlayNedTokens.brandElectric,
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.go('/app');
                    },
                  ),
                  const SizedBox(height: PlayNedTokens.space16),
                ],

                // Von Restorff Primary Action
                Row(
                  children: [
                    Expanded(
                      child: PlayNedButton(
                        label: 'Close',
                        variant: PlayNedButtonVariant.secondary,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: PlayNedButton(
                        label: _outcome != null
                            ? 'Open Game Launcher'
                            : 'Install / Get App',
                        glyph: _outcome != null
                            ? PlayNedIconType.play
                            : PlayNedIconType.downloadApp,
                        variant: PlayNedButtonVariant.primary,
                        customAccent: PlayNedTokens.brandGold,
                        isLoading: _isProcessing,
                        onPressed: _outcome != null
                            ? () {
                                Navigator.of(context).pop();
                                context.go('/app');
                              }
                            : _handleDownloadOrInstall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .scale(
          alignment: Alignment.center,
          begin: const Offset(0.9, 0.9),
          end: const Offset(1, 1),
          duration: PlayNedTokens.animDoherty,
          curve: PlayNedTokens.animOvershoot,
        )
        .fadeIn(duration: PlayNedTokens.animMicro);
  }
}
