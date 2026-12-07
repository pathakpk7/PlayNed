import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';
import '../services/perception_api_service.dart';

class PerceptionChallengesScreen extends ConsumerStatefulWidget {
  final bool trainingMode;

  const PerceptionChallengesScreen({super.key, this.trainingMode = false});

  @override
  ConsumerState<PerceptionChallengesScreen> createState() => _PerceptionChallengesScreenState();
}

class _PerceptionChallengesScreenState extends ConsumerState<PerceptionChallengesScreen> {
  String _selectedDifficulty = 'medium';
  int _numRounds = 3;
  PerceptionPlayerProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final pid = ref.read(clientSessionProvider).playerId;
      final prof = await ref.read(perceptionApiServiceProvider).fetchProfile(pid);
      if (mounted) setState(() => _profile = prof);
    } catch (_) {}
  }

  void _showTutorial(Map<String, dynamic> meta) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PerceptionConfig.surfaceDark,
        title: Row(
          children: [
            Icon(meta['icon'] as IconData, color: meta['color'] as Color),
            const SizedBox(width: 10),
            Text('${meta['name']} Training Guide',
                style: GoogleFonts.fredoka(color: PerceptionConfig.warmIvory)),
          ],
        ),
        content: Text(
          '${meta['description']}\n\nTip: ${meta['tutorial']}',
          style: GoogleFonts.plusJakartaSans(color: PerceptionConfig.mutedIvory, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PerceptionConfig.accentGold,
              foregroundColor: PerceptionConfig.bgCharcoal,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _launchGame(meta['id'] as String);
            },
            child: const Text('Start Practice'),
          ),
        ],
      ),
    );
  }

  void _launchGame(String gameId) {
    final mode = widget.trainingMode ? 'skill_training' : 'quick_play';
    context.push(
      '/games/perception_arena/play?mode=$mode&game=$gameId&difficulty=$_selectedDifficulty&rounds=$_numRounds',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: PlatformAppBar(
        title: widget.trainingMode ? 'Skill Training' : '8 Perception Challenges',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Difficulty & Rounds Configuration Bar
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PerceptionConfig.borderSubtle),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Difficulty:', style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
                          ...PerceptionConfig.difficultyLevels.map((d) {
                            final selected = _selectedDifficulty == d;
                            return ChoiceChip(
                              label: Text(PerceptionConfig.difficultyLabel(d)),
                              selected: selected,
                              selectedColor: PerceptionConfig.accentGold,
                              labelStyle: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                color: selected ? PerceptionConfig.bgCharcoal : PerceptionConfig.warmIvory,
                              ),
                              onSelected: (_) => setState(() => _selectedDifficulty = d),
                            );
                          }),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Rounds: ', style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
                          DropdownButton<int>(
                            value: _numRounds,
                            dropdownColor: PerceptionConfig.surfaceCard,
                            style: GoogleFonts.fredoka(color: PerceptionConfig.warmIvory),
                            items: [1, 3, 5, 8]
                                .map((n) => DropdownMenuItem(value: n, child: Text('$n Rounds')))
                                .toList(),
                            onChanged: (v) => setState(() => _numRounds = v ?? 3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (_, constraints) {
                    final cols = constraints.maxWidth >= 960 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: PerceptionConfig.challengeCatalog.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: cols == 1 ? 1.42 : 0.88,
                      ),
                      itemBuilder: (_, idx) {
                        final meta = PerceptionConfig.challengeCatalog[idx];
                        final gid = meta['id'] as String;
                        final color = meta['color'] as Color;
                        final skill = _profile?.skillProfile.firstWhere(
                          (s) => s.gameId == gid,
                          orElse: () => const PerceptionSkillAttribute(
                            gameId: '',
                            label: '',
                            score: 0,
                            attempts: 0,
                            bestScore: 0,
                            bestAccuracy: 0,
                          ),
                        );

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: PerceptionConfig.surfaceDark,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: color.withOpacity(0.35)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(0.16),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(meta['icon'] as IconData, color: color, size: 22),
                                  ),
                                  IconButton(
                                    tooltip: 'Tutorial & Tips',
                                    icon: const Icon(Icons.help_outline_rounded,
                                        size: 18, color: PerceptionConfig.mutedIvory),
                                    onPressed: () => _showTutorial(meta),
                                  ),
                                ],
                              ),
                              Flexible(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      meta['category'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      meta['name'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.fredoka(fontSize: 19, color: PerceptionConfig.warmIvory),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      meta['description'] as String,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: PerceptionConfig.mutedIvory,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Best: ${skill?.bestScore ?? 0} pts • Avg: ${skill?.score.toStringAsFixed(0) ?? 0}%',
                                    style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: color,
                                      foregroundColor: PerceptionConfig.bgCharcoal,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () => _launchGame(gid),
                                    child: Text(
                                      widget.trainingMode ? 'TRAIN' : 'PLAY',
                                      style: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
