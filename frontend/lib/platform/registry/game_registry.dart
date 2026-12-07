import 'package:flutter/material.dart';
import '../models/game_model.dart';

class PlayNedGameRegistry {
  static final List<GameMetadata> allGames = [
    const GameMetadata(
      id: 'hangman',
      name: 'Hangman Reimagined',
      tagline: 'A modern, strategic word discovery deduction game.',
      description:
          'Decipher hidden vocabulary words letter-by-letter with word DNA analytics, progressive hints, dynamic combos, 100 level tiers, and 1v1 turn-based duels.',
      category: 'Word / Puzzle',
      minPlayers: 1,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: true,
      estimatedDurationMinutes: 3,
      accentColor: Color(0xFFD5A84B),
      backgroundColor: Color(0xFF1E1912),
      icon: Icons.spellcheck,
      rulesSummary: [
        'Guess secret letters one-by-one to reveal the hidden word.',
        'Incorrect letter guesses cost one heart out of 5 total.',
        'Gain multiplier bonuses for consecutive correct letter guesses.',
        'Inspect Word DNA metrics (length, vowel/consonant count, repeated letters).',
        'Progress through 100 escalating difficulty tiers or battle in 1v1 duels.',
      ],
    ),
    const GameMetadata(
      id: 'dots_and_boxes',
      name: 'Dots & Boxes',
      tagline: 'Classic territorial line-drawing strategy.',
      description:
          'Connect adjacent dots with horizontal and vertical lines. Close the 4th wall of any box to claim it for points and earn an immediate extra turn!',
      category: 'Strategy',
      minPlayers: 2,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: true,
      estimatedDurationMinutes: 5,
      accentColor: Color(0xFF4E89FF),
      backgroundColor: Color(0xFF0F1B2C),
      icon: Icons.grid_on,
      rulesSummary: [
        'Take turns drawing one line between two adjacent dots.',
        'Horizontal and vertical segments can be placed anywhere on the grid.',
        'When you place the 4th closing line of a box, you capture it and score 1 point.',
        'Capturing a box gives you an immediate bonus turn!',
        'The player with the most captured boxes when the grid is full wins the match.',
      ],
    ),
    const GameMetadata(
      id: 'quoridor',
      name: 'Quoridor',
      tagline: 'Mensa-awarded maze race and tactical wall blocking.',
      description:
          'Navigate your pawn across a 9x9 board to the opposite goal line. On each turn, either advance your pawn or place a 2-space wall to obstruct and divert your opponents—without ever completely sealing off their escape path!',
      category: 'Strategy',
      minPlayers: 2,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 8,
      accentColor: Color(0xFFE57373),
      backgroundColor: Color(0xFF2A1414),
      icon: Icons.view_quilt,
      rulesSummary: [
        'Start on your baseline. The goal is to reach any cell on the opposite side of the board first.',
        'On your turn, either move your pawn 1 square orthogonally OR place a 2-tile wall.',
        'Walls block passages between squares. They can be oriented horizontally or vertically.',
        'Walls cannot cross or overlap existing walls.',
        'Critical rule: You may NEVER completely block a player\'s path to their goal line.',
        'Pawn jumping: If an opponent is in an adjacent square, you can jump over them.',
      ],
    ),
    const GameMetadata(
      id: 'pentago',
      name: 'Pentago',
      tagline: 'The Mind-Twisting 5-in-a-row game with a rotating twist.',
      description:
          'Place a marble on a 6x6 grid, then twist any of the four 3x3 quadrants 90 degrees. Form 5-in-a-row horizontally, vertically, or diagonally to triumph in this fast Swedish strategy classic.',
      category: 'Board',
      minPlayers: 2,
      maxPlayers: 2,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 6,
      accentColor: Color(0xFF48BB78),
      backgroundColor: Color(0xFF13231A),
      icon: Icons.rotate_right,
      rulesSummary: [
        'Played on a 6x6 board composed of four rotatable 3x3 quadrants.',
        'Each turn has two phases: (1) Place a marble in any empty cell, (2) Twist any 3x3 quadrant 90° clockwise or counter-clockwise.',
        'Form 5 of your marbles in a row (horizontal, vertical, or diagonal) to win.',
        'A win can be created either during the marble placement or after the twist.',
        'If a rotation creates 5-in-a-row for both players simultaneously, the game ends in a Draw.',
      ],
    ),
    const GameMetadata(
      id: 'shut_the_box',
      name: 'Shut the Box',
      tagline: 'Roll the dice, shut the tiles, and aim for zero penalty points.',
      description:
          'A classic traditional pub and strategy game of dice, math, and risk. Roll the dice and flip down open numbered tiles matching your dice sum. Can you shut the entire box?',
      category: 'Casual / Math',
      minPlayers: 1,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 4,
      accentColor: Color(0xFFE5A93C),
      backgroundColor: Color(0xFF1D180F),
      icon: Icons.casino,
      rulesSummary: [
        'Numbered tiles (1 to 9) start upright in the open position.',
        'On your turn, roll the dice to get a target sum (e.g. 3 + 5 = 8).',
        'Select any combination of open tiles that add up exactly to the dice sum (e.g. 8, or 1+7, or 3+5, or 1+2+5).',
        'Flipped tiles remain shut for the remainder of your round.',
        'If remaining open tiles sum to 6 or less, you may choose to roll only 1 die.',
        'When no open tiles can equal your dice sum, your turn ends. Your penalty score is the sum of remaining open tiles.',
        'Lowest penalty score wins! Shutting all 9 tiles scores a perfect 0 (Grand Slam Victory)!',
      ],
    ),
    const GameMetadata(
      id: 'cricket',
      name: 'Cricket Hub',
      tagline: 'Super Over duels, tactical Stat Clashes, and trivia challenges.',
      description:
          'The ultimate PlayNed cricket arena. Play fast-paced 6-ball Super Over duels with authentic batsman-bowler tactical matchups, test your cricketing intellect in Stat Clash squad drafting, and conquer the Cricket Challenge Hub with trivia, timelines, and higher/lower battles.',
      category: 'Sports / Strategy',
      minPlayers: 1,
      maxPlayers: 2,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 5,
      accentColor: Color(0xFFE5A93C),
      backgroundColor: Color(0xFF0C1914),
      icon: Icons.sports_cricket,
      rulesSummary: [
        'Super Over Duel: Pick 2 batters and 1 bowler. Battle in a 6-ball innings vs AI or a friend. Both sides pick a number from 0 to 6—matching numbers mean OUT, otherwise the batter scores their number.',
        'Cricket Draft: Snake-draft a 5-player squad and play a 5-over 0–6 number clash vs AI or a friend.',
        'Stat Clash: Draft a squad of 5 real cricket legends to get closest to the target statistic without busting!',
        'Cricket Challenge Hub: Test your knowledge in Who Am I?, Higher/Lower, Stat or Fiction, and Guess The Legend mini-games.',
      ],
    ),
    const GameMetadata(
      id: 'reversi',
      name: 'Reversi & Othello',
      tagline: 'A minute to learn, a lifetime to master. Flip your opponent\'s discs.',
      description:
          'The legendary strategic disc-flipping board game. Trap opponent discs between your own in straight lines to flip them to your colour. Features both Modern Othello (fixed opening) and Classic Reversi (custom 4-disc center opening) with AI opponents and real-time multiplayer.',
      category: 'Strategy',
      minPlayers: 1,
      maxPlayers: 2,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 10,
      accentColor: Color(0xFF10B981),
      backgroundColor: Color(0xFF0A1F16),
      icon: Icons.adjust,
      rulesSummary: [
        'Sandwich Rule: Place a disc on an empty square to sandwich one or more opponent discs in any straight line (horizontal, vertical, or diagonal).',
        'Chain Flipping: All trapped opponent discs in all 8 directions flip to your colour simultaneously.',
        'Mandatory Flips: You may only place a disc if it captures and flips at least one opposing disc. If no moves are possible, you must pass.',
        'Variants: Choose between Modern Othello (standard 4-center setup) or Classic Reversi (custom opening & 32-disc quota).',
        'Corner Supremacy: Corner squares can never be flipped once captured. Beware of adjacent C and X squares!',
        'Victory Condition: When neither player can move or the board is filled, the player with the most discs wins.',
      ],
    ),
    const GameMetadata(
      id: 'ultimate_tic_tac_toe',
      name: 'Ultimate Tic-Tac-Toe',
      tagline: 'Tic-Tac-Toe, but every move decides where your opponent plays next.',
      description:
          'The recursive strategy masterwork. One 3x3 macro board containing 9 micro Tic-Tac-Toe boards. Each micro-cell you choose forces your opponent to play their next turn inside the corresponding micro-board. Win small boards to claim macro cells, and connect 3 macro boards in a row to win the ultimate match!',
      category: 'Strategy',
      minPlayers: 2,
      maxPlayers: 2,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 10,
      accentColor: Color(0xFFF59E0B),
      backgroundColor: Color(0xFF1E170C),
      icon: Icons.grid_3x3,
      rulesSummary: [
        'Macro Board: The game consists of a 3x3 macro grid of 9 smaller 3x3 Tic-Tac-Toe micro boards (81 cells total).',
        'Target Board Routing: The cell chosen within any micro board dictates the exact micro board the next player must play in (e.g. bottom-right cell sends opponent to bottom-right micro board).',
        'Free Move Rule: If you are sent to a micro board that has already been won or filled, you receive a Free Move and may play in ANY open micro board.',
        'Micro Victory: Form 3-in-a-row (horizontal, vertical, or diagonal) inside any micro board to claim that entire board with your symbol.',
        'Ultimate Victory: Claim 3 micro boards in a row on the macro grid to triumph and win the match!',
      ],
    ),
    const GameMetadata(
      id: 'bingo',
      name: 'Bingo',
      tagline: 'Write 1–25 once. Take turns calling. Cross 5 in a row!',
      description:
          'Classic 1–25 paper-and-pencil Bingo on a 5x5 grid. Fill every number from 1 to 25 once with no repeats, take turns calling numbers from your grid, cross them off together, and shout Bingo when you complete 5 in a row!',
      category: 'Casual / Luck / Puzzle',
      minPlayers: 1,
      maxPlayers: 2,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 5,
      accentColor: Color(0xFFF59E0B),
      backgroundColor: Color(0xFF16140E),
      icon: Icons.grid_on,
      rulesSummary: [
        'Draw a 5x5 grid (5 rows by 5 columns).',
        'Fill the grid with the numbers 1 to 25 in any order—each number appears only once with no repeats.',
        'Players take turns calling out an uncrossed number (1–25) from their grid.',
        'Everyone crosses out that called number on their own 5x5 grid.',
        'Complete 5 crossed-out numbers in a row—horizontally, vertically, or diagonally—and shout Bingo!',
      ],
    ),
    const GameMetadata(
      id: 'raja_mantri_chor_sipahi',
      name: 'Raja Mantri Chor Sipahi',
      tagline: 'Chit-drawing deduction party game.',
      description:
          'A traditional Indian 4-player bluffing and deduction classic. Draw your secret chit: Raja commands, Mantri deduces, Sipahi guards, and Chor sneaks! Find the thief to claim kingdom glory.',
      category: 'Classic Indian Games / Party Games',
      minPlayers: 4,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 8,
      accentColor: Color(0xFFD97706),
      backgroundColor: Color(0xFF18130C),
      icon: Icons.military_tech,
      rulesSummary: [
        'Exactly 4 players per round receive one random secret chit: Raja, Mantri, Sipahi, or Chor.',
        'Scoring is fixed per role held: Raja = 1000 pts, Mantri = 0 pts, Sipahi = 500 pts, Chor = 800 pts.',
        'Phase 1: Each player privately views their role chit without revealing it to others.',
        'Phase 2: Raja announces their regal presence ("Mera Mantri Kaun Hai?").',
        'Phase 3: The Mantri steps forward to serve the crown.',
        'Phase 4: The Mantri must guess who the hidden Chor is between the two remaining unrevealed players.',
        'Phase 5: All roles are revealed, round points awarded, and scores accumulate across rounds!',
      ],
    ),
    const GameMetadata(
      id: 'bluff',
      name: 'Bluff / Cheat',
      tagline: 'Play cards face-down, declare ranks, and call bluffs!',
      description:
          'Classic 3–6 player deception card game. Discard cards face-down and claim they match the required sequential rank. Tell the truth or bluff your way to an empty hand—just don\'t get caught!',
      category: 'Classic Card Games / Party Games',
      minPlayers: 3,
      maxPlayers: 6,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 8,
      accentColor: Color(0xFF8B5CF6),
      backgroundColor: Color(0xFF151022),
      icon: Icons.style,
      rulesSummary: [
        'Standard 52-card deck dealt fairly among 3 to 6 players.',
        'Starting rank is Ace (A). Ranks advance sequentially: A -> 2 -> 3 -> ... -> K -> A.',
        'On your turn, play 1 or more cards face-down in the center pile and declare the required rank.',
        'You may play truthful cards or bluff with any other cards from your hand.',
        'Any opponent can call "Bluff!" before the next turn begins.',
        'If caught bluffing, the bluffer takes the entire central pile. If truthful, the challenger takes the pile.',
        'Win by emptying your hand and surviving any challenge on your final play!',
      ],
    ),
    const GameMetadata(
      id: 'spyfall',
      name: 'Spyfall',
      tagline: 'Ask subtle questions, blend in or deduce the hidden spy!',
      description:
          'A classic social deduction and deception party game for 3 to 8 players. Everyone is given a secret location dossier except the hidden Spy. Non-spies probe each other with clever questions to expose the Spy, while the Spy tries to deduce the secret location without getting caught!',
      category: 'Social Deduction / Party Games',
      minPlayers: 3,
      maxPlayers: 8,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 8,
      accentColor: Color(0xFFE11D48),
      backgroundColor: Color(0xFF1A0E13),
      icon: Icons.fingerprint,
      rulesSummary: [
        'Each round, all players receive the same secret location—except one player who is secretly assigned as the SPY.',
        'The Spy has no location information and must blend in seamlessly.',
        'Players take turns asking each other probing questions about the environment (e.g., "Is it cold here?", "Are uniforms required?").',
        'Answers must be subtle: specific enough to prove you know the location, but vague enough not to give it away to the Spy.',
        'At any time, players can accuse a suspect of being the Spy. If a strict majority votes "Guilty", the suspect is convicted.',
        'If the Spy is convicted or remaining in the shadows, the Spy can attempt to guess the secret location.',
        'Spy scores +3 for guessing the location correctly, or +2 for surviving undetected. Non-spies score +2 for convicting the Spy.',
      ],
    ),
    const GameMetadata(
      id: 'mafia',
      name: 'Mafia / Werewolf',
      tagline: 'Deceive, deduce, and eliminate in the ultimate social deduction game.',
      description:
          'A tense, conspiratorial party game for 5 to 12 players. The Town must uncover and exile hidden Mafia conspirators before the Mafia outnumbers them, with help from a nighttime Doctor and Detective.',
      category: 'Social Deduction / Party Games',
      minPlayers: 5,
      maxPlayers: 12,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: true,
      estimatedDurationMinutes: 10,
      accentColor: Color(0xFFDC2626),
      backgroundColor: Color(0xFF1C0D0D),
      icon: Icons.groups_2_rounded,
      rulesSummary: [
        'Secret roles are assigned at the beginning: Villagers, Doctor, Detective, and Mafia (plus optional Jester and Bodyguard).',
        'Night Phase: The town sleeps while the Mafia chooses a hit target, the Doctor protects a patient, and the Detective investigates a suspect.',
        'Morning Phase: Casualties from the night are announced to the surviving townspeople.',
        'Day Discussion: Survivors debate, question alibis, and share deduction clues under a timed clock.',
        'Day Voting: Players cast secret or open votes to exile a suspect. Ties result in no exile.',
        'Victory Conditions: Town wins when all Mafia are eliminated. Mafia wins when they equal or outnumber the living Town. Jester wins if exiled by vote.',
      ],
    ),
    const GameMetadata(
      id: 'higher_or_lower',
      name: 'Higher or Lower',
      tagline: 'High-stakes card rank prediction and streak management.',
      description:
          'Predict whether the next card dealt from a shuffled deck is higher or lower in rank than the current card. Build winning streaks, bank points, or risk it all!',
      category: 'Cards / Casual',
      minPlayers: 1,
      maxPlayers: 4,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 4,
      accentColor: Color(0xFF6366F1),
      backgroundColor: Color(0xFF14142B),
      icon: Icons.unfold_more,
      rulesSummary: [
        'A card is dealt face-up on the table.',
        'Predict whether the next card will be Higher or Lower.',
        'Aces can be low (1) or high depending on mode.',
        'Equal rank cards trigger a tie push or penalty depending on mode.',
        'Consecutive correct predictions compound your score multiplier.',
      ],
    ),
    const GameMetadata(
      id: 'deepdive',
      name: 'DeepDive',
      tagline: 'Think deeper. Answer smarter. Score higher.',
      description:
          'An original rare-answer trivia game where the smartest answer isn\'t always the most obvious one. Submit factually valid answers that fewer players pick to earn up to 100 rarity points per question across Solo Daily Dive, Quick Dive, Friend Challenge, Party, Category, and Endless modes.',
      category: 'Trivia / Strategy',
      minPlayers: 1,
      maxPlayers: 8,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 5,
      accentColor: Color(0xFF0EA5E9),
      backgroundColor: Color(0xFF0B131E),
      icon: Icons.waves,
      rulesSummary: [
        'Each standard match consists of 7 questions across 15 curated categories.',
        'Submit one free-text answer per question within the server countdown.',
        'Every answer is validated for factual accuracy—wrong or blank answers always earn 0 points.',
        'Rarity Score = 100 × (1 − n/N), rewarding valid answers chosen by fewer players.',
        'In multiplayer, all answers remain strictly hidden until everyone locks in or time expires.',
      ],
    ),
    const GameMetadata(
      id: 'perception_arena',
      name: 'Perception Arena',
      tagline: 'Estimate. Predict. Tune. Outperceive.',
      description:
          'An original 8-challenge perception arcade testing Count, Track, Angle, Tempo, Split, Color Sense, Shape Balance, and Sequence Recall across Daily, Quick Play, Survival, Ghost, Weekend, Tournament, and real-time Multiplayer Duel & Party modes.',
      category: 'Perception / Arcade',
      minPlayers: 1,
      maxPlayers: 8,
      supportsLocal: true,
      supportsOnline: true,
      supportsTeams: false,
      estimatedDurationMinutes: 6,
      accentColor: Color(0xFFD5A84B),
      backgroundColor: Color(0xFF121210),
      icon: Icons.visibility_rounded,
      rulesSummary: [
        'Master 8 perception disciplines: Count, Track, Angle, Tempo, Split, Color Sense, Shape Balance, and Sequence Recall.',
        'Accuracy drives up to 88% of your 1,000-point score per round, with a small precision speed bonus.',
        'Daily Challenge puts every player worldwide on the exact same 8-game gauntlet (8,000 pts max).',
        'Survival Mode starts at 100 HP with escalating difficulty; Ghost Challenges let friends compare skills asynchronously.',
        'Duel (2P) and Party (2–8P) keep opponent submissions hidden until everyone locks in.',
      ],
    ),
  ];

  static const List<String> categories = [
    'All',
    'Trivia',
    'Board',
    'Strategy',
    'Word & Puzzle',
    'Sports',
    'Casual',
    'Party',
  ];

  static List<GameMetadata> filterGames(
    List<GameMetadata> games,
    String selectedCategory, {
    String query = '',
  }) {
    final trimmedQuery = query.trim().toLowerCase();
    return games.where((g) {
      if (trimmedQuery.isNotEmpty) {
        final haystack =
            '${g.name} ${g.tagline} ${g.category} ${g.id}'.toLowerCase();
        if (!haystack.contains(trimmedQuery)) return false;
      }
      if (selectedCategory == 'All') return true;
      final cat = g.category.toLowerCase();
      switch (selectedCategory) {
        case 'Trivia':
          return cat.contains('trivia') || g.id == 'deepdive';
        case 'Board':
          return cat.contains('board') ||
              g.id == 'quoridor' ||
              g.id == 'pentago' ||
              g.id == 'dots_and_boxes' ||
              g.id == 'reversi';
        case 'Strategy':
          return cat.contains('strat') ||
              g.id == 'quoridor' ||
              g.id == 'pentago' ||
              g.id == 'cricket' ||
              g.id == 'ultimate_tic_tac_toe' ||
              g.id == 'deepdive';
        case 'Word & Puzzle':
          return cat.contains('word') ||
              cat.contains('puzzle') ||
              cat.contains('perception') ||
              g.id == 'hangman' ||
              g.id == 'perception_arena';
        case 'Sports':
          return cat.contains('sport') || g.id == 'cricket';
        case 'Casual':
          return cat.contains('casual') ||
              g.id == 'shut_the_box' ||
              g.id == 'dots_and_boxes' ||
              g.id == 'bingo' ||
              g.id == 'higher_or_lower';
        case 'Party':
          return cat.contains('party') ||
              cat.contains('social') ||
              g.id == 'bluff' ||
              g.id == 'spyfall' ||
              g.id == 'mafia' ||
              g.id == 'raja_mantri_chor_sipahi';
        default:
          return cat.contains(selectedCategory.toLowerCase());
      }
    }).toList();
  }

  static GameMetadata? getGame(String id) {
    final normalized = switch (id.toLowerCase()) {
      'higher_lower' || 'higher-or-lower' => 'higher_or_lower',
      'ultimate-tic-tac-toe' => 'ultimate_tic_tac_toe',
      'raja_mantri' => 'raja_mantri_chor_sipahi',
      'bluff_cheat' => 'bluff',
      'werewolf' => 'mafia',
      _ => id,
    };
    try {
      return allGames.firstWhere((g) => g.id == normalized);
    } catch (_) {
      return null;
    }
  }
}
