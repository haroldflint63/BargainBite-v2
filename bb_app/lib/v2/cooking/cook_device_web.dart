import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'cook_device.dart';

CookDevice createCookDevice() => _BrowserDevice();

class _BrowserDevice implements CookDevice {
  // ---- Reading aloud ----

  /// Kept, because Chrome drops the end event of a collected utterance.
  web.SpeechSynthesisUtterance? _speech;

  @override
  bool get canSpeak => globalContext.has('speechSynthesis');

  @override
  void speak(String text) {
    if (!canSpeak) return;
    final speech = web.SpeechSynthesisUtterance(text)..lang = 'en-US';
    final done = ((web.Event _) {
      if (_speech != speech) return;
      _speech = null;
      _startListening();
    }).toJS;
    speech
      ..onend = done
      ..onerror = done;
    _speech = speech;
    _recognition?.abort();
    web.window.speechSynthesis
      ..cancel()
      ..speak(speech);
  }

  // ---- Listening ----

  /// Chrome and Safari still use the old name.
  static JSFunction? get _constructor => (globalContext['SpeechRecognition'] ??
      globalContext['webkitSpeechRecognition']) as JSFunction?;

  web.SpeechRecognition? _recognition;

  /// Whether the microphone should be on whenever nothing is read aloud.
  bool _listening = false;

  @override
  bool get canListen => _constructor != null;

  @override
  void listen({
    required void Function(String words) onWords,
    required void Function() onRefused,
  }) {
    final constructor = _constructor;
    if (constructor == null) return onRefused();
    _listening = true;
    _recognition ??= constructor.callAsConstructor<web.SpeechRecognition>()
      ..lang = 'en-US'
      ..continuous = true
      ..onresult = ((web.SpeechRecognitionEvent event) {
        onWords(event.results.item(event.resultIndex).item(0).transcript);
      }).toJS
      ..onerror = ((web.SpeechRecognitionErrorEvent event) {
        if (event.error == 'not-allowed' ||
            event.error == 'service-not-allowed') {
          _listening = false;
          onRefused();
        }
      }).toJS
      // The browser stops after a silence.
      ..onend = ((web.Event _) => _startListening()).toJS;
    _startListening();
  }

  void _startListening() {
    if (!_listening || _speech != null) return;
    try {
      _recognition?.start();
    } catch (_) {
      // It was still on.
    }
  }

  @override
  void stopListening() {
    _listening = false;
    _recognition?.abort();
  }

  // ---- Alarm ----

  web.AudioContext? _audio;

  /// Planned on the browser's audio clock, which stays exact when the page is
  /// in the background and its timers run late.
  @override
  void Function() ring(Duration wait) {
    final audio = _audio ??= web.AudioContext();
    audio.resume();
    final start = audio.currentTime + wait.inMilliseconds / 1000;
    final tones = [
      for (var i = 0; i < 6; i++) _tone(audio, start + i * 0.5),
    ];
    return () {
      for (final tone in tones) {
        tone.disconnect();
      }
    };
  }

  static web.AudioNode _tone(web.AudioContext audio, double at) {
    final volume = audio.createGain();
    volume.gain
      ..setValueAtTime(0.0001, at)
      ..exponentialRampToValueAtTime(0.4, at + 0.02)
      ..exponentialRampToValueAtTime(0.0001, at + 0.35);
    volume.connect(audio.destination);
    audio.createOscillator()
      ..frequency.value = 880
      ..connect(volume)
      ..start(at)
      ..stop(at + 0.4);
    return volume;
  }

  // ---- Screen ----

  web.WakeLockSentinel? _lock;
  JSFunction? _onVisible;

  @override
  void keepScreenOn() {
    if (!(web.window.navigator as JSObject).has('wakeLock')) return;
    _requestLock();
    // The browser lets go of the lock when the page is hidden.
    _onVisible = ((web.Event _) {
      if (web.document.visibilityState == 'visible') _requestLock();
    }).toJS;
    web.document.addEventListener('visibilitychange', _onVisible);
  }

  Future<void> _requestLock() async {
    try {
      _lock = await web.window.navigator.wakeLock.request('screen').toDart;
    } catch (e) {
      debugPrint('[CookDevice] $e'); // Low battery, for example.
    }
  }

  @override
  void dispose() {
    stopListening();
    if (_speech != null) web.window.speechSynthesis.cancel();
    _audio?.close();
    if (_onVisible != null) {
      web.document.removeEventListener('visibilitychange', _onVisible);
    }
    _lock?.release();
  }
}
