import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/session/client_session.dart';
import '../../models/game_model.dart';
import '../../registry/game_registry.dart';
import '../../services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'playned_glyph.dart';
import 'playned_motion_primitives.dart';

enum PlayNedButtonVariant { primary, secondary, outlined, ghost }

/// Tactile Claymorphic + Skeuomorphic mechanical button implementing:
/// - Fitts's Law (>=48px generous hit height)
/// - Anticipation + Squash & Stretch on press
/// - Interruptible hover/press animations within Doherty threshold (<250ms)
/// - Secondary action icon tilt & inner specular gloss
class PlayNedButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final PlayNedIconType? glyph;
  final PlayNedButtonVariant variant;
  final Color? customAccent;
  final Color? accentColor;
  final bool isLoading;
  final double? width;
  final EdgeInsetsGeometry? padding;

  const PlayNedButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.glyph,
    this.variant = PlayNedButtonVariant.primary,
    this.customAccent,
    this.accentColor,
    this.isLoading = false,
    this.width,
    this.padding,
  });

  @override
  State<PlayNedButton> createState() => _PlayNedButtonState();
}

class _PlayNedButtonState extends State<PlayNedButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? widget.customAccent ?? PlayNedTokens.brandGold;
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    Color bgTop;
    Color bgBottom;
    Color fg;
    Color borderColor;
    Color? lipColor;

    switch (widget.variant) {
      case PlayNedButtonVariant.primary:
        final base = _isHovered ? Color.lerp(accent, Colors.white, 0.12)! : accent;
        bgTop = Color.lerp(base, Colors.white, 0.22)!;
        bgBottom = Color.lerp(base, PlayNedTokens.neuDark, 0.14)!;
        fg = PlayNedTokens.textInverse;
        borderColor = Colors.white.withOpacity(0.38);
        lipColor = PlayNedTokens.shadowLip(accent, 0.56);
        break;
      case PlayNedButtonVariant.secondary:
        final base = _isHovered ? PlayNedTokens.surfaceHover : PlayNedTokens.surfaceElevated;
        bgTop = Color.lerp(base, Colors.white, 0.08)!;
        bgBottom = Color.lerp(base, PlayNedTokens.neuDark, 0.18)!;
        fg = PlayNedTokens.textPrimary;
        borderColor = _isHovered ? accent.withOpacity(0.75) : Colors.white.withOpacity(0.14);
        lipColor = PlayNedTokens.neuDark;
        break;
      case PlayNedButtonVariant.outlined:
        bgTop = _isHovered ? accent.withOpacity(0.22) : PlayNedTokens.surface;
        bgBottom = _isHovered ? accent.withOpacity(0.14) : PlayNedTokens.surfaceRecessed;
        fg = _isHovered ? Colors.white : accent;
        borderColor = accent;
        lipColor = PlayNedTokens.shadowLip(accent, 0.62);
        break;
      case PlayNedButtonVariant.ghost:
        bgTop = _isHovered ? PlayNedTokens.surfaceHover : Colors.transparent;
        bgBottom = _isHovered ? PlayNedTokens.surface : Colors.transparent;
        fg = _isHovered ? PlayNedTokens.textPrimary : PlayNedTokens.textSecondary;
        borderColor = _isHovered ? PlayNedTokens.borderBright : Colors.transparent;
        lipColor = null;
        break;
    }

    // Principle 4 & 7: Anticipation crouch + Squash & Stretch
    final double pressOffset = _isPressed ? 3.5 : (_isHovered ? -2.0 : 0.0);
    final double scaleX = _isPressed ? 1.035 : (_isHovered ? 1.02 : 1.0);
    final double scaleY = _isPressed ? 0.93 : (_isHovered ? 1.02 : 1.0);

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => isEnabled ? setState(() => _isPressed = true) : null,
        onTapUp: (_) => isEnabled ? setState(() => _isPressed = false) : null,
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: isEnabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: _isPressed ? PlayNedTokens.animAnticipation : PlayNedTokens.animDoherty,
          curve: _isPressed ? Curves.easeOutCubic : PlayNedTokens.animSlowInOut,
          transformAlignment: Alignment.center,
          transform: Matrix4.identity()
            ..translate(0.0, pressOffset)
            ..scale(scaleX, scaleY),
          constraints: const BoxConstraints(minHeight: PlayNedTokens.minFittsTarget),
          width: widget.width,
          padding: widget.padding ??
              const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          decoration: BoxDecoration(
            gradient: isEnabled
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [bgTop, bgBottom],
                  )
                : null,
            color: isEnabled ? null : PlayNedTokens.surface.withOpacity(0.55),
            borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
            border: borderColor == Colors.transparent
                ? null
                : Border.all(color: borderColor, width: 1.8),
            boxShadow: (isEnabled && lipColor != null)
                ? [
                    if (widget.variant != PlayNedButtonVariant.ghost)
                      BoxShadow(
                        color: PlayNedTokens.neuLight.withOpacity(0.35),
                        offset: const Offset(-2, -2),
                        blurRadius: 6,
                      ),
                    if (!_isPressed)
                      BoxShadow(
                        color: lipColor,
                        offset: const Offset(0, 5),
                        blurRadius: 0,
                      ),
                    BoxShadow(
                      color: Colors.black.withOpacity(_isPressed ? 0.2 : 0.42),
                      offset: Offset(0, _isPressed ? 2 : 9),
                      blurRadius: _isPressed ? 4 : 14,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: widget.width != null ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
                )
              else if (widget.glyph != null || widget.icon != null) ...[
                // Principle 16 (Secondary action): crisp zero-font icon playfully tilts on hover
                AnimatedRotation(
                  turns: _isHovered && isEnabled ? -0.04 : 0.0,
                  duration: PlayNedTokens.animFollowThrough,
                  curve: PlayNedTokens.animOvershoot,
                  child: _buildIcon(fg),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlayNedTokens.buttonLabel.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(Color fg) {
    if (widget.glyph != null) {
      return PlayNedGlyph(widget.glyph!, size: 18, color: fg);
    }
    final resolved = _mapMaterialToGlyph(widget.icon!);
    if (resolved != null) {
      return PlayNedGlyph(resolved, size: 18, color: fg);
    }
    return Icon(widget.icon, size: 18, color: fg);
  }

  static PlayNedIconType? _mapMaterialToGlyph(IconData icon) {
    if (icon == Icons.install_mobile_rounded ||
        icon == Icons.download_rounded ||
        icon == Icons.download_for_offline_rounded) {
      return PlayNedIconType.downloadApp;
    }
    if (icon == Icons.grid_view_rounded) return PlayNedIconType.browseGrid;
    if (icon == Icons.meeting_room_outlined) return PlayNedIconType.joinDoor;
    if (icon == Icons.add_circle_outline_rounded ||
        icon == Icons.add_circle_outline) {
      return PlayNedIconType.hostPlus;
    }
    if (icon == Icons.play_arrow_rounded || icon == Icons.play_circle_fill) {
      return PlayNedIconType.play;
    }
    if (icon == Icons.wifi_rounded || icon == Icons.wifi) return PlayNedIconType.globe;
    if (icon == Icons.bolt_rounded || icon == Icons.bolt) return PlayNedIconType.bolt;
    if (icon == Icons.android_rounded) return PlayNedIconType.android;
    if (icon == Icons.laptop_windows_rounded || icon == Icons.laptop_mac_rounded) {
      return PlayNedIconType.desktop;
    }
    return null;
  }
}

/// Pillow-plump Claymorphic + Neumorphic surface container.
class PlayNedCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final bool recessed;

  const PlayNedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(PlayNedTokens.space20),
    this.borderColor,
    this.backgroundColor,
    this.onTap,
    this.recessed = false,
  });

  @override
  State<PlayNedCard> createState() => _PlayNedCardState();
}

class _PlayNedCardState extends State<PlayNedCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.backgroundColor ??
        (_isHovered ? PlayNedTokens.surfaceElevated : PlayNedTokens.surface);

    final decoration = widget.recessed
        ? PlayNedTokens.neuDecoration(
            recessed: true,
            color: baseColor,
            radius: PlayNedTokens.radiusLg,
            accentBorder: widget.borderColor,
          )
        : PlayNedTokens.clayDecoration(
            color: baseColor,
            accentRim: widget.borderColor,
            radius: PlayNedTokens.radiusLg,
            depth: (widget.onTap != null && _isHovered) ? 8 : 5,
            isHovered: _isHovered,
          );

    final cardContent = AnimatedContainer(
      duration: PlayNedTokens.animDoherty,
      curve: PlayNedTokens.animSlowInOut,
      padding: widget.padding,
      decoration: decoration,
      child: widget.child,
    );

    if (widget.onTap == null) return cardContent;

    return ClayTactileSurface(
      onTap: widget.onTap,
      onHoverChanged: (h) => setState(() => _isHovered = h),
      hoverLift: 4,
      hoverScale: 1.018,
      child: cardContent,
    );
  }
}

/// Playful sticker-style category badge
class GameCategoryBadge extends StatelessWidget {
  final String category;
  final Color? accentColor;

  const GameCategoryBadge({super.key, required this.category, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? PlayNedTokens.brandGold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
        border: Border.all(color: accent.withOpacity(0.7), width: 1.3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerCountBadge extends StatelessWidget {
  final int minPlayers;
  final int maxPlayers;

  const PlayerCountBadge({super.key, required this.minPlayers, required this.maxPlayers});

  @override
  Widget build(BuildContext context) {
    final label = minPlayers == maxPlayers
        ? (minPlayers == 1 ? "1 player" : "$minPlayers players")
        : "$minPlayers–$maxPlayers players";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
        border: Border.all(color: PlayNedTokens.border, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            minPlayers == 1 ? Icons.person_outline : Icons.group_outlined,
            size: 13,
            color: PlayNedTokens.brandElectric,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PlayNedTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class DurationBadge extends StatelessWidget {
  final int minutes;

  const DurationBadge({super.key, required this.minutes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusXs),
        border: Border.all(color: PlayNedTokens.borderSubtle, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule, size: 13, color: PlayNedTokens.brandGold),
          const SizedBox(width: 4),
          Text(
            "~$minutes min",
            style: GoogleFonts.nunito(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: PlayNedTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Playful Arcade Section Header with colorful accent pill
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? tag;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.tag,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 5, right: 12),
                width: 6,
                height: 30,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [PlayNedTokens.brandGold, PlayNedTokens.terracotta],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: PlayNedTokens.sectionHeading),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: PlayNedTokens.bodyMuted),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Join Room Cartoon Modal Dialog
class JoinRoomDialog extends ConsumerStatefulWidget {
  const JoinRoomDialog({super.key});

  @override
  ConsumerState<JoinRoomDialog> createState() => _JoinRoomDialogState();
}

class _JoinRoomDialogState extends ConsumerState<JoinRoomDialog> {
  final _controller = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final session = ref.read(clientSessionProvider);
    _nameController.text = session.playerName;
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitJoin() async {
    final code = _controller.text.trim().toUpperCase().replaceAll(' ', '');
    if (code.length < 4) {
      setState(() => _errorMessage = "Please enter a valid room code (e.g. AB12CD)");
      return;
    }

    final customName = _nameController.text.trim();
    if (customName.isNotEmpty) {
      await ref.read(clientSessionProvider).setGuestName(customName);
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(platformApiServiceProvider);

      PlatformRoom room;
      try {
        room = await api.joinRoom(
          roomCode: code,
          playerName: session.playerName,
          playerId: session.playerId,
        );
      } catch (_) {
        room = await api.getRoom(code);
      }

      if (mounted) {
        Navigator.of(context).pop();
        context.push('/room/${room.roomCode}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Room '$code' not found or expired. Check the code and try again";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: PlayNedTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        side: const BorderSide(color: PlayNedTokens.brandGold, width: 2.2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(PlayNedTokens.space28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text("🎟️", style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(
                        "Join a match",
                        style: PlayNedTokens.sectionHeading.copyWith(fontSize: 24),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "Enter the 6-character code shared by your host",
                style: PlayNedTokens.bodyMuted,
              ),
              const SizedBox(height: PlayNedTokens.space16),
              Text(
                "YOUR PLAYER NAME",
                style: GoogleFonts.fredoka(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.brandElectric,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                style: GoogleFonts.nunito(color: PlayNedTokens.textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  hintText: "Enter your display name",
                  hintStyle: GoogleFonts.nunito(color: PlayNedTokens.textMuted, fontSize: 14),
                  filled: true,
                  fillColor: PlayNedTokens.background,
                  prefixIcon: const Icon(Icons.person_outline, color: PlayNedTokens.brandGold, size: 18),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                    borderSide: const BorderSide(color: PlayNedTokens.border, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                    borderSide: const BorderSide(color: PlayNedTokens.brandGold, width: 2.0),
                  ),
                ),
              ),
              const SizedBox(height: PlayNedTokens.space16),
              Text(
                "ROOM CODE",
                style: GoogleFonts.fredoka(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.brandGold,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                autofocus: true,
                style: GoogleFonts.fredoka(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 8.0,
                  color: PlayNedTokens.brandGold,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: "CODE",
                  hintStyle: GoogleFonts.fredoka(
                    fontSize: 24,
                    letterSpacing: 6.0,
                    color: PlayNedTokens.textMuted,
                  ),
                  counterText: "",
                  filled: true,
                  fillColor: PlayNedTokens.background,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                    borderSide: const BorderSide(color: PlayNedTokens.border, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                    borderSide: const BorderSide(color: PlayNedTokens.brandGold, width: 2.0),
                  ),
                ),
                onSubmitted: (_) => _submitJoin(),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: GoogleFonts.nunito(fontSize: 12.5, fontWeight: FontWeight.w700, color: PlayNedTokens.terracotta),
                ),
              ],
              const SizedBox(height: PlayNedTokens.space24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PlayNedButton(
                    label: "Cancel",
                    variant: PlayNedButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  PlayNedButton(
                    label: "Join match",
                    variant: PlayNedButtonVariant.primary,
                    isLoading: _isLoading,
                    onPressed: _submitJoin,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 220.ms, curve: Curves.easeOutBack);
  }
}

/// Create Room Cartoon Modal Dialog
class CreateRoomDialog extends ConsumerStatefulWidget {
  final String? preselectedGameId;

  const CreateRoomDialog({super.key, this.preselectedGameId});

  @override
  ConsumerState<CreateRoomDialog> createState() => _CreateRoomDialogState();
}

class _CreateRoomDialogState extends ConsumerState<CreateRoomDialog> {
  late String _selectedGameId;
  String _selectedMode = 'online';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedGameId = widget.preselectedGameId ?? PlayNedGameRegistry.allGames.first.id;
  }

  Future<void> _handleCreate() async {
    setState(() => _isLoading = true);
    final game = PlayNedGameRegistry.getGame(_selectedGameId);
    if (game == null) return;

    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(platformApiServiceProvider);
      final hostName = session.playerName;
      final hostId = session.playerId;

      final room = await api.createRoom(
        gameId: game.id,
        playerName: hostName,
        playerId: hostId,
        roomType: _selectedMode,
        maxPlayers: game.maxPlayers,
      );

      if (mounted) {
        Navigator.of(context).pop();
        context.push('/room/${room.roomCode}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to create room: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: PlayNedTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        side: const BorderSide(color: PlayNedTokens.brandElectric, width: 2.2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(PlayNedTokens.space28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text("🎮", style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(
                        "Create a table",
                        style: PlayNedTokens.sectionHeading.copyWith(fontSize: 24),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "Select a title and launch your match room",
                style: PlayNedTokens.bodyMuted,
              ),
              const SizedBox(height: PlayNedTokens.space24),
              Text(
                "Choose game",
                style: GoogleFonts.fredoka(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: PlayNedTokens.background,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                  border: Border.all(color: PlayNedTokens.border, width: 1.5),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGameId,
                    isExpanded: true,
                    dropdownColor: PlayNedTokens.surfaceElevated,
                    items: PlayNedGameRegistry.allGames.map((g) {
                      return DropdownMenuItem<String>(
                        value: g.id,
                        child: Row(
                          children: [
                            Icon(g.icon, size: 18, color: g.accentColor),
                            const SizedBox(width: 10),
                            Text(
                              g.name,
                              style: PlayNedTokens.body.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGameId = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: PlayNedTokens.space20),
              Text(
                "Mode",
                style: GoogleFonts.fredoka(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ModeSelectButton(
                      label: "Online multiplayer",
                      icon: Icons.wifi,
                      isSelected: _selectedMode == 'online',
                      onTap: () => setState(() => _selectedMode = 'online'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeSelectButton(
                      label: "Pass & play",
                      icon: Icons.screen_rotation_alt,
                      isSelected: _selectedMode == 'local',
                      onTap: () => setState(() => _selectedMode = 'local'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PlayNedTokens.space28),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PlayNedButton(
                    label: "Cancel",
                    variant: PlayNedButtonVariant.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  PlayNedButton(
                    label: "Launch room",
                    variant: PlayNedButtonVariant.primary,
                    isLoading: _isLoading,
                    onPressed: _handleCreate,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 220.ms, curve: Curves.easeOutBack);
  }
}

class _ModeSelectButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeSelectButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: PlayNedTokens.animFast,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? PlayNedTokens.brandGold.withOpacity(0.18) : PlayNedTokens.background,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
          border: Border.all(
            color: isSelected ? PlayNedTokens.brandGold : PlayNedTokens.border,
            width: 2.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? PlayNedTokens.brandGold : PlayNedTokens.textSecondary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.fredoka(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? PlayNedTokens.brandGold : PlayNedTokens.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Playful cartoon arcade canvas backdrop with glowing orbs & geometric doodles
class PlayNedBackgroundPattern extends StatelessWidget {
  final Widget child;

  const PlayNedBackgroundPattern({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF0E1329),
                  Color(0xFF111938),
                  Color(0xFF0D1126),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 520,
            height: 520,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  PlayNedTokens.brandGold.withOpacity(0.10),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 260,
          left: -140,
          child: Container(
            width: 480,
            height: 480,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  PlayNedTokens.brandElectric.withOpacity(0.10),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          right: 80,
          child: Container(
            width: 420,
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  PlayNedTokens.accentBluff.withOpacity(0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _ArcadeDoodleBackdropPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _ArcadeDoodleBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = Colors.white.withOpacity(0.035);
    const spacing = 48.0;
    for (double x = 24; x < size.width; x += spacing) {
      for (double y = 24; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.6, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
