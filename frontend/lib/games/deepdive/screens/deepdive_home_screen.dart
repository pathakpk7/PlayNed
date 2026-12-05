import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class DeepDiveHomeScreen extends ConsumerWidget {
  const DeepDiveHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(clientSessionProvider);
    final isWide = MediaQuery.of(context).size.width >= PlayNedTokens.breakpointMd;

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(
        title: 'DeepDive',
        actions: [
          IconButton(
            tooltip: 'Leaderboards',
            icon: const Icon(Icons.leaderboard_outlined, color: PlayNedTokens.brandGold),
            onPressed: () => context.push('/games/deepdive/leaderboard'),
          ),
          IconButton(
            tooltip: 'My DeepDive Stats',
            icon: const Icon(Icons.insights_outlined, color: Color(0xFF38BDF8)),
            onPressed: () => context.push('/games/deepdive/stats'),
          ),
        ],
      ),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: PlayNedTokens.space24,
                vertical: PlayNedTokens.space28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero Branding Card
                  Container(
                    padding: EdgeInsets.all(isWide ? PlayNedTokens.space40 : PlayNedTokens.space24),
                    decoration: BoxDecoration(
                      color: PlayNedTokens.surface,
                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
                      border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.4), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0EA5E9).withOpacity(0.14),
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.35)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.waves, size: 14, color: Color(0xFF38BDF8)),
                                  const SizedBox(width: 6),
                                  Text(
                                    'TRIVIA • KNOWLEDGE • STRATEGY',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.1,
                                      color: const Color(0xFF38BDF8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Diver: ${session.playerName}',
                              style: GoogleFonts.inter(fontSize: 12.5, color: PlayNedTokens.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: PlayNedTokens.space20),
                        Text(
                          'DeepDive',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: isWide ? 52 : 40,
                            color: PlayNedTokens.textPrimary,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Think deeper. Answer smarter. Score higher.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isWide ? 19 : 16,
                            fontWeight: FontWeight.w600,
                            color: PlayNedTokens.brandGold,
                          ),
                        ),
                        const SizedBox(height: PlayNedTokens.space16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: Text(
                            'The smartest answer isn\'t always the most obvious one. Submit factually valid answers that fewer players think of — the rarer your valid answer, the deeper you score.',
                            style: PlayNedTokens.body.copyWith(
                              color: PlayNedTokens.textSecondary,
                              fontSize: 15,
                              height: 1.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: PlayNedTokens.space28),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            PlayNedButton(
                              label: 'Choose Game Mode',
                              icon: Icons.explore_outlined,
                              variant: PlayNedButtonVariant.primary,
                              customAccent: const Color(0xFF0EA5E9),
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                              onPressed: () => context.push('/games/deepdive/modes'),
                            ),
                            PlayNedButton(
                              label: 'Today\'s Daily Dive',
                              icon: Icons.calendar_today_outlined,
                              variant: PlayNedButtonVariant.outlined,
                              customAccent: PlayNedTokens.brandGold,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                              onPressed: () => context.push('/games/deepdive/daily'),
                            ),
                            PlayNedButton(
                              label: 'Leaderboards',
                              icon: Icons.emoji_events_outlined,
                              variant: PlayNedButtonVariant.secondary,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                              onPressed: () => context.push('/games/deepdive/leaderboard'),
                            ),
                            PlayNedButton(
                              label: 'Player Stats',
                              icon: Icons.bar_chart_rounded,
                              variant: PlayNedButtonVariant.secondary,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                              onPressed: () => context.push('/games/deepdive/stats'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: PlayNedTokens.space24),

                  // How to Play + Rarity Formula Showcase
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 780;
                      final howToCard = _buildHowToCard();
                      final rarityCard = _buildRarityFormulaCard();
                      if (twoCol) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: howToCard),
                            const SizedBox(width: PlayNedTokens.space20),
                            Expanded(child: rarityCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          howToCard,
                          const SizedBox(height: PlayNedTokens.space20),
                          rarityCard,
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHowToCard() {
    const steps = [
      ('7 Questions, 25s Each', 'Answer within the server-authoritative countdown across 15 curated knowledge domains.'),
      ('Free-Text Validation', 'Type any valid answer. Normalization, aliases, and conservative typo matching recognize equivalent answers.'),
      ('Private Simultaneous Play', 'In multiplayer, no player can see opponents\' answers until everyone locks in or time expires.'),
      ('Zero for Wrong Answers', 'Obscure guesses only pay off if they are factually correct — wrong or blank answers score 0.'),
    ];

    return PlayNedCard(
      padding: const EdgeInsets.all(PlayNedTokens.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_outlined, size: 18, color: PlayNedTokens.brandGold),
              const SizedBox(width: 8),
              Text(
                'How DeepDive Works',
                style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space16),
          ...steps.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final (title, desc) = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$idx',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: PlayNedTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(desc, style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRarityFormulaCard() {
    return PlayNedCard(
      padding: const EdgeInsets.all(PlayNedTokens.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_graph, size: 18, color: Color(0xFF38BDF8)),
              const SizedBox(width: 8),
              Text(
                'Rarity Scoring Model',
                style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PlayNedTokens.surfaceElevated,
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
              border: Border.all(color: PlayNedTokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Score = 100 × (1 − n / N)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: PlayNedTokens.brandGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'n = players with the same canonical answer • N = total valid answers',
                  style: GoogleFonts.inter(fontSize: 11.5, color: PlayNedTokens.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: PlayNedTokens.space16),
          Text(
            'Example: "Name a fast land animal"',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: PlayNedTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _exampleRow('Cheetah', '3 / 6 players', '50 pts', 0.5, PlayNedTokens.brandGold),
          const SizedBox(height: 8),
          _exampleRow('Pronghorn', '1 / 6 players', '83 pts', 0.17, const Color(0xFF2DD4BF)),
          const SizedBox(height: 8),
          _exampleRow('Springbok', '1 / 6 players', '83 pts', 0.17, const Color(0xFF0EA5E9)),
          const SizedBox(height: 8),
          _exampleRow('Penguin (Invalid)', 'Wrong answer', '0 pts', 0.0, PlayNedTokens.terracotta),
        ],
      ),
    );
  }

  Widget _exampleRow(String label, String share, String pts, double fill, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 12.5, color: PlayNedTokens.textPrimary)),
            Text('$share → $pts', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: fill,
            minHeight: 5,
            backgroundColor: PlayNedTokens.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
