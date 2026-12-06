import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/game_model.dart';
import '../../services/play_frequency_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'game_card_visuals.dart';
import 'playned_components.dart';
import 'playned_glyph.dart';
import 'playned_motion_primitives.dart';

/// Tactile Claymorphic + Neumorphic + Skeuomorphic Game Tile Card.
/// Implements Follow-Through, Squash & Stretch, Secondary Action, Solid Drawing,
/// and Frequency tracking when launched.
class PlayNedGameCard extends ConsumerStatefulWidget {
  final GameMetadata game;
  final VoidCallback? onPlayPressed;
  final bool isFrequent;

  const PlayNedGameCard({
    super.key,
    required this.game,
    this.onPlayPressed,
    this.isFrequent = false,
  });

  @override
  ConsumerState<PlayNedGameCard> createState() => _PlayNedGameCardState();
}

class _PlayNedGameCardState extends ConsumerState<PlayNedGameCard> {
  bool _isHovered = false;

  void _launchGame() {
    ref.read(playFrequencyProvider.notifier).recordPlay(widget.game.id);
    if (widget.onPlayPressed != null) {
      widget.onPlayPressed!();
    } else {
      context.push('/games/${widget.game.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final accent = PlayNedTokens.getGameAccent(game.id);

    return ClayTactileSurface(
      onTap: _launchGame,
      onHoverChanged: (hovered) => setState(() => _isHovered = hovered),
      hoverLift: 7.0,
      hoverScale: 1.022,
      child: AnimatedContainer(
        duration: PlayNedTokens.animDoherty,
        curve: PlayNedTokens.animSlowInOut,
        decoration: PlayNedTokens.clayDecoration(
          color: _isHovered ? PlayNedTokens.surfaceElevated : PlayNedTokens.surface,
          accentRim: accent,
          radius: PlayNedTokens.radiusLg,
          depth: _isHovered ? 9 : 6,
          isHovered: _isHovered,
        ),
        child: Padding(
          padding: const EdgeInsets.all(PlayNedTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badges Row (Von Restorff badge if frequent)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: GameCategoryBadge(
                      category: game.category,
                      accentColor: accent,
                    ),
                  ),
                  const SizedBox(width: 6),
                  PlayerCountBadge(
                    minPlayers: game.minPlayers,
                    maxPlayers: game.maxPlayers,
                  ),
                ],
              ),

              const SizedBox(height: PlayNedTokens.space10),

              // Skeuomorphic recessed glass screen housing for miniature 2D game board
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: PlayNedTokens.neuDecoration(
                    recessed: true,
                    color: PlayNedTokens.surfaceRecessed,
                    radius: PlayNedTokens.radiusMd,
                    accentBorder: _isHovered
                        ? accent.withOpacity(0.8)
                        : Colors.white.withOpacity(0.12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GameCardVisual(
                        gameId: game.id,
                        accentColor: accent,
                        isHovered: _isHovered,
                      ),
                      // Subtle top glass gloss reflection streak (Skeuomorphism)
                      Positioned(
                        top: 0,
                        left: 10,
                        right: 10,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white.withOpacity(_isHovered ? 0.25 : 0.12),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: PlayNedTokens.space10),

              // Title & Tagline (Follow-through slightly trailing)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      game.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fredoka(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: PlayNedTokens.textPrimary,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    duration: PlayNedTokens.animFollowThrough,
                    curve: PlayNedTokens.animOvershoot,
                    turns: _isHovered ? -0.05 : 0.0,
                    child: AnimatedScale(
                      duration: PlayNedTokens.animFollowThrough,
                      curve: PlayNedTokens.animOvershoot,
                      scale: _isHovered ? 1.2 : 0.88,
                      child: PlayNedGlyph(
                        PlayNedIconType.arrowRight,
                        size: 16,
                        color: _isHovered ? accent : PlayNedTokens.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                game.tagline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.textSecondary,
                  height: 1.35,
                ),
              ),

              const SizedBox(height: PlayNedTokens.space10),

              // Footer: Duration Badge & Claymorphic Mechanical Play Button (Fitts's Law)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DurationBadge(minutes: game.estimatedDurationMinutes),
                  AnimatedContainer(
                    duration: PlayNedTokens.animFollowThrough,
                    curve: PlayNedTokens.animSlowInOut,
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: PlayNedTokens.clayDecoration(
                      color: _isHovered ? accent : Color.lerp(PlayNedTokens.surfaceElevated, accent, 0.24)!,
                      accentRim: accent,
                      radius: PlayNedTokens.radiusSm,
                      depth: _isHovered ? 4 : 3,
                      isHovered: _isHovered,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayNedGlyph(
                          PlayNedIconType.play,
                          size: 14,
                          color: _isHovered ? PlayNedTokens.textInverse : Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "Play",
                          style: GoogleFonts.fredoka(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _isHovered ? PlayNedTokens.textInverse : Colors.white,
                          ),
                        ),
                      ],
                    ),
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
