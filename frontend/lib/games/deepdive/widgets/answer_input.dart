import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class DeepDiveAnswerInput extends StatefulWidget {
  final bool isLocked;
  final bool isSubmitting;
  final String? lockedAnswer;
  final ValueChanged<String> onSubmit;

  const DeepDiveAnswerInput({
    super.key,
    required this.isLocked,
    required this.isSubmitting,
    this.lockedAnswer,
    required this.onSubmit,
  });

  @override
  State<DeepDiveAnswerInput> createState() => _DeepDiveAnswerInputState();
}

class _DeepDiveAnswerInputState extends State<DeepDiveAnswerInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void didUpdateWidget(covariant DeepDiveAnswerInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLocked && !widget.isLocked) {
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (widget.isLocked || widget.isSubmitting) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLocked) {
      return Container(
        padding: const EdgeInsets.all(PlayNedTokens.space20),
        decoration: BoxDecoration(
          color: const Color(0xFF0EA5E9).withOpacity(0.08),
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
          border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: Color(0xFF38BDF8), size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Answer Locked In',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: PlayNedTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.lockedAnswer != null && widget.lockedAnswer!.isNotEmpty
                        ? 'Your answer: "${widget.lockedAnswer}" — waiting for reveal...'
                        : 'Time expired — waiting for reveal...',
                    style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: true,
          enabled: !widget.isSubmitting,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _handleSubmit(),
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: PlayNedTokens.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Type your rare, factually valid answer...',
            hintStyle: GoogleFonts.inter(color: PlayNedTokens.textMuted, fontSize: 15),
            filled: true,
            fillColor: PlayNedTokens.surfaceElevated,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
              borderSide: const BorderSide(color: PlayNedTokens.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
              borderSide: const BorderSide(color: PlayNedTokens.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
              borderSide: const BorderSide(color: Color(0xFF0EA5E9), width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: PlayNedTokens.space12),
        PlayNedButton(
          label: 'Lock In Answer',
          icon: Icons.send_rounded,
          variant: PlayNedButtonVariant.primary,
          customAccent: const Color(0xFF0EA5E9),
          isLoading: widget.isSubmitting,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          onPressed: widget.isSubmitting ? null : _handleSubmit,
        ),
      ],
    );
  }
}
