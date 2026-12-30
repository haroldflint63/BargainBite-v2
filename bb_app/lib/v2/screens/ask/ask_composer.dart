import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/app_config.dart';
import '../../agent/ask_controller.dart';
import '../../theme/bb_theme.dart';
import 'voice_button.dart';

/// The field for a question, with a microphone where the browser has one.
class AskComposer extends StatefulWidget {
  const AskComposer({
    super.key,
    required this.onSend,
    this.hint = 'Ask about food or your week',
    this.focusNode,
  });

  /// Completes when the question has been answered.
  final Future<void> Function(String question) onSend;
  final String hint;
  final FocusNode? focusNode;

  @override
  State<AskComposer> createState() => _AskComposerState();
}

class _AskComposerState extends State<AskComposer> {
  final _input = TextEditingController();
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _input.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (context.read<AskController>().busy || text.trim().isEmpty) return;
    _input.clear();
    // On the web, the browser field loses focus when the page changes under it
    // but Flutter does not notice. Letting go here makes the next focus real.
    _focus.unfocus();
    await widget.onSend(text);
    // Phones keep the keyboard closed so that it does not cover the answer.
    if (mounted && BBBreakpoints.isWide(context)) {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final busy = context.select<AskController, bool>((ask) => ask.busy);
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, child) => Container(
        padding: const EdgeInsets.only(left: 16, right: 6),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(BBTokens.r24),
          border: _focus.hasFocus
              ? Border.all(color: c.link, width: 2)
              : Border.all(color: c.outline),
        ),
        child: child,
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _input,
            focusNode: _focus,
            maxLength: 400,
            textInputAction: TextInputAction.send,
            onSubmitted: _send,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintMaxLines: 3,
              hintStyle: BBText.body.copyWith(color: c.muted),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              counterText: '',
            ),
            style: BBText.body.copyWith(color: c.ink),
          ),
        ),
        if (kIsWeb && AppConfig.hasAiProxy && !busy) VoiceButton(onText: _send),
        IconButton(
          tooltip: 'Send',
          onPressed: busy ? null : () => _send(_input.text),
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(Icons.arrow_upward_rounded, color: c.link),
        ),
      ]),
    );
  }
}
