import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';
import '../services/perception_api_service.dart';
import '../widgets/skill_radar_chart.dart';

class PerceptionProfileScreen extends ConsumerStatefulWidget {
  const PerceptionProfileScreen({super.key});

  @override
  ConsumerState<PerceptionProfileScreen> createState() => _PerceptionProfileScreenState();
}

class _PerceptionProfileScreenState extends ConsumerState<PerceptionProfileScreen> {
  PerceptionPlayerProfile? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final pid = ref.read(clientSessionProvider).playerId;
      final prof = await ref.read(perceptionApiServiceProvider).fetchProfile(pid);
      if (mounted) {
        setState(() {
          _profile = prof;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: const PlatformAppBar(title: 'Skill Profile & Achievements'),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold))
          : _profile == null
              ? Center(child: Text('Unable to load profile', style: GoogleFonts.inter(color: PerceptionConfig.coral)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 980),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Level & XP Progress
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: PerceptionConfig.surfaceDark,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.45)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${_profile!.playerName} • Level ${_profile!.level}',
                                        style: GoogleFonts.fredoka(fontSize: 22, color: PerceptionConfig.warmIvory)),
                                    Text('${_profile!.totalXp} XP',
                                        style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.accentGold)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                LinearProgressIndicator(
                                  value: (_profile!.levelXp / _profile!.nextLevelXp).clamp(0.0, 1.0),
                                  backgroundColor: PerceptionConfig.bgCharcoal,
                                  color: PerceptionConfig.accentGold,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 20,
                                  runSpacing: 8,
                                  children: [
                                    _stat('Games Played', '${_profile!.totalGamesPlayed}'),
                                    _stat('Challenges', '${_profile!.totalChallengesCompleted}'),
                                    _stat('Overall Accuracy', '${_profile!.overallAccuracy.toStringAsFixed(1)}%'),
                                    _stat('Best Score', '${_profile!.bestScore}'),
                                    _stat('Daily Streak', '${_profile!.dailyStreak}d'),
                                    _stat('Survival Best', 'Lvl ${_profile!.survivalBestLevel}'),
                                    _stat('Multiplayer Wins', '${_profile!.multiplayerWins}'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 8-Attribute Skill Radar Chart
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: PerceptionConfig.surfaceDark,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: PerceptionConfig.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                Text('8-ATTRIBUTE SKILL RADAR',
                                    style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: PerceptionConfig.accentGold)),
                                const SizedBox(height: 12),
                                SkillRadarChart(attributes: _profile!.skillProfile, size: 300),
                                const SizedBox(height: 10),
                                if (_profile!.strongestSkill != null)
                                  Text(
                                    'Strongest: ${_profile!.strongestSkill}'
                                    '${_profile!.weakestSkill != null ? ' • Focus Area: ${_profile!.weakestSkill}' : ''}',
                                    style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: PerceptionConfig.sky),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  _profile!.disclaimer,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Achievements Grid
                          Text('ACHIEVEMENT CARDS',
                              style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: PerceptionConfig.accentGold)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _profile!.achievements.map((a) {
                              return Container(
                                width: 290,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: PerceptionConfig.surfaceDark,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: a.unlocked
                                        ? PerceptionConfig.accentGold.withOpacity(0.7)
                                        : PerceptionConfig.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      a.unlocked ? Icons.verified_rounded : Icons.lock_outline_rounded,
                                      color: a.unlocked ? PerceptionConfig.accentGold : PerceptionConfig.mutedIvory,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(a.name,
                                              style: GoogleFonts.fredoka(
                                                  fontSize: 15,
                                                  color: a.unlocked
                                                      ? PerceptionConfig.warmIvory
                                                      : PerceptionConfig.mutedIvory)),
                                          Text(a.description,
                                              style: GoogleFonts.inter(
                                                  fontSize: 11.5, color: PerceptionConfig.mutedIvory)),
                                          Text('+${a.xpReward} XP • ${a.category}',
                                              style: GoogleFonts.inter(
                                                  fontSize: 10.5, color: PerceptionConfig.accentGold)),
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
                    ),
                  ),
                ),
    );
  }

  Widget _stat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(val, style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.warmIvory)),
        Text(label, style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
      ],
    );
  }
}
