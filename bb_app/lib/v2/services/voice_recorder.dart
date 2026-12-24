import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:record/record.dart';

/// Records a short spoken question in the browser.
class VoiceRecorder {
  final _recorder = AudioRecorder();

  static const mimeType = 'audio/wav';

  /// About 1 MB, well under the proxy's limit.
  static const maxLength = Duration(seconds: 30);

  /// Returns false when the student has not allowed the microphone.
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: '', // The web keeps recordings in memory.
    );
    return true;
  }

  /// Stops and returns the recording, or null if there is none.
  Future<Uint8List?> stop() async {
    final url = await _recorder.stop();
    return url == null ? null : http.readBytes(Uri.parse(url));
  }

  Future<void> dispose() => _recorder.dispose();
}
