import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/question.dart';
import '../services/deepdive_api_service.dart';

class DeepDiveModeSelectionScreen extends ConsumerStatefulWidget {
  const DeepDiveModeSelectionScreen({super.key});

  @override
  ConsumerState<DeepDiveModeSelectionScreen> createState() => _DeepDiveModeSelectionScreenState();
}

class _DeepDiveModeSelectionScreenState extends ConsumerState<DeepDiveModeSelectionScreen> {
  List<DeepDiveCategoryInfo> _categories = [];
  bool _creatingRoom = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final api = ref.read(deepDiveApiServiceProvider);
      final cats = await api.fetchCategories();
      if (mounted) {
        setState(() => _categories = cats);
      }
    } catch (_) {}
  }

  Future<void> _createMultiplayerRoom(String mode) async {
    if (_creatingRoom) return;
    setState(() => _creatingRoom = true);
    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(deepDiveApiServiceProvider);
      final room = await api.createMultiplayerRoom(
        playerName: session.playerName,
        playerId: session.playerId,
        maxPlayers: 8,
        settings: {
          'mode': mode,
          'num_questions': 7,
          'answer_timer': mode == 'party' ? 20 : 25,
          'difficulty': 'all',
        },
      );
      if (mounted) {
        context.push('/games/deepdive/lobby/${room.roomCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create room: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creatingRoom = false);
    }
  }

  void _showJoinRoomDialog() {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: PlayNedTokens.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Join DeepDive Room',
                  style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3,
                    color: PlayNedTokens.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: '6-CHAR CODE',
                    hintStyle: GoogleFonts.inter(color: PlayNedTokens.textMuted, letterSpacing: 1),
                    filled: true,
                    fillColor: PlayNedTokens.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                      borderSide: const BorderSide(color: PlayNedTokens.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PlayNedButton(
                  label: 'Enter Lobby',
                  customAccent: const Color(0xFF0EA5E9),
                  onPressed: () {
                    final code = codeCtrl.text.trim().toUpperCase();
                    if (code.isEmpty) return;
                    Navigator.pop(ctx);
                    context.push('/games/deepdive/lobby/$code');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQuickDiveConfig() {
    String selectedDiff = 'all';
    int numQ = 7;
    int timer = 25;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Dialog(
          backgroundColor: PlayNedTokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
            side: const BorderSide(color: PlayNedTokens.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Quick Dive Setup', style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: PlayNedTokens.textPrimary)),
                  const SizedBox(height: 16),
                  Text('Difficulty', style: PlayNedTokens.metadata),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['all', 'easy', 'medium', 'hard'].map((d) {
                      final active = selectedDiff == d;
                      return ChoiceChip(
                        label: Text(d.toUpperCase()),
                        selected: active,
                        selectedColor: const Color(0xFF0EA5E9).withOpacity(0.25),
                        onSelected: (_) => setModalState(() => selectedDiff = d),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Questions: $numQ', style: PlayNedTokens.metadata),
                  Slider(
                    value: numQ.toDouble(),
                    min: 3,
                    max: 15,
                    divisions: 12,
                    activeColor: const Color(0xFF0EA5E9),
                    onChanged: (v) => setModalState(() => numQ = v.round()),
                  ),
                  Text('Timer per Question: ${timer}s', style: PlayNedTokens.metadata),
                  Slider(
                    value: timer.toDouble(),
                    min: 15,
                    max: 60,
                    divisions: 9,
                    activeColor: PlayNedTokens.brandGold,
                    onChanged: (v) => setModalState(() => timer = v.round()),
                  ),
                  const SizedBox(height: 12),
                  PlayNedButton(
                    label: 'Start Quick Dive',
                    icon: Icons.bolt,
                    customAccent: const Color(0xFF0EA5E9),
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/games/deepdive/play?mode=quick&diff=$selectedDiff&n=$numQ&timer=$timer');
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

  void _showCategoryPicker() {
    final cats = _categories.isNotEmpty
        ? _categories
        : [
            const DeepDiveCategoryInfo(name: 'Animals & Nature', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Geography', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Science', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'History', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Sports', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Movies & Entertainment', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Technology', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Food & Culture', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Space & Astronomy', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'General Knowledge', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'India Special', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'World Knowledge', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Human Body', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Business & Economics', questionCount: 15),
            const DeepDiveCategoryInfo(name: 'Art & Literature', questionCount: 15),
          ];

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: PlayNedTokens.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 580),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Choose a Category',
                  style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: PlayNedTokens.textPrimary),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final c = cats[idx];
                      return ListTile(
                        tileColor: PlayNedTokens.surfaceElevated,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                          side: const BorderSide(color: PlayNedTokens.borderSubtle),
                        ),
                        title: Text(c.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: PlayNedTokens.textPrimary)),
                        subtitle: Text('${c.questionCount} verified questions', style: GoogleFonts.inter(fontSize: 12, color: PlayNedTokens.textMuted)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF38BDF8)),
                        onTap: () {
                          Navigator.pop(ctx);
                          context.push('/games/deepdive/play?mode=category&category=${Uri.encodeComponent(c.name)}');
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Select Mode'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Your Dive',
                              style: GoogleFonts.dmSerifDisplay(fontSize: 34, color: PlayNedTokens.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Play solo against historical player distributions or host a live multiplayer room.',
                              style: PlayNedTokens.bodyMuted,
                            ),
                          ],
                        ),
                      ),
                      PlayNedButton(
                        label: 'Join Room Code',
                        icon: Icons.meeting_room_outlined,
                        variant: PlayNedButtonVariant.outlined,
                        customAccent: PlayNedTokens.brandGold,
                        onPressed: _showJoinRoomDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: PlayNedTokens.space24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
                      final cards = [
                        _ModeCard(
                          icon: Icons.calendar_today_outlined,
                          badge: 'SIGNATURE • 1P',
                          title: 'Solo Daily Dive',
                          description: 'Seven synchronized UTC questions per day. One leaderboard attempt, streak tracking, and global comparison.',
                          accent: PlayNedTokens.brandGold,
                          buttonLabel: 'Open Daily Dive',
                          onTap: () => context.push('/games/deepdive/daily'),
                        ),
                        _ModeCard(
                          icon: Icons.bolt,
                          badge: 'SOLO • CONFIGURABLE',
                          title: 'Quick Dive',
                          description: 'Instant 7-question run across randomized categories with historical rarity scoring and configurable difficulty.',
                          accent: const Color(0xFF0EA5E9),
                          buttonLabel: 'Configure & Play',
                          onTap: _showQuickDiveConfig,
                        ),
                        _ModeCard(
                          icon: Icons.group_add_outlined,
                          badge: '2–8 PLAYERS • PRIVATE',
                          title: 'Friend Challenge',
                          description: 'Host a customizable room with friends. Configure question count, categories, difficulty, and timer.',
                          accent: const Color(0xFF2DD4BF),
                          buttonLabel: _creatingRoom ? 'Creating...' : 'Create Room',
                          onTap: () => _createMultiplayerRoom('friend_challenge'),
                        ),
                        _ModeCard(
                          icon: Icons.celebration_outlined,
                          badge: '2–8 PLAYERS • FAST',
                          title: 'Multiplayer Party',
                          description: 'High-tempo 7-question arena with 20s timers, random categories, and live round-by-round scoreboards.',
                          accent: const Color(0xFFF43F5E),
                          buttonLabel: _creatingRoom ? 'Creating...' : 'Host Party',
                          onTap: () => _createMultiplayerRoom('party'),
                        ),
                        _ModeCard(
                          icon: Icons.category_outlined,
                          badge: '15 DOMAINS • 1P',
                          title: 'Category Challenge',
                          description: 'Master a specific subject from Science and Space to India Special, Sports, and Art & Literature.',
                          accent: const Color(0xFFA855F7),
                          buttonLabel: 'Pick Category',
                          onTap: _showCategoryPicker,
                        ),
                        _ModeCard(
                          icon: Icons.all_inclusive,
                          badge: 'SURVIVAL • 1P',
                          title: 'Endless Dive',
                          description: 'One mistake ends the run. Accumulate rarity points across an unbroken streak or bank your score anytime.',
                          accent: PlayNedTokens.sageGreen,
                          buttonLabel: 'Start Endless Run',
                          onTap: () => context.push('/games/deepdive/play?mode=endless'),
                        ),
                      ];

                      if (cols == 1) {
                        return Column(
                          children: cards
                              .map((c) => Padding(
                                    padding: const EdgeInsets.only(bottom: PlayNedTokens.space16),
                                    child: c,
                                  ))
                              .toList(),
                        );
                      }

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cards.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: PlayNedTokens.space20,
                          mainAxisSpacing: PlayNedTokens.space20,
                          mainAxisExtent: 270,
                        ),
                        itemBuilder: (_, i) => cards[i],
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
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String badge;
  final String title;
  final String description;
  final Color accent;
  final String buttonLabel;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
    required this.accent,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(color: accent.withOpacity(0.35), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  Text(
                    badge,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13, height: 1.45),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PlayNedButton(
            label: buttonLabel,
            variant: PlayNedButtonVariant.primary,
            customAccent: accent,
            width: double.infinity,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}
