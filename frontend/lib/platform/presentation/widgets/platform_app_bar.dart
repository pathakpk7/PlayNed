import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/features/auth/presentation/providers/auth_provider.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'app_download_dialog.dart';
import 'playned_components.dart';
import 'playned_logo.dart';
import 'playned_motion_primitives.dart';

class PlatformAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String? title;
  final bool showHomeButton;
  final VoidCallback? onGamesClick;
  final VoidCallback? onQuickPlayClick;
  final VoidCallback? onAboutClick;
  final VoidCallback? onDownloadClick;
  final List<Widget>? actions;

  const PlatformAppBar({
    super.key,
    this.title,
    this.showHomeButton = true,
    this.onGamesClick,
    this.onQuickPlayClick,
    this.onAboutClick,
    this.onDownloadClick,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(76);

  void _showJoinRoomDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const JoinRoomDialog(),
    );
  }

  void _openDownloadModal(BuildContext context) {
    if (onDownloadClick != null) {
      onDownloadClick!();
    } else {
      AppDownloadDialog.show(context);
    }
  }

  void _showMobileMenu(
    BuildContext context,
    WidgetRef ref,
    bool isLoggedIn,
    String? username,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: PlayNedTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlayNedTokens.radiusXl)),
        side: BorderSide(color: PlayNedTokens.brandGold, width: 2),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: PlayNedTokens.space24,
              vertical: PlayNedTokens.space24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "PlayNed Menu",
                      style: PlayNedTokens.sectionHeading.copyWith(fontSize: 22),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: PlayNedTokens.space12),
                _MobileMenuTile(
                  icon: Icons.grid_view_rounded,
                  title: "Explore games",
                  onTap: () {
                    Navigator.pop(ctx);
                    if (onGamesClick != null) {
                      onGamesClick!();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                _MobileMenuTile(
                  icon: Icons.bolt_rounded,
                  title: "Quick play",
                  onTap: () {
                    Navigator.pop(ctx);
                    if (onQuickPlayClick != null) {
                      onQuickPlayClick!();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                _MobileMenuTile(
                  icon: Icons.info_outline_rounded,
                  title: "About PlayNed",
                  onTap: () {
                    Navigator.pop(ctx);
                    if (onAboutClick != null) {
                      onAboutClick!();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                _MobileMenuTile(
                  icon: Icons.install_mobile_rounded,
                  title: "Download App",
                  onTap: () {
                    Navigator.pop(ctx);
                    _openDownloadModal(context);
                  },
                ),
                _MobileMenuTile(
                  icon: Icons.meeting_room_outlined,
                  title: "Join match",
                  onTap: () {
                    Navigator.pop(ctx);
                    _showJoinRoomDialog(context);
                  },
                ),
                const SizedBox(height: 8),
                _MobileMenuTile(
                  icon: isLoggedIn ? Icons.account_circle : Icons.login,
                  title: isLoggedIn ? (username ?? "Profile") : "Sign in",
                  onTap: () {
                    Navigator.pop(ctx);
                    if (isLoggedIn) {
                      context.push('/profile');
                    } else {
                      context.push('/auth');
                    }
                  },
                ),
                _MobileMenuTile(
                  icon: Icons.settings_outlined,
                  title: "Settings",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/settings');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PlayNedTokens.surface.withOpacity(0.95),
                PlayNedTokens.background.withOpacity(0.92),
              ],
            ),
            border: const Border(
              bottom: BorderSide(color: PlayNedTokens.border, width: 2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 980;
                final showNavDock = title == null && constraints.maxWidth >= 980;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      PlayNedLogo(
                        size: 28,
                        showText: true,
                        onTap: () => context.go('/'),
                      ),
                      if (title != null && constraints.maxWidth >= 600) ...[
                        const SizedBox(width: 14),
                        Container(
                          width: 2,
                          height: 18,
                          decoration: BoxDecoration(
                            color: PlayNedTokens.borderBright,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          fit: FlexFit.loose,
                          child: Text(
                            title!,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.fredoka(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: PlayNedTokens.brandGoldBright,
                            ),
                          ),
                        ),
                      ],
                      if (showNavDock) ...[
                        const SizedBox(width: 16),
                        // Neumorphic recessed navigation dock (Hick's law: 4 clean actions)
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                decoration: PlayNedTokens.neuDecoration(
                                  recessed: true,
                                  radius: PlayNedTokens.radiusPill,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _NavTextButton(
                                      label: "Games",
                                      icon: Icons.grid_view_rounded,
                                      onPressed: onGamesClick ?? () => context.go('/'),
                                    ),
                                    _NavTextButton(
                                      label: "Quick play",
                                      icon: Icons.bolt_rounded,
                                      onPressed: onQuickPlayClick ?? () => context.go('/'),
                                    ),
                                    _NavTextButton(
                                      label: "About",
                                      icon: Icons.auto_awesome_rounded,
                                      onPressed: onAboutClick ?? () => context.go('/'),
                                    ),
                                    _NavTextButton(
                                      label: "Join match",
                                      icon: Icons.meeting_room_outlined,
                                      onPressed: () => _showJoinRoomDialog(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ] else
                        const Spacer(),
                      if (actions != null) ...[
                        ...actions!,
                        const SizedBox(width: 8),
                      ],
                      if (isDesktop) ...[
                        // Von Restorff Effect: Claymorphic Download App Button
                        ClayTactileSurface(
                          onTap: () => _openDownloadModal(context),
                          hoverLift: 2,
                          hoverScale: 1.03,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: PlayNedTokens.clayDecoration(
                              color: PlayNedTokens.brandGold,
                              accentRim: PlayNedTokens.brandGoldBright,
                              radius: PlayNedTokens.radiusPill,
                              depth: 3,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.install_mobile_rounded,
                                  size: 16,
                                  color: PlayNedTokens.textInverse,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Get App",
                                  style: GoogleFonts.fredoka(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: PlayNedTokens.textInverse,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ClayTactileSurface(
                          onTap: () {
                            if (authState.isLoggedIn) {
                              context.push('/profile');
                            } else {
                              context.push('/auth');
                            }
                          },
                          hoverLift: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: PlayNedTokens.neuDecoration(
                              color: PlayNedTokens.surfaceElevated,
                              radius: PlayNedTokens.radiusPill,
                              accentBorder: authState.isLoggedIn
                                  ? PlayNedTokens.brandGold
                                  : PlayNedTokens.borderBright,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  authState.isLoggedIn ? Icons.account_circle : Icons.login_rounded,
                                  size: 17,
                                  color: authState.isLoggedIn
                                      ? PlayNedTokens.brandGold
                                      : PlayNedTokens.brandElectric,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  authState.isLoggedIn ? (authState.username ?? "Profile") : "Sign in",
                                  style: GoogleFonts.fredoka(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: authState.isLoggedIn
                                        ? PlayNedTokens.brandGoldBright
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.settings_rounded, size: 20, color: PlayNedTokens.textSecondary),
                          tooltip: "Settings",
                          onPressed: () => context.push('/settings'),
                        ),
                      ] else ...[
                        IconButton(
                          icon: const Icon(Icons.install_mobile_rounded, size: 20, color: PlayNedTokens.brandGold),
                          tooltip: "Download App",
                          onPressed: () => _openDownloadModal(context),
                        ),
                        IconButton(
                          icon: const Icon(Icons.meeting_room_outlined, size: 20, color: PlayNedTokens.brandElectric),
                          tooltip: "Join Match",
                          onPressed: () => _showJoinRoomDialog(context),
                        ),
                        IconButton(
                          icon: const Icon(Icons.menu_rounded, size: 24, color: Colors.white),
                          tooltip: "Menu",
                          onPressed: () => _showMobileMenu(
                            context,
                            ref,
                            authState.isLoggedIn,
                            authState.username,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTextButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _NavTextButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  State<_NavTextButton> createState() => _NavTextButtonState();
}

class _NavTextButtonState extends State<_NavTextButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: PlayNedTokens.animDoherty,
          curve: PlayNedTokens.animSlowInOut,
          transform: Matrix4.translationValues(0, _isHovered ? -1.5 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _isHovered ? PlayNedTokens.surfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
            border: Border.all(
              color: _isHovered ? PlayNedTokens.brandElectric.withOpacity(0.75) : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 15,
                color: _isHovered ? PlayNedTokens.brandGold : PlayNedTokens.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: GoogleFonts.fredoka(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _isHovered ? Colors.white : PlayNedTokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MobileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Icon(icon, color: PlayNedTokens.brandGold, size: 22),
      title: Text(
        title,
        style: GoogleFonts.fredoka(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: PlayNedTokens.textPrimary,
        ),
      ),
      onTap: onTap,
    );
  }
}
