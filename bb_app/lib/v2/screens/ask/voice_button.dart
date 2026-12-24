import 'dart:async';

import 'package:flutter/material.dart';

import '../../../services/ai_proxy_client.dart';
import '../../services/voice_recorder.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/motion.dart';

/// Records a question and passes the words to [onText].
class VoiceButton extends StatefulWidget {
  const VoiceButton({super.key, required this.onText});

  final ValueChanged<String> onText;

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

enum _Phase { idle, recording, transcribing }

class _VoiceButtonState extends State<VoiceButton> {
  final _recorder = VoiceRecorder();
  final _ai = AiProxyClient();
  _Phase _phase = _Phase.idle;
  Timer? _limit;

  @override
  void dispose() {
    _limit?.cancel();
    _recorder.dispose();
    _ai.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      if (!await _recorder.start()) {
        _explain('Allow the microphone in your browser to ask by voice.');
        return;
      }
    } catch (e) {
      debugPrint('[VoiceButton] $e');
      _explain('This browser could not start recording.');
      return;
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.recording);
    _limit = Timer(VoiceRecorder.maxLength, _stop);
  }

  Future<void> _stop() async {
    _limit?.cancel();
    if (_phase != _Phase.recording) return;
    setState(() => _phase = _Phase.transcribing);
    String? text;
    try {
      final audio = await _recorder.stop();
      if (audio != null) {
        text = await _ai.transcribe(audio, mimeType: VoiceRecorder.mimeType);
      }
    } catch (e) {
      debugPrint('[VoiceButton] $e');
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.idle);
    if (text == null) {
      _explain("I couldn't hear that. Try again or type your question.");
    } else {
      widget.onText(text);
    }
  }

  void _explain(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return switch (_phase) {
      _Phase.idle => IconButton(
          tooltip: 'Ask by voice',
          onPressed: _start,
          icon: Icon(Icons.mic_none_rounded, color: c.muted),
        ),
      _Phase.recording => PulseRing(
          color: c.brand,
          child: IconButton.filled(
            tooltip: 'Stop and send',
            onPressed: _stop,
            style: IconButton.styleFrom(backgroundColor: c.brand),
            icon: const Icon(Icons.stop_rounded, color: Colors.white),
          ),
        ),
      _Phase.transcribing => const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
    };
  }
}
