import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import '../config/perception_config.dart';
import '../services/perception_api_service.dart';

class PerceptionModesScreen extends ConsumerStatefulWidget {
  final String initialTab;
  final String? initialGhostCode;

  const PerceptionModesScreen({
    super.key,
    this.initialTab = 'ghost',
    this.initialGhostCode,
  });

  @override
  ConsumerState<PerceptionModesScreen> createState() => _PerceptionModesScreenState();
}

class _PerceptionModesScreenState extends ConsumerState<PerceptionModesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final TextEditingController _ghostInput = TextEditingController();
  final TextEditingController _tournamentTitleCtrl = TextEditingController(text: 'PlayNed Perception Cup');

  Map<String, dynamic>? _createdGhost;
  Map<String, dynamic>? _ghostInfo;
  Map<String, dynamic>? _weekend;
  List<Map<String, dynamic>> _tournaments = [];
  String _ghostDiff = 'medium';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final idx = widget.initialTab == 'weekend' ? 1 : (widget.initialTab == 'tournaments' ? 2 : 0);
    _tabs = TabController(length: 3, vsync: this, initialIndex: idx);
    if (widget.initialGhostCode != null) {
      _ghostInput.text = widget.initialGhostCode!;
    }
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _ghostInput.dispose();
    _tournamentTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final pid = ref.read(clientSessionProvider).playerId;
    final api = ref.read(perceptionApiServiceProvider);
    try {
      final results = await Future.wait([
        api.fetchWeekendOverview(playerId: pid),
        api.fetchTournaments(),
      ]);
      if (widget.initialGhostCode != null && widget.initialGhostCode!.isNotEmpty) {
        _ghostInfo = await api.fetchGhostInfo(ghostCode: widget.initialGhostCode!, playerId: pid);
      }
      if (!mounted) return;
      setState(() {
        _weekend = results[0] as Map<String, dynamic>;
        _tournaments = results[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createGhost() async {
    final session = ref.read(clientSessionProvider);
    try {
      final res = await ref.read(perceptionApiServiceProvider).createGhostChallenge(
            playerId: session.playerId,
            playerName: session.playerName,
            difficulty: _ghostDiff,
          );
      setState(() {
        _createdGhost = res;
        _ghostInput.text = res['ghostCode']?.toString() ?? '';
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _lookupGhost() async {
    final code = _ghostInput.text.trim();
    if (code.isEmpty) return;
    final pid = ref.read(clientSessionProvider).playerId;
    try {
      final info = await ref.read(perceptionApiServiceProvider).fetchGhostInfo(ghostCode: code, playerId: pid);
      setState(() => _ghostInfo = info);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: const PlatformAppBar(title: 'Ghost, Weekend & Tournaments'),
      body: Column(
        children: [
          Container(
            color: PerceptionConfig.surfaceDark,
            child: TabBar(
              controller: _tabs,
              indicatorColor: PerceptionConfig.accentGold,
              labelColor: PerceptionConfig.accentGold,
              unselectedLabelColor: PerceptionConfig.mutedIvory,
              tabs: const [
                Tab(text: 'Ghost Challenge'),
                Tab(text: 'Weekend Event'),
                Tab(text: 'Tournaments'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold))
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _buildGhostTab(),
                      _buildWeekendTab(),
                      _buildTournamentsTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGhostTab() {
    final comparison = _ghostInfo?['comparison'] as Map<String, dynamic>?;
    final players = (comparison?['players'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: PerceptionConfig.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Async Friend Challenge',
                        style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.warmIvory)),
                    const SizedBox(height: 6),
                    Text(
                      'Generate a deterministic seed code to challenge friends asynchronously. Answers stay hidden until both finish.',
                      style: GoogleFonts.inter(fontSize: 12.5, color: PerceptionConfig.mutedIvory),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DropdownButton<String>(
                          value: _ghostDiff,
                          dropdownColor: PerceptionConfig.surfaceCard,
                          style: GoogleFonts.inter(color: PerceptionConfig.warmIvory),
                          items: PerceptionConfig.difficultyLevels
                              .map((d) => DropdownMenuItem(value: d, child: Text(PerceptionConfig.difficultyLabel(d))))
                              .toList(),
                          onChanged: (v) => setState(() => _ghostDiff = v ?? 'medium'),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PerceptionConfig.accentGold,
                            foregroundColor: PerceptionConfig.bgCharcoal,
                          ),
                          onPressed: _createGhost,
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('Generate Ghost Code'),
                        ),
                      ],
                    ),
                    if (_createdGhost != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: PerceptionConfig.bgCharcoal,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: PerceptionConfig.accentGold),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Code: ${_createdGhost!['ghostCode']}',
                              style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.accentGold),
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                IconButton(
                                  tooltip: 'Copy Code',
                                  icon: const Icon(Icons.copy_rounded, color: PerceptionConfig.warmIvory),
                                  onPressed: () {
                                    Clipboard.setData(
                                        ClipboardData(text: _createdGhost!['ghostCode']?.toString() ?? ''));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Ghost code copied!')));
                                  },
                                ),
                                ElevatedButton(
                                  onPressed: () => context.push(
                                      '/games/perception_arena/play?mode=ghost&ghost=${_createdGhost!['ghostCode']}'),
                                  child: const Text('Play Now'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: PerceptionConfig.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Join or Compare by Code',
                        style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.warmIvory)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ghostInput,
                            style: GoogleFonts.inter(color: PerceptionConfig.warmIvory),
                            decoration: InputDecoration(
                              hintText: 'Enter Ghost Code (e.g. G-AB12C)',
                              hintStyle: GoogleFonts.inter(color: PerceptionConfig.mutedIvory),
                              filled: true,
                              fillColor: PerceptionConfig.bgCharcoal,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(onPressed: _lookupGhost, child: const Text('Lookup')),
                      ],
                    ),
                    if (_ghostInfo != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Created by ${_ghostInfo!['creatorName']} • Difficulty: ${PerceptionConfig.difficultyLabel(_ghostInfo!['difficulty']?.toString() ?? 'medium')}',
                        style: GoogleFonts.inter(color: PerceptionConfig.warmIvory),
                      ),
                      const SizedBox(height: 8),
                      if (_ghostInfo!['viewerCompleted'] != true)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PerceptionConfig.sky,
                            foregroundColor: PerceptionConfig.bgCharcoal,
                          ),
                          onPressed: () => context
                              .push('/games/perception_arena/play?mode=ghost&ghost=${_ghostInfo!['ghostCode']}')
                              .then((_) => _lookupGhost()),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Accept Ghost Challenge'),
                        )
                      else ...[
                        const SizedBox(height: 10),
                        Text('Comparison Results',
                            style: GoogleFonts.fredoka(fontSize: 17, color: PerceptionConfig.accentGold)),
                        const SizedBox(height: 8),
                        ...players.map((p) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: PerceptionConfig.bgCharcoal,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: PerceptionConfig.borderSubtle),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('#${p['rank']} ${p['playerName']}',
                                          style: GoogleFonts.fredoka(
                                              fontSize: 16, color: PerceptionConfig.warmIvory)),
                                      Text('${p['totalScore']} pts (${p['averageAccuracy']}%)',
                                          style: GoogleFonts.fredoka(
                                              fontSize: 16, color: PerceptionConfig.accentGold)),
                                    ],
                                  ),
                                  Text(
                                    'Strongest: ${p['strongestSkill'] ?? '-'} • Weakest: ${p['weakestSkill'] ?? '-'} • '
                                    'Time: ${((p['completionTimeMs'] ?? 0) / 1000).toStringAsFixed(1)}s',
                                    style: GoogleFonts.inter(fontSize: 11.5, color: PerceptionConfig.mutedIvory),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeekendTab() {
    final theme = Map<String, dynamic>.from(_weekend?['theme'] ?? {});
    final lb = (_weekend?['leaderboard'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WEEKEND EVENT • ${_weekend?['weekendKey'] ?? ''}',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w800, color: PerceptionConfig.accentGold)),
                    const SizedBox(height: 8),
                    Text(theme['name']?.toString() ?? 'Weekend Gauntlet',
                        style: GoogleFonts.dmSerifDisplay(fontSize: 30, color: PerceptionConfig.warmIvory)),
                    const SizedBox(height: 6),
                    Text(theme['description']?.toString() ?? '',
                        style: GoogleFonts.inter(fontSize: 13.5, color: PerceptionConfig.mutedIvory)),
                    const SizedBox(height: 8),
                    Text('Badge Reward: ${theme['badge'] ?? 'Weekend Crown'}',
                        style: GoogleFonts.inter(
                            fontSize: 12.5, fontWeight: FontWeight.w700, color: PerceptionConfig.sky)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PerceptionConfig.accentGold,
                        foregroundColor: PerceptionConfig.bgCharcoal,
                      ),
                      onPressed: () =>
                          context.push('/games/perception_arena/play?mode=weekend').then((_) => _loadAll()),
                      icon: const Icon(Icons.emoji_events_rounded),
                      label: const Text('Enter Weekend Challenge'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('WEEKEND STANDINGS',
                  style: GoogleFonts.inter(
                      fontSize: 11.5, fontWeight: FontWeight.w800, color: PerceptionConfig.accentGold)),
              const SizedBox(height: 8),
              if (lb.isEmpty)
                Text('No weekend entries recorded yet.',
                    style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory))
              else
                ...lb.map((r) => ListTile(
                      tileColor: PerceptionConfig.surfaceDark,
                      leading: Text('#${r['rank']}',
                          style: GoogleFonts.fredoka(color: PerceptionConfig.accentGold, fontSize: 16)),
                      title: Text(r['playerName']?.toString() ?? '',
                          style: GoogleFonts.inter(color: PerceptionConfig.warmIvory)),
                      trailing: Text('${r['score']} pts',
                          style: GoogleFonts.fredoka(color: PerceptionConfig.accentGold)),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTournamentsTab() {
    final session = ref.read(clientSessionProvider);
    final api = ref.read(perceptionApiServiceProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PerceptionConfig.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Points Tournament',
                        style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.warmIvory)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _tournamentTitleCtrl,
                            style: GoogleFonts.inter(color: PerceptionConfig.warmIvory),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: PerceptionConfig.bgCharcoal,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PerceptionConfig.accentGold,
                            foregroundColor: PerceptionConfig.bgCharcoal,
                          ),
                          onPressed: () async {
                            await api.createTournament(
                              title: _tournamentTitleCtrl.text.trim(),
                              createdBy: session.playerId,
                            );
                            await _loadAll();
                          },
                          child: const Text('Create'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ..._tournaments.map((t) {
                final standings = (t['standings'] as List<dynamic>? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList();
                final isRegistered = standings.any((s) => s['playerId'] == session.playerId);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PerceptionConfig.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t['title']?.toString() ?? 'Tournament',
                              style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.warmIvory)),
                          Text('${t['participantCount']}/${t['maxParticipants']} players',
                              style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        children: [
                          if (!isRegistered)
                            ElevatedButton(
                              onPressed: () async {
                                await api.registerTournament(
                                  tournamentId: t['id'].toString(),
                                  playerId: session.playerId,
                                  playerName: session.playerName,
                                );
                                await _loadAll();
                              },
                              child: const Text('Register'),
                            )
                          else
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PerceptionConfig.accentGold,
                                foregroundColor: PerceptionConfig.bgCharcoal,
                              ),
                              onPressed: () => context
                                  .push('/games/perception_arena/play?mode=tournament&tournament=${t['id']}')
                                  .then((_) => _loadAll()),
                              child: const Text('Play Tournament Run'),
                            ),
                        ],
                      ),
                      if (standings.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...standings.take(5).map((s) => Text(
                              '#${s['rank']} ${s['playerName']} — ${s['score']} pts (${s['accuracy']}%)',
                              style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory),
                            )),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
