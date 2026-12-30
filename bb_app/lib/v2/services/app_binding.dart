import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'motion_preference_stub.dart'
    if (dart.library.js_interop) 'motion_preference_web.dart';

/// Fills two gaps in Flutter web.
class AppBinding extends WidgetsFlutterBinding {
  static AppBinding? _instance;

  static void ensureInitialized() => _instance ??= AppBinding();

  /// Flutter web does not read the browser's "reduce motion" setting. With
  /// this, every one-off animation shortens to almost nothing.
  @override
  bool get disableAnimations =>
      super.disableAnimations || browserPrefersReducedMotion();

  /// The browser can move its focus while Flutter is still removing a closed
  /// page. Looking for the next control to focus fails until that is done.
  @override
  void handleViewFocusChanged(ViewFocusEvent event) {
    if (schedulerPhase == SchedulerPhase.persistentCallbacks) {
      addPostFrameCallback((_) => super.handleViewFocusChanged(event));
    } else {
      super.handleViewFocusChanged(event);
    }
  }
}
