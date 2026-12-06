import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../platform/services/platform_api_service.dart';
import '../../../../platform/presentation/widgets/game_how_to_play_demo_dialog.dart';
import '../../data/cricket_dataset.dart';
import '../../domain/models/cricket_models.dart';
import '../../domain/services/hand_cricket_clash.dart';
import '../widgets/chit_bowl_widget.dart';
import '../widgets/hand_clash_arena.dart';
import '../widgets/hand_cricket_number_pad.dart';

class SuperOverGamePage extends ConsumerStatefulWidget {
  final String mode; // 'local' or 'online'
  final String? roomCode;
  final String? localPlayerId;

  const SuperOverGamePage({
    super.key,
    required this.mode,
    this.roomCode,
    this.localPlayerId,
  });

  @override
  ConsumerState<SuperOverGamePage> createState() => _SuperOverGamePageState();
}

class _SuperOverGamePageState extends ConsumerState<SuperOverGamePage> {
  // Local state or Synced state
  String _status = 'selection'; // selection, innings_1, innings_2, finished
  int _currentInnings = 1;
  bool _isVsAi = true;
  String _p1Id = 'p1';
  String _p2Id = 'p2';
  String _p1Name = 'Player 1';
  String _p2Name = 'Cricket AI';

  // Selection
  final Map<String, List<String>> _selectedBatters = {'p1': [], 'p2': []};
  final Map<String, String?> _selectedBowlers = {'p1': null, 'p2': null};
  final Map<String, bool> _battersExpanded = {'p1': true, 'p2': false};
  final Map<String, bool> _bowlersExpanded = {'p1': true, 'p2': false};
  String _searchQuery = '';
  String _batterFilter = 'All';
  String _bowlerFilter = 'All';

  int _getResponsiveColumns(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= 1200) return 10;
    if (w >= 960) return 8;
    if (w >= 600) return 5;
    return 3;
  }

  // Innings Data
  int _innings1Runs = 0;
  int _innings1Wickets = 0;
  int _innings1Balls = 0;
  List<DeliveryRecord> _innings1Deliveries = [];
  int _innings1BatterIdx = 0;

  int _innings2Runs = 0;
  int _innings2Wickets = 0;
  int _innings2Balls = 0;
  List<DeliveryRecord> _innings2Deliveries = [];
  int _innings2BatterIdx = 0;
  int _target = 0;

  // Active Ball (0-6 Number Clash)
  int? _lockedBowlerNumber;
  bool _onlineBowlerLocked = false;
  bool _onlineBatterLocked = false;
  String _onlineBattingPid = 'p1';
  DeliveryRecord? _lastDelivery;
  String _lastCommentary = "Super Over ready to begin! Pick 0–6 — matching numbers = OUT!";
  String? _winnerId;
  String? _winnerName;
  bool _isTie = false;

  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    if (widget.mode == 'local') {
      _p1Name = auth.username ?? "Player 1";
      _isVsAi = true;
      _p2Name = "Cricket AI";
      _autoFillAiTeam();
    } else {
      _isVsAi = false;
      _p2Name = "Player 2";
      _initOnline();
    }
  }

  void _autoFillAiTeam() {
    final batters = List<CricketPlayer>.from(CricketDataset.getBatters())..shuffle();
    final bowlers = List<CricketPlayer>.from(CricketDataset.getBowlers())..shuffle();
    _selectedBatters['p2'] = batters.take(2).map((p) => p.id).toList();
    final chosenBowler = bowlers.firstWhere(
      (b) => !_selectedBatters['p2']!.contains(b.id),
      orElse: () => bowlers.first,
    );
    _selectedBowlers['p2'] = chosenBowler.id;
  }

  @override
  void dispose() {
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _initOnline() async {
    if (widget.roomCode == null) return;

    try {
      final api = ref.read(platformApiServiceProvider);
      final pid = widget.localPlayerId ?? 'p1';

      final room = await api.getRoom(widget.roomCode!);
      if (room.matchState != null && mounted) {
        _applyRemoteState(room.matchState!);
      }

      _wsChannel = api.connectWebSocket(widget.roomCode!, pid);
      _wsSubscription = _wsChannel?.stream.listen((message) {
        try {
          final data = jsonDecode(message as String) as Map<String, dynamic>;
          if (data['room'] != null && data['room']['match_state'] != null && mounted) {
            _applyRemoteState(data['room']['match_state'] as Map<String, dynamic>);
          }
        } catch (_) {}
      });

      _startPolling();
    } catch (_) {}
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (widget.roomCode == null) return;
      try {
        final api = ref.read(platformApiServiceProvider);
        final room = await api.getRoom(widget.roomCode!);
        if (room.matchState != null && mounted) {
          _applyRemoteState(room.matchState!);
        }
      } catch (_) {}
    });
  }

  void _applyRemoteState(Map<String, dynamic> s) {
    setState(() {
      final rawStatus = s['status'] ?? _status;
      _status = rawStatus == 'match_finished' ? 'finished' : rawStatus;
      _currentInnings = s['current_innings'] ?? _currentInnings;
      final pids = s['player_ids'] as List<dynamic>? ?? ['p1', 'p2'];
      _p1Id = pids.isNotEmpty ? pids[0].toString() : 'p1';
      _p2Id = pids.length > 1 ? pids[1].toString() : 'p2';

      _onlineBattingPid = s['batting_player_id']?.toString() ?? (_currentInnings == 1 ? _p1Id : _p2Id);
      _onlineBowlerLocked = s['bowler_locked'] == true;
      _onlineBatterLocked = s['batter_locked'] == true;

      final pnames = s['player_names'] as Map<String, dynamic>? ?? {};
      _p1Name = pnames[_p1Id]?.toString() ?? _p1Name;
      _p2Name = pnames[_p2Id]?.toString() ?? _p2Name;

      final sel = s['selections'] as Map<String, dynamic>? ?? {};
      if (sel[_p1Id] != null) {
        _selectedBatters[_p1Id] = List<String>.from(sel[_p1Id]['batters'] ?? []);
        _selectedBowlers[_p1Id] = sel[_p1Id]['bowler']?.toString();
      }
      if (sel[_p2Id] != null) {
        _selectedBatters[_p2Id] = List<String>.from(sel[_p2Id]['batters'] ?? []);
        _selectedBowlers[_p2Id] = sel[_p2Id]['bowler']?.toString();
      }

      final in1 = s['innings_1'] as Map<String, dynamic>?;
      if (in1 != null) {
        _innings1Runs = in1['total_runs'] ?? 0;
        _innings1Wickets = in1['wickets'] ?? 0;
        _innings1Balls = in1['legal_balls'] ?? 0;
        _innings1BatterIdx = in1['active_batter_index'] ?? 0;
        final dels = in1['deliveries'] as List<dynamic>? ?? [];
        _innings1Deliveries = dels.map((d) => DeliveryRecord.fromJson(d as Map<String, dynamic>)).toList();
      }

      final in2 = s['innings_2'] as Map<String, dynamic>?;
      if (in2 != null) {
        _innings2Runs = in2['total_runs'] ?? 0;
        _innings2Wickets = in2['wickets'] ?? 0;
        _innings2Balls = in2['legal_balls'] ?? 0;
        _target = in2['target'] ?? 0;
        _innings2BatterIdx = in2['active_batter_index'] ?? 0;
        final dels = in2['deliveries'] as List<dynamic>? ?? [];
        _innings2Deliveries = dels.map((d) => DeliveryRecord.fromJson(d as Map<String, dynamic>)).toList();
      }

      if (s['last_delivery_result'] != null) {
        _lastDelivery = DeliveryRecord.fromJson(s['last_delivery_result'] as Map<String, dynamic>);
        _lastCommentary = _lastDelivery?.commentary ?? _lastCommentary;
      }
      _winnerId = s['winner_id']?.toString();
      _winnerName = s['winner_name']?.toString();
      _isTie = s['is_tie'] ?? false;
      if (_status == 'finished') {
        _recordMatchStats();
      }
    });
  }

  // Local & AI 0-6 Hand-Cricket Logic
  void _submitLocalSelection(String pid, List<String> batters, String bowler) {
    setState(() {
      _selectedBatters[pid] = batters;
      _selectedBowlers[pid] = bowler;

      if (_isVsAi && (_selectedBatters['p2']!.length < 2 || _selectedBowlers['p2'] == null)) {
        _autoFillAiTeam();
      }

      if (_selectedBatters['p1']!.length == 2 &&
          _selectedBowlers['p1'] != null &&
          _selectedBatters['p2']!.length == 2 &&
          _selectedBowlers['p2'] != null) {
        _status = 'innings_1';
        _lockedBowlerNumber = null;
        _lastCommentary = "Innings 1: $_p1Name to Bat, $_p2Name to Bowl! Pick 0–6 — matching numbers = OUT!";
      }
    });
  }

  void _handleAiNumberTurn(int humanNumber) {
    final isHumanBatting = (_currentInnings == 1);
    final aiNumber = HandCricketClash.pickAiNumber();
    _submitNumberClashBall(
      batterNumber: isHumanBatting ? humanNumber : aiNumber,
      bowlerNumber: isHumanBatting ? aiNumber : humanNumber,
    );
  }

  void _lockPassPlayBowlerNumber(int bowlerNumber) {
    setState(() {
      _lockedBowlerNumber = bowlerNumber;
      final bowlingName = _currentInnings == 1 ? _p2Name : _p1Name;
      final battingName = _currentInnings == 1 ? _p1Name : _p2Name;
      _lastCommentary = "$bowlingName locked in their secret number! Pass to $battingName to pick 0–6.";
    });
  }

  void _playPassPlayBatterNumber(int batterNumber) {
    final bowlerNumber = _lockedBowlerNumber;
    if (bowlerNumber == null) return;
    _submitNumberClashBall(
      batterNumber: batterNumber,
      bowlerNumber: bowlerNumber,
    );
  }

  Future<void> _submitOnlineNumber(int number) async {
    if (widget.roomCode == null) return;
    final myPid = widget.localPlayerId ?? _p1Id;
    final isHumanBatting = (myPid == _onlineBattingPid);
    final api = ref.read(platformApiServiceProvider);
    try {
      final room = await api.submitMove(
        roomCode: widget.roomCode!,
        playerId: myPid,
        move: {
          'action': isHumanBatting ? 'play_shot' : 'bowl_delivery',
          'number': number,
        },
      );
      if (room.matchState != null && mounted) {
        _applyRemoteState(room.matchState!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Move failed: $e")),
        );
      }
    }
  }

  void _submitNumberClashBall({required int batterNumber, required int bowlerNumber}) {
    final isInn1 = (_currentInnings == 1);
    final battingPid = isInn1 ? _p1Id : _p2Id;
    final bowlingPid = isInn1 ? _p2Id : _p1Id;

    final battingTeam = _selectedBatters[battingPid]!;
    final bowlerId = _selectedBowlers[bowlingPid]!;
    final batterId = battingTeam[isInn1 ? _innings1BatterIdx : _innings2BatterIdx];

    final batter = CricketDataset.getPlayerById(batterId)!;
    final bowler = CricketDataset.getPlayerById(bowlerId)!;

    final clash = HandCricketClash.resolve(
      batterNumber: batterNumber,
      bowlerNumber: bowlerNumber,
      batterName: batter.name,
      bowlerName: bowler.name,
    );

    final result = DeliveryRecord(
      ballNumber: (isInn1 ? _innings1Balls : _innings2Balls) + 1,
      bowlerId: bowler.id,
      batterId: batter.id,
      deliveryType: 'NUM_$bowlerNumber',
      shotType: 'NUM_$batterNumber',
      bowlerNumber: bowlerNumber,
      batterNumber: batterNumber,
      runs: clash.runs,
      isWicket: clash.isWicket,
      outcome: clash.isWicket ? 'W' : '${clash.runs}',
      commentary: clash.commentary,
    );

    setState(() {
      _lastDelivery = result;
      _lastCommentary = result.commentary;
      _lockedBowlerNumber = null;

      if (isInn1) {
        _innings1Deliveries.add(result);
        _innings1Runs += result.runs;
        _innings1Balls += 1;
        if (result.isWicket) {
          _innings1Wickets += 1;
          if (_innings1BatterIdx == 0 && _innings1Wickets < 2) {
            _innings1BatterIdx = 1;
          }
        }

        if (_innings1Balls >= 6 || _innings1Wickets >= 2) {
          _currentInnings = 2;
          _status = 'innings_2';
          _target = _innings1Runs + 1;
          _lastCommentary = "${result.commentary} Innings 1 Complete! $_p1Name scored $_innings1Runs/$_innings1Wickets. Target for $_p2Name is $_target runs.";
        }
      } else {
        _innings2Deliveries.add(result);
        _innings2Runs += result.runs;
        _innings2Balls += 1;
        if (result.isWicket) {
          _innings2Wickets += 1;
          if (_innings2BatterIdx == 0 && _innings2Wickets < 2) {
            _innings2BatterIdx = 1;
          }
        }

        if (_innings2Runs >= _target) {
          _status = 'finished';
          _winnerId = _p2Id;
          _winnerName = _p2Name;
          _lastCommentary = "${result.commentary} $_p2Name chases down the target to WIN!";
          _recordMatchStats();
        } else if (_innings2Balls >= 6 || _innings2Wickets >= 2) {
          _status = 'finished';
          if (_innings2Runs == _innings1Runs) {
            _isTie = true;
            _winnerName = "Draw";
            _lastCommentary = "${result.commentary} MATCH TIED at $_innings1Runs each!";
          } else {
            _winnerId = _p1Id;
            _winnerName = _p1Name;
            _lastCommentary = "${result.commentary} $_p1Name defends their total to WIN!";
          }
          _recordMatchStats();
        }
      }
    });
  }

  bool _statsRecorded = false;

  void _recordMatchStats() {
    if (_statsRecorded) return;
    _statsRecorded = true;
    try {
      final auth = ref.read(authProvider);
      if (!auth.isLoggedIn || auth.userId == null) return;

      final isP1 = widget.localPlayerId == null || widget.localPlayerId == _p1Id;
      final myRuns = isP1 ? _innings1Runs : _innings2Runs;
      final myWickets = isP1 ? _innings2Wickets : _innings1Wickets;

      String outcome = 'tie';
      if (!_isTie) {
        if ((isP1 && _winnerId == _p1Id) || (!isP1 && _winnerId == _p2Id)) {
          outcome = 'win';
        } else {
          outcome = 'loss';
        }
      }

      ref.read(platformApiServiceProvider).recordGameResult(
        userId: auth.userId!,
        gameId: 'cricket',
        sectionId: 'super_over',
        outcome: outcome,
        score: myRuns,
        opponentName: isP1 ? _p2Name : _p1Name,
        details: {
          'my_runs': myRuns,
          'opponent_runs': isP1 ? _innings2Runs : _innings1Runs,
          'innings1_runs': _innings1Runs,
          'innings2_runs': _innings2Runs,
          'target': _target,
        },
        extraStatsUpdate: {
          'runs': myRuns,
          'wickets': myWickets,
        },
      );
    } catch (_) {}
  }

  void _resetMatch() {
    setState(() {
      _statsRecorded = false;
      _status = 'selection';
      _currentInnings = 1;
      _selectedBatters['p1'] = [];
      _selectedBatters['p2'] = [];
      _selectedBowlers['p1'] = null;
      _selectedBowlers['p2'] = null;
      _innings1Runs = 0;
      _innings1Wickets = 0;
      _innings1Balls = 0;
      _innings1Deliveries = [];
      _innings1BatterIdx = 0;
      _innings2Runs = 0;
      _innings2Wickets = 0;
      _innings2Balls = 0;
      _innings2Deliveries = [];
      _innings2BatterIdx = 0;
      _target = 0;
      _lockedBowlerNumber = null;
      _lastDelivery = null;
      _lastCommentary = "Super Over ready to begin! Pick 0–6 — matching numbers = OUT!";
      if (_isVsAi) {
        _autoFillAiTeam();
      }
      _winnerId = null;
      _winnerName = null;
      _isTie = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09140E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2218),
        title: Text(
          "SUPER OVER DUEL",
          style: GoogleFonts.dmSerifDisplay(color: const Color(0xFFF1EBDD)),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFF1EBDD)),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: Color(0xFFE5A93C)),
            tooltip: "Demo & Rules",
            onPressed: () => GameHowToPlayDemoDialog.show(context, 'cricket'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: _status == 'selection' ? _buildSelectionView() : _buildMatchView(),
          ),
        ),
      ),
    );
  }

  // --- SELECTION VIEW ---
  Widget _buildSelectionView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Opponent Mode Toggle (VS AI vs VS Person)
          if (widget.mode == 'local') ...[
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text("VS CRICKET AI (SOLO)", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    selected: _isVsAi,
                    selectedColor: const Color(0xFFE5A93C),
                    backgroundColor: const Color(0xFF13241B),
                    labelStyle: TextStyle(color: _isVsAi ? const Color(0xFF0F1E16) : const Color(0xFFA9A396)),
                    side: BorderSide(color: _isVsAi ? const Color(0xFFE5A93C) : const Color(0xFF28543A)),
                    onSelected: (_) {
                      setState(() {
                        _isVsAi = true;
                        _p2Name = "Cricket AI";
                        _autoFillAiTeam();
                        _battersExpanded['p2'] = false;
                        _bowlersExpanded['p2'] = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text("VS PERSON (PASS & PLAY)", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    selected: !_isVsAi,
                    selectedColor: const Color(0xFF3182CE),
                    backgroundColor: const Color(0xFF13241B),
                    labelStyle: TextStyle(color: !_isVsAi ? Colors.white : const Color(0xFFA9A396)),
                    side: BorderSide(color: !_isVsAi ? const Color(0xFF3182CE) : const Color(0xFF28543A)),
                    onSelected: (_) {
                      setState(() {
                        _isVsAi = false;
                        _p2Name = "Player 2";
                        _selectedBatters['p2'] = [];
                        _selectedBowlers['p2'] = null;
                        _battersExpanded['p2'] = true;
                        _bowlersExpanded['p2'] = true;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF13241B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF28543A)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Color(0xFFE5A93C), size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Pick 2 Batters and 1 Bowler for the 6-ball Super Over. On each ball, both sides choose 0–6: matching numbers = OUT, otherwise batter scores their number!",
                    style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFE2DDD1)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Universal Search Bar
          TextField(
            style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFF1EBDD)),
            decoration: InputDecoration(
              hintText: "Search player by name or country (e.g. Kohli, Head, Bumrah, Warne, Australia)...",
              hintStyle: GoogleFonts.inter(fontSize: 12, color: const Color(0xFFA9A396)),
              prefixIcon: const Icon(Icons.search, size: 16, color: Color(0xFFE5A93C)),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 16, color: Color(0xFFA9A396)),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF13241B),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF28543A))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF28543A))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE5A93C))),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
          ),
          const SizedBox(height: 20),

          _buildTeamSelectionCard(
            playerId: _p1Id,
            playerName: _p1Name,
            accentColor: const Color(0xFF3182CE),
          ),
          const SizedBox(height: 24),

          _buildTeamSelectionCard(
            playerId: _p2Id,
            playerName: _p2Name,
            accentColor: const Color(0xFFDD6B20),
          ),
          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                final myPid = widget.mode == 'online' ? (widget.localPlayerId ?? _p1Id) : _p1Id;
                final myBatters = _selectedBatters[myPid] ?? [];
                final myBowler = _selectedBowlers[myPid];
                if (widget.mode == 'online') {
                  if (myBatters.length != 2 || myBowler == null || widget.roomCode == null) return null;
                  return () async {
                    try {
                      final api = ref.read(platformApiServiceProvider);
                      final room = await api.submitMove(
                        roomCode: widget.roomCode!,
                        playerId: myPid,
                        move: {
                          'action': 'select_players',
                          'batters': myBatters,
                          'bowler': myBowler,
                        },
                      );
                      if (room.matchState != null && mounted) {
                        _applyRemoteState(room.matchState!);
                      }
                    } catch (_) {}
                  };
                }
                final p2Ready = _isVsAi ||
                    ((_selectedBatters[_p2Id]?.length ?? 0) == 2 && _selectedBowlers[_p2Id] != null);
                if (myBatters.length == 2 && myBowler != null && p2Ready) {
                  return () => _submitLocalSelection(myPid, myBatters, myBowler);
                }
                return null;
              }(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE5A93C),
                foregroundColor: const Color(0xFF0F1E16),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                widget.mode == 'online' ? "LOCK IN SQUAD" : "START SUPER OVER MATCH",
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<CricketPlayer> _getEligibleBatters() {
    return CricketDataset.getBatters().where((p) {
      if (_batterFilter == 'Pure Batters' && p.role != 'Batter') return false;
      if (_batterFilter == 'Wicket-Keepers' && p.role != 'Wicket-Keeper') return false;
      if (_batterFilter == 'All-Rounders' && p.role != 'All-Rounder') return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = p.name.toLowerCase().contains(q) || p.country.toLowerCase().contains(q) || p.role.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  List<CricketPlayer> _getEligibleBowlers() {
    return CricketDataset.getBowlers().where((p) {
      if (_bowlerFilter == 'Fast Bowlers' && !(p.bowlingStyle.toLowerCase().contains('fast') || p.bowlingStyle.toLowerCase().contains('medium') || p.bowlingStyle.toLowerCase().contains('pace'))) return false;
      if (_bowlerFilter == 'Spin Bowlers' && !(p.bowlingStyle.toLowerCase().contains('spin') || p.bowlingStyle.toLowerCase().contains('orthodox') || p.bowlingStyle.toLowerCase().contains('break') || p.bowlingStyle.toLowerCase().contains('googly'))) return false;
      if (_bowlerFilter == 'All-Rounders' && p.role != 'All-Rounder') return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = p.name.toLowerCase().contains(q) || p.country.toLowerCase().contains(q) || p.bowlingStyle.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Widget _buildTeamSelectionCard({
    required String playerId,
    required String playerName,
    required Color accentColor,
  }) {
    final batters = _selectedBatters[playerId] ?? [];
    final bowler = _selectedBowlers[playerId];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101E17),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: accentColor,
                    child: Text(
                      playerName[0],
                      style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    playerName,
                    style: GoogleFonts.dmSerifDisplay(fontSize: 16, color: const Color(0xFFF1EBDD)),
                  ),
                ],
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE5A93C),
                  side: const BorderSide(color: Color(0xFFD5A84B)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: () async {
                  final eligible = CricketDataset.allPlayers.where((p) => !batters.contains(p.id) && bowler != p.id).toList();
                  final picked = await ChitBowlDialog.show(
                    context,
                    title: "$playerName's Lucky Dip",
                    subtitle: "Draw a folded paper chit from the antique auction bowl!",
                    eligiblePlayers: eligible,
                  );
                  if (picked != null) {
                    setState(() {
                      if (picked.role == 'Bowler' && bowler == null) {
                        _selectedBowlers[playerId] = picked.id;
                      } else if (batters.length < 2) {
                        batters.add(picked.id);
                      } else if (bowler == null) {
                        _selectedBowlers[playerId] = picked.id;
                      }
                    });
                  }
                },
                icon: const Icon(Icons.casino, size: 14, color: Color(0xFFE5A93C)),
                label: Text("DRAW FROM CHIT BOWL 📜", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Batters selection collapsible header
          InkWell(
            onTap: () {
              setState(() {
                _battersExpanded[playerId] = !(_battersExpanded[playerId] ?? true);
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF13241B),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF28543A)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text("🏏", style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 8),
                      Text(
                        "SELECT 2 BATTERS (${batters.length}/2)",
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFE2DDD1)),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (batters.length < 2)
                        InkWell(
                          onTap: () async {
                            final eligible = CricketDataset.getBatters().where((p) => !batters.contains(p.id)).toList();
                            final picked = await ChitBowlDialog.show(
                              context,
                              title: "Draw Batter for $playerName",
                              subtitle: "Pick a random batter from the bowl of chits!",
                              eligiblePlayers: eligible,
                            );
                            if (picked != null) {
                              setState(() {
                                if (batters.length < 2) batters.add(picked.id);
                              });
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Row(
                              children: [
                                const Icon(Icons.touch_app, size: 12, color: Color(0xFF63B3ED)),
                                const SizedBox(width: 4),
                                Text("Chit", style: GoogleFonts.inter(fontSize: 10, color: const Color(0xFF63B3ED), fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      Icon(
                        (_battersExpanded[playerId] ?? true) ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: const Color(0xFFE5A93C),
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_battersExpanded[playerId] ?? true) ...[
            const SizedBox(height: 8),
            // Batter Category Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Pure Batters', 'Wicket-Keepers', 'All-Rounders'].map((cat) {
                  final isSelected = _batterFilter == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6, bottom: 4),
                    child: ChoiceChip(
                      label: Text(cat, style: GoogleFonts.inter(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                      selected: isSelected,
                      selectedColor: const Color(0xFF28543A),
                      backgroundColor: const Color(0xFF13241B),
                      labelStyle: TextStyle(color: isSelected ? const Color(0xFFE5A93C) : const Color(0xFFA9A396)),
                      side: BorderSide(color: isSelected ? const Color(0xFFE5A93C) : const Color(0xFF1E3A2B)),
                      onSelected: (val) {
                        if (val) setState(() => _batterFilter = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Responsive Batter Grid (10 in desktop, 8 in tablet, 5 in medium, 3 in mobile)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _getResponsiveColumns(context),
                childAspectRatio: 3.6,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemCount: _getEligibleBatters().length,
              itemBuilder: (ctx, idx) {
                final p = _getEligibleBatters()[idx];
                final isSel = batters.contains(p.id);

                return InkWell(
                  onTap: () {
                    setState(() {
                      if (isSel) {
                        batters.remove(p.id);
                      } else if (batters.length < 2) {
                        batters.add(p.id);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                              color: isSel ? accentColor : const Color(0xFFA9A396),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSel ? accentColor : Colors.transparent,
                            border: Border.all(
                              color: isSel ? accentColor : const Color(0xFF4A5568),
                              width: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 16),

          // Bowlers selection collapsible header
          InkWell(
            onTap: () {
              setState(() {
                _bowlersExpanded[playerId] = !(_bowlersExpanded[playerId] ?? true);
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF13241B),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF28543A)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text("🎯", style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 8),
                      Text(
                        "SELECT 1 BOWLER (${bowler != null ? '1/1' : '0/1'})",
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFE2DDD1)),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (bowler == null)
                        InkWell(
                          onTap: () async {
                            final eligible = CricketDataset.getBowlers().where((p) => !batters.contains(p.id)).toList();
                            final picked = await ChitBowlDialog.show(
                              context,
                              title: "Draw Bowler for $playerName",
                              subtitle: "Pick a random strike bowler from the bowl of chits!",
                              eligiblePlayers: eligible,
                            );
                            if (picked != null) {
                              setState(() {
                                _selectedBowlers[playerId] = picked.id;
                              });
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Row(
                              children: [
                                const Icon(Icons.touch_app, size: 12, color: Color(0xFFED8936)),
                                const SizedBox(width: 4),
                                Text("Chit", style: GoogleFonts.inter(fontSize: 10, color: const Color(0xFFED8936), fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      Icon(
                        (_bowlersExpanded[playerId] ?? true) ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: const Color(0xFFE5A93C),
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_bowlersExpanded[playerId] ?? true) ...[
            const SizedBox(height: 8),
            // Bowler Category Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Fast Bowlers', 'Spin Bowlers', 'All-Rounders'].map((cat) {
                  final isSelected = _bowlerFilter == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6, bottom: 4),
                    child: ChoiceChip(
                      label: Text(cat, style: GoogleFonts.inter(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                      selected: isSelected,
                      selectedColor: const Color(0xFF28543A),
                      backgroundColor: const Color(0xFF13241B),
                      labelStyle: TextStyle(color: isSelected ? const Color(0xFFE5A93C) : const Color(0xFFA9A396)),
                      side: BorderSide(color: isSelected ? const Color(0xFFE5A93C) : const Color(0xFF1E3A2B)),
                      onSelected: (val) {
                        if (val) setState(() => _bowlerFilter = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Responsive Bowler Grid (10 in desktop, 8 in tablet, 5 in medium, 3 in mobile)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _getResponsiveColumns(context),
                childAspectRatio: 3.6,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemCount: _getEligibleBowlers().length,
              itemBuilder: (ctx, idx) {
                final p = _getEligibleBowlers()[idx];
                final isSel = bowler == p.id;

                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedBowlers[playerId] = isSel ? null : p.id;
                    });
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                              color: isSel ? const Color(0xFFE5A93C) : const Color(0xFFA9A396),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSel ? const Color(0xFFE5A93C) : Colors.transparent,
                            border: Border.all(
                              color: isSel ? const Color(0xFFE5A93C) : const Color(0xFF4A5568),
                              width: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // --- MATCH VIEW ---
  Widget _buildMatchView() {
    final isInn1 = (_currentInnings == 1);
    final battingPid = isInn1 ? _p1Id : _p2Id;
    final bowlingPid = isInn1 ? _p2Id : _p1Id;
    final battingName = isInn1 ? _p1Name : _p2Name;
    final bowlingName = isInn1 ? _p2Name : _p1Name;

    final runs = isInn1 ? _innings1Runs : _innings2Runs;
    final wickets = isInn1 ? _innings1Wickets : _innings2Wickets;
    final balls = isInn1 ? _innings1Balls : _innings2Balls;
    final deliveries = isInn1 ? _innings1Deliveries : _innings2Deliveries;

    final battingTeam = _selectedBatters[battingPid] ?? ['virat_kohli', 'rohit_sharma'];
    final bowlerId = _selectedBowlers[bowlingPid] ?? 'jasprit_bumrah';
    final batterId = battingTeam[isInn1 ? _innings1BatterIdx : _innings2BatterIdx];

    final activeBatter = CricketDataset.getPlayerById(batterId) ?? CricketDataset.allPlayers[0];
    final activeBowler = CricketDataset.getPlayerById(bowlerId) ?? CricketDataset.allPlayers[15];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Scoreboard Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF162B20), Color(0xFF0F1E16)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2E5E41), width: 1.5),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "INNINGS $_currentInnings : $battingName",
                          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFE5A93C)),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            TweenAnimationBuilder<int>(
                              tween: IntTween(begin: 0, end: runs),
                              duration: const Duration(milliseconds: 350),
                              builder: (context, animRuns, _) => Text(
                                "$animRuns/$wickets",
                                style: GoogleFonts.fredoka(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFFEF3C7),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "(${balls ~/ 6}.${balls % 6} / 1.0 Ov)",
                              style: GoogleFonts.fredoka(fontSize: 15, color: const Color(0xFFA7F3D0)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (!isInn1) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F382A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF38684D)),
                        ),
                        child: Column(
                          children: [
                            Text("TARGET", style: GoogleFonts.inter(fontSize: 10, color: const Color(0xFFA9A396))),
                            Text("$_target", style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: const Color(0xFFE5A93C))),
                            Text(
                              "${_target - runs} to win off ${6 - balls}b",
                              style: GoogleFonts.inter(fontSize: 10, color: const Color(0xFF81E6D9)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                // Ball tracker
                Row(
                  children: [
                    Text("OVERS: ", style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFA9A396))),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Row(
                        children: List.generate(6, (idx) {
                          final isBowled = idx < deliveries.length;
                          final del = isBowled ? deliveries[idx] : null;
                          Color bg = const Color(0xFF1B2F24);
                          Color textCol = const Color(0xFFA9A396);
                          String txt = "-";

                          if (del != null) {
                            if (del.isWicket) {
                              bg = const Color(0xFFE53E3E);
                              textCol = Colors.white;
                              txt = "W";
                            } else if (del.runs == 6) {
                              bg = const Color(0xFF805AD5);
                              textCol = Colors.white;
                              txt = "6";
                            } else if (del.runs == 4) {
                              bg = const Color(0xFF3182CE);
                              textCol = Colors.white;
                              txt = "4";
                            } else {
                              bg = const Color(0xFF28543A);
                              textCol = const Color(0xFFF1EBDD);
                              txt = "${del.runs}";
                            }
                          }

                          return Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: bg,
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF3B684D)),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              txt,
                              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: textCol),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Animated Cartoon Hand-Cricket Stadium Clash Arena
          HandClashArena(
            batter: activeBatter,
            bowler: activeBowler,
            battingTeamName: battingName,
            bowlingTeamName: bowlingName,
            lastBatterNumber: _lastDelivery?.batterNumber,
            lastBowlerNumber: _lastDelivery?.bowlerNumber,
            lastWasWicket: _lastDelivery?.isWicket,
            ballSequence: _innings1Balls + _innings2Balls,
            bowlerLockedMystery: (!_isVsAi && widget.mode == 'local' && _lockedBowlerNumber != null) ||
                (widget.mode == 'online' && _onlineBowlerLocked && !_onlineBatterLocked),
          ),

          const SizedBox(height: 14),

          // Commentary & Last Result Ticker
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1E16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF28543A)),
            ),
            child: Row(
              children: [
                const Icon(Icons.comment_outlined, size: 16, color: Color(0xFFE5A93C)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _lastCommentary,
                    style: GoogleFonts.inter(fontSize: 11.5, color: const Color(0xFFF1EBDD)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_status == 'finished') ...[
            // Playful Victory Result Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F3B2C), Color(0xFF102117)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF59E0B), width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withOpacity(0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text("🏆", style: TextStyle(fontSize: 42))
                      .animate()
                      .scale(begin: const Offset(0.5, 0.5), end: const Offset(1.0, 1.0), curve: Curves.elasticOut, duration: 500.ms),
                  const SizedBox(height: 6),
                  Text(
                    _isTie ? "MATCH TIED!" : "$_winnerName WINS!",
                    style: GoogleFonts.fredoka(fontSize: 28, fontWeight: FontWeight.w700, color: const Color(0xFFFBBF24)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "$_p1Name: $_innings1Runs/$_innings1Wickets  vs  $_p2Name: $_innings2Runs/$_innings2Wickets",
                    style: GoogleFonts.fredoka(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _resetMatch,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: const Color(0xFF0F1E16),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text("PLAY AGAIN", style: GoogleFonts.fredoka(fontWeight: FontWeight.w700, fontSize: 14)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF34D399), width: 1.5),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text("RETURN TO HUB", style: GoogleFonts.fredoka(fontWeight: FontWeight.w600, fontSize: 14)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ).animate().scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), curve: Curves.easeOutBack),
          ] else ...[
            HandCricketNumberPad(
              isVsAi: _isVsAi,
              isOnline: widget.mode == 'online',
              isHumanBatting: widget.mode == 'online'
                  ? ((widget.localPlayerId ?? _p1Id) == _onlineBattingPid)
                  : (_currentInnings == 1),
              battingName: battingName,
              bowlingName: bowlingName,
              lockedBowlerNumber: _lockedBowlerNumber,
              bowlerAlreadyLocked: _onlineBowlerLocked,
              batterAlreadyLocked: _onlineBatterLocked,
              lastBatterNumber: _lastDelivery?.batterNumber,
              lastBowlerNumber: _lastDelivery?.bowlerNumber,
              lastWasWicket: _lastDelivery?.isWicket,
              onAiTurnSubmit: _handleAiNumberTurn,
              onLockBowlerNumber: _lockPassPlayBowlerNumber,
              onPlayBatterNumber: _playPassPlayBatterNumber,
              onOnlineSubmitNumber: _submitOnlineNumber,
            ),
          ],
        ],
      ),
    );
  }
}
