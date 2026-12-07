import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/services/platform_api_service.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';
import '../services/perception_api_service.dart';
import '../services/perception_audio_service.dart';

class PerceptionHomeScreen extends ConsumerStatefulWidget {
  const PerceptionHomeScreen({super.key});

  @override
  ConsumerState<PerceptionHomeScreen> createState() => _PerceptionHomeScreenState();
}

class _PerceptionHomeScreenState extends ConsumerState<PerceptionHomeScreen> {
  Map<String, dynamic>? _daily;
  PerceptionPlayerProfile? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final pid = ref.read(clientSessionProvider).playerId;
    final api = ref.read(perceptionApiServiceProvider);
    try {
      final results = await Future.wait([
        api.fetchDailyOverview(playerId: pid),
        api.fetchProfile(pid),
      ]);
      if (!mounted) return;
      setState(() {
        _daily = results[0] as Map<String, dynamic>;
        _profile = results[1] as PerceptionPlayerProfile;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _hostMultiplayer(String mode) async {
    final session = ref.read(clientSessionProvider);
    final api = ref.read(platformApiServiceProvider);
    try {
      final room = await api.createRoom(
        gameId: PerceptionConfig.gameId,
        playerName: session.playerName,
        playerId: session.playerId,
        maxPlayers: mode == 'duel' ? 2 : 8,
        settings: {'mode': mode, 'num_rounds': mode == 'duel' ? 5 : 6, 'difficulty': 'medium'},
      );
      if (mounted) {
        context.push('/room/${room.roomCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Room creation failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(perceptionPreferencesProvider);
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: PlatformAppBar(
        title: PerceptionConfig.arenaTitle,
        actions: isWide
            ? [
                IconButton(
                  tooltip: prefs.soundEnabled ? 'Mute Audio' : 'Enable Audio',
                  icon: Icon(
                    prefs.soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    color: PerceptionConfig.warmIvory,
                  ),
                  onPressed: () => ref.read(perceptionPreferencesProvider).toggleSound(),
                ),
                IconButton(
                  tooltip: 'Leaderboards',
                  icon: const Icon(Icons.leaderboard_rounded, color: PerceptionConfig.accentGold),
                  onPressed: () => context.push('/games/perception_arena/leaderboard'),
                ),
                IconButton(
                  tooltip: 'Skill Profile & Achievements',
                  icon: const Icon(Icons.radar_rounded, color: PerceptionConfig.sky),
                  onPressed: () => context.push('/games/perception_arena/profile'),
                ),
              ]
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero Card
                Container(
                  padding: EdgeInsets.all(isWide ? 34 : 22),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.surfaceDark,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.45), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: PerceptionConfig.accentGold.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.45)),
                            ),
                            child: Text(
                              '8 PERCEPTION DISCIPLINES',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: PerceptionConfig.accentGold,
                              ),
                            ),
                          ),
                          if (_profile != null)
                            Text(
                              'Lvl ${_profile!.level} • ${_profile!.totalXp} XP • Streak ${_profile!.dailyStreak}d',
                              style: GoogleFonts.inter(fontSize: 12.5, color: PerceptionConfig.mutedIvory),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        PerceptionConfig.arenaTitle,
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: isWide ? 48 : 36,
                          color: PerceptionConfig.warmIvory,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        PerceptionConfig.arenaTagline,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isWide ? 18 : 15.5,
                          fontWeight: FontWeight.w600,
                          color: PerceptionConfig.accentGold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Text(
                          PerceptionConfig.arenaDescription,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            color: PerceptionConfig.mutedIvory,
                            height: 1.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PerceptionConfig.accentGold,
                              foregroundColor: PerceptionConfig.bgCharcoal,
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                            ),
                            onPressed: () => context.push('/games/perception_arena/challenges'),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text('Quick Play & 8 Games', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: PerceptionConfig.warmIvory,
                              side: const BorderSide(color: PerceptionConfig.accentGold),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                            ),
                            onPressed: () => context.push('/games/perception_arena/daily'),
                            icon: const Icon(Icons.today_rounded, size: 18, color: PerceptionConfig.accentGold),
                            label: Text('Daily Challenge', style: GoogleFonts.fredoka()),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: PerceptionConfig.coral,
                              side: BorderSide(color: PerceptionConfig.coral.withOpacity(0.7)),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                            ),
                            onPressed: () => context.push('/games/perception_arena/play?mode=survival'),
                            icon: const Icon(Icons.favorite_rounded, size: 18),
                            label: Text('Survival (100 HP)', style: GoogleFonts.fredoka()),
                          ),
                          if (!isWide) ...[
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PerceptionConfig.accentGold,
                                side: const BorderSide(color: PerceptionConfig.borderSubtle),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              ),
                              onPressed: () => context.push('/games/perception_arena/leaderboard'),
                              icon: const Icon(Icons.leaderboard_rounded, size: 18),
                              label: Text('Leaderboards', style: GoogleFonts.fredoka()),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PerceptionConfig.sky,
                                side: const BorderSide(color: PerceptionConfig.borderSubtle),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              ),
                              onPressed: () => context.push('/games/perception_arena/profile'),
                              icon: const Icon(Icons.radar_rounded, size: 18),
                              label: Text('Skill Profile', style: GoogleFonts.fredoka()),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Daily Challenge Banner + Stats Summary
                if (!_loading)
                  isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: _buildDailyCard()),
                            const SizedBox(width: 16),
                            Expanded(flex: 5, child: _buildStatsCard()),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDailyCard(),
                            const SizedBox(height: 16),
                            _buildStatsCard(),
                          ],
                        ),

                const SizedBox(height: 22),

                // Mode Grid
                Text(
                  'ARENA MODES',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: PerceptionConfig.accentGold,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (_, constraints) {
                    final cols = constraints.maxWidth >= 900 ? 3 : (constraints.maxWidth >= 560 ? 2 : 1);
                    return GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: cols,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: cols == 1 ? 2.0 : 1.55,
                      children: [
                        _modeTile(
                          title: 'Skill Training',
                          subtitle: 'Targeted drills, mistake explanations & improvement trends',
                          icon: Icons.school_rounded,
                          color: PerceptionConfig.sky,
                          onTap: () => context.push('/games/perception_arena/challenges?training=true'),
                        ),
                        _modeTile(
                          title: 'Unlimited Mode',
                          subtitle: 'Endless escalating rounds with no daily cap',
                          icon: Icons.all_inclusive_rounded,
                          color: PerceptionConfig.emerald,
                          onTap: () => context.push('/games/perception_arena/play?mode=unlimited'),
                        ),
                        _modeTile(
                          title: 'Multiplayer Duel (1v1)',
                          subtitle: 'Real-time synchronized head-to-head match with live status',
                          icon: Icons.sports_kabaddi_rounded,
                          color: PerceptionConfig.accentGold,
                          onTap: () => _hostMultiplayer('duel'),
                        ),
                        _modeTile(
                          title: 'Party Arena (2–8P)',
                          subtitle: 'Create a custom room code, pick categories & race the leaderboard',
                          icon: Icons.groups_rounded,
                          color: const Color(0xFFA855F7),
                          onTap: () => _hostMultiplayer('party'),
                        ),
                        _modeTile(
                          title: 'Ghost Challenge',
                          subtitle: 'Create a private seed code & compare skills asynchronously',
                          icon: Icons.share_rounded,
                          color: const Color(0xFFF97316),
                          onTap: () => context.push('/games/perception_arena/modes?tab=ghost'),
                        ),
                        _modeTile(
                          title: 'Weekend & Tournaments',
                          subtitle: 'Special weekly gauntlets & competitive brackets',
                          icon: Icons.emoji_events_rounded,
                          color: const Color(0xFFEC4899),
                          onTap: () => context.push('/games/perception_arena/modes?tab=weekend'),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 22),

                // Recent Achievements
                if (_profile != null) _buildAchievementsStrip(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyCard() {
    final completed = _daily?['completed'] == true;
    final dateStr = _daily?['challengeDate']?.toString() ?? 'Today';
    final score = _daily?['officialScore'];
    final streak = _daily?['currentStreak'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PerceptionConfig.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'DAILY 8-GAME CHALLENGE',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: PerceptionConfig.accentGold,
                ),
              ),
              Text(dateStr, style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            completed ? 'Completed: $score / 8,000 pts' : 'All 8 Challenges • Same Seed Worldwide',
            style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.warmIvory),
          ),
          const SizedBox(height: 6),
          Text(
            'Current Streak: $streak days • Best Streak: ${_daily?['bestStreak'] ?? 0} days',
            style: GoogleFonts.inter(fontSize: 12.5, color: PerceptionConfig.mutedIvory),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: completed ? PerceptionConfig.surfaceCard : PerceptionConfig.accentGold,
              foregroundColor: completed ? PerceptionConfig.warmIvory : PerceptionConfig.bgCharcoal,
            ),
            onPressed: () => context.push('/games/perception_arena/daily'),
            child: Text(completed ? 'VIEW RANKING OR REPLAY' : 'START DAILY RUN'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    final p = _profile;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PerceptionConfig.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PLAYER SNAPSHOT',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: PerceptionConfig.sky,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            children: [
              _miniStat('Accuracy', '${p?.overallAccuracy.toStringAsFixed(1) ?? '0.0'}%'),
              _miniStat('Best Score', '${p?.bestScore ?? 0}'),
              _miniStat('Survival', 'Lvl ${p?.survivalBestLevel ?? 0}'),
              _miniStat('MP Wins', '${p?.multiplayerWins ?? 0}'),
            ],
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => context.push('/games/perception_arena/profile'),
            icon: const Icon(Icons.radar_rounded, size: 17, color: PerceptionConfig.sky),
            label: Text(
              'View 8-Skill Radar & Achievements →',
              style: GoogleFonts.inter(color: PerceptionConfig.sky, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(val, style: GoogleFonts.fredoka(fontSize: 19, color: PerceptionConfig.warmIvory)),
        Text(label, style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
      ],
    );
  }

  Widget _modeTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: PerceptionConfig.surfaceDark,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: PerceptionConfig.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 8),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fredoka(fontSize: 17, color: PerceptionConfig.warmIvory)),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsStrip() {
    final unlocked = _profile!.achievements.where((a) => a.unlocked).toList();
    final preview = unlocked.isNotEmpty ? unlocked.take(4).toList() : _profile!.achievements.take(4).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PerceptionConfig.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'ACHIEVEMENTS (${unlocked.length}/${_profile!.achievements.length})',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: PerceptionConfig.accentGold,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/games/perception_arena/profile'),
                child: Text('See All', style: GoogleFonts.inter(color: PerceptionConfig.accentGold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: preview.map((a) {
              return Container(
                width: 240,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: a.unlocked ? PerceptionConfig.accentGold.withOpacity(0.6) : PerceptionConfig.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      a.unlocked ? Icons.emoji_events_rounded : Icons.lock_outline_rounded,
                      color: a.unlocked ? PerceptionConfig.accentGold : PerceptionConfig.mutedIvory,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            style: GoogleFonts.fredoka(
                              fontSize: 14,
                              color: a.unlocked ? PerceptionConfig.warmIvory : PerceptionConfig.mutedIvory,
                            ),
                          ),
                          Text(
                            a.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
