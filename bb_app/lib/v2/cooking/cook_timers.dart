import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// Countdown timers for the steps of a recipe. Each one counts to a moment on
/// the clock, so it stays right when the browser slows a hidden page down.
class CookTimers extends ChangeNotifier {
  CookTimers({required this.ring, required this.onDone});

  /// Plans an alarm, and returns a function that cancels it.
  final void Function() Function(Duration wait) ring;
  final void Function(int step) onDone;

  final _ends = <int, DateTime>{};
  final _alarms = <int, void Function()>{};

  /// Time left on timers that are paused or done.
  final _paused = <int, Duration>{};
  Timer? _tick;

  /// Steps whose timer is counting down.
  Iterable<int> get running => _ends.keys;
  bool isRunning(int step) => _ends.containsKey(step);

  /// Null for a timer that has not been started.
  Duration? left(int step) => switch (_ends[step]) {
        final end? => _untilEnd(end),
        null => _paused[step],
      };

  static Duration _untilEnd(DateTime end) {
    final left = end.difference(clock.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Starts or continues a timer of [length].
  void start(int step, Duration length) {
    if (isRunning(step)) return;
    final paused = _paused.remove(step) ?? Duration.zero;
    _count(step, paused > Duration.zero ? paused : length);
  }

  void pause(int step) {
    final left = this.left(step);
    if (!isRunning(step) || left == null) return;
    _stop(step);
    _paused[step] = left;
    notifyListeners();
  }

  /// Gives a running timer more time.
  void extend(int step, Duration extra) {
    if (!isRunning(step)) return;
    final left = this.left(step)!;
    _stop(step);
    _count(step, left + extra);
  }

  void _count(int step, Duration wait) {
    _ends[step] = clock.now().add(wait);
    _alarms[step] = ring(wait);
    _tick ??=
        Timer.periodic(const Duration(milliseconds: 250), (_) => _check());
    notifyListeners();
  }

  void _stop(int step) {
    _ends.remove(step);
    _alarms.remove(step)?.call();
  }

  void _check() {
    for (final step in _ends.keys.toList()) {
      if (left(step) == Duration.zero) {
        // The alarm is ringing now, so it is not cancelled.
        _alarms.remove(step);
        _ends.remove(step);
        _paused[step] = Duration.zero;
        onDone(step);
      }
    }
    if (_ends.isEmpty) {
      _tick?.cancel();
      _tick = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _tick?.cancel();
    for (final cancel in _alarms.values) {
      cancel();
    }
    super.dispose();
  }
}
