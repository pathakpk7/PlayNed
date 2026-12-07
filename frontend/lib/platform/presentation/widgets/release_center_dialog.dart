import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../../services/update_manager_service.dart';
import 'playned_components.dart';

/// Platform-wide Release Center Dashboard & Update Notification Dialog.
class ReleaseCenterDialog extends ConsumerWidget {
  const ReleaseCenterDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const ReleaseCenterDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mgr = ref.watch(updateManagerProvider);
    final release = mgr.latestRelease ?? {};
    final notes = List<String>.from(release['release_notes'] ?? const []);
    final delivery = mgr.platformDelivery ?? {};

    String statusLabel;
    Color statusColor;
    switch (mgr.status) {
      case UpdateStatus.checking:
        statusLabel = 'Checking for updates...';
        statusColor = PlayNedTokens.brandElectric;
        break;
      case UpdateStatus.upToDate:
        statusLabel = 'Up to Date';
        statusColor = PlayNedTokens.sageGreen;
        break;
      case UpdateStatus.updateAvailable:
        statusLabel = 'Update Available (v${mgr.latestVersion})';
        statusColor = PlayNedTokens.brandGold;
        break;
      case UpdateStatus.mandatoryRequired:
        statusLabel = 'Critical Update Required (v${mgr.latestVersion})';
        statusColor = PlayNedTokens.terracotta;
        break;
      case UpdateStatus.updating:
        statusLabel = 'Applying Update...';
        statusColor = PlayNedTokens.brandElectric;
        break;
      case UpdateStatus.readyToRestart:
        statusLabel = 'Update Applied — Reloading';
        statusColor = PlayNedTokens.sageGreen;
        break;
      case UpdateStatus.failed:
        statusLabel = 'Check Failed (Offline Mode)';
        statusColor = PlayNedTokens.textSecondary;
        break;
      case UpdateStatus.idle:
        statusLabel = 'Ready';
        statusColor = PlayNedTokens.textSecondary;
        break;
    }

    return Dialog(
      backgroundColor: PlayNedTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusXl),
        side: const BorderSide(color: PlayNedTokens.brandGold, width: 1.8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(PlayNedTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.system_update_alt_rounded,
                            color: PlayNedTokens.brandGold, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'PlayNed Release Center',
                            overflow: TextOverflow.ellipsis,
                            style: PlayNedTokens.gameTitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: PlayNedTokens.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PlayNedTokens.surfaceRecessed,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PlayNedTokens.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Installed: v${UpdateManagerService.installedVersion}',
                            style: GoogleFonts.fredoka(
                                fontSize: 15, color: PlayNedTokens.textPrimary)),
                        Text('Latest: v${mgr.latestVersion}',
                            style: GoogleFonts.fredoka(
                                fontSize: 15, color: PlayNedTokens.brandGold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Status: $statusLabel',
                      style: GoogleFonts.nunito(
                          fontSize: 13, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                    if (mgr.lastCheckedAt != null)
                      Text(
                        'Last checked: ${mgr.lastCheckedAt!.toLocal().toString().substring(0, 16)}',
                        style: GoogleFonts.nunito(
                            fontSize: 11.5, color: PlayNedTokens.textMuted),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Auto-check official releases',
                    style: PlayNedTokens.body.copyWith(fontSize: 13.5)),
                subtitle: Text('Only notifies on tagged production releases (never mid-match)',
                    style: PlayNedTokens.bodyMuted.copyWith(fontSize: 11.5)),
                value: mgr.autoCheckEnabled,
                activeColor: PlayNedTokens.brandGold,
                onChanged: (v) => ref.read(updateManagerProvider).setAutoCheck(v),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (notes.isNotEmpty) ...[
                        Text("WHAT'S NEW (v${mgr.latestVersion})",
                            style: PlayNedTokens.metadata.copyWith(color: PlayNedTokens.brandGold)),
                        const SizedBox(height: 6),
                        ...notes.map((n) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $n', style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5)),
                            )),
                      ],
                      if (delivery['instructions'] != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Delivery (${mgr.currentPlatform.toUpperCase()}): ${delivery['instructions']}',
                          style: PlayNedTokens.bodyMuted.copyWith(
                              fontSize: 12, color: PlayNedTokens.brandElectric),
                        ),
                      ],
                      if (mgr.releases.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text('RELEASE HISTORY',
                            style: PlayNedTokens.metadata.copyWith(color: PlayNedTokens.textSecondary)),
                        const SizedBox(height: 6),
                        ...mgr.releases.map((rel) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: PlayNedTokens.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'v${rel['version']} — ${rel['title'] ?? ''} (${rel['release_date'] ?? ''})',
                                    style: GoogleFonts.fredoka(
                                        fontSize: 13.5, color: PlayNedTokens.textPrimary),
                                  ),
                                  ...List<String>.from(rel['release_notes'] ?? const []).map(
                                    (n) => Text('  - $n',
                                        style: GoogleFonts.nunito(
                                            fontSize: 11.5, color: PlayNedTokens.textSecondary)),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  PlayNedButton(
                    label: 'Check Now',
                    variant: PlayNedButtonVariant.secondary,
                    onPressed: () => ref.read(updateManagerProvider).checkForUpdates(),
                  ),
                  if (mgr.hasUpdate && !mgr.isMandatory)
                    PlayNedButton(
                      label: 'Remind Later',
                      variant: PlayNedButtonVariant.outlined,
                      onPressed: () {
                        ref.read(updateManagerProvider).remindMeLater();
                        Navigator.pop(context);
                      },
                    ),
                  if (mgr.hasUpdate)
                    PlayNedButton(
                      label: 'Update Now',
                      variant: PlayNedButtonVariant.primary,
                      onPressed: () => ref.read(updateManagerProvider).applyUpdateNow(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Non-intrusive banner shown only when an official update is available AND no match is active.
class PlayNedUpdateBanner extends ConsumerWidget {
  const PlayNedUpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mgr = ref.watch(updateManagerProvider);
    if (!mgr.shouldShowNotificationBanner) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: PlayNedTokens.clayDecoration(
        color: PlayNedTokens.surfaceElevated,
        accentRim: mgr.isMandatory ? PlayNedTokens.terracotta : PlayNedTokens.brandGold,
        radius: PlayNedTokens.radiusMd,
        depth: 4,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.system_update_alt_rounded,
                color: mgr.isMandatory ? PlayNedTokens.terracotta : PlayNedTokens.brandGold,
                size: 20,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PLAYNED UPDATE AVAILABLE • v${mgr.latestVersion}',
                    style: GoogleFonts.fredoka(
                      fontSize: 13.5,
                      color: PlayNedTokens.textPrimary,
                    ),
                  ),
                  Text(
                    mgr.latestRelease?['title']?.toString() ?? 'New features and stability fixes',
                    style: PlayNedTokens.bodyMuted.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => ReleaseCenterDialog.show(context),
                child: Text('View Changelog',
                    style: GoogleFonts.nunito(color: PlayNedTokens.brandElectric, fontWeight: FontWeight.w700)),
              ),
              if (!mgr.isMandatory)
                TextButton(
                  onPressed: () => ref.read(updateManagerProvider).remindMeLater(),
                  child: Text('Remind Later',
                      style: GoogleFonts.nunito(color: PlayNedTokens.textSecondary)),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PlayNedTokens.brandGold,
                  foregroundColor: PlayNedTokens.textInverse,
                ),
                onPressed: () => ref.read(updateManagerProvider).applyUpdateNow(),
                child: const Text('Update Now'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
