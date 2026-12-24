import 'package:flutter/widgets.dart';

import 'motion_preference_stub.dart'
    if (dart.library.js_interop) 'motion_preference_web.dart';

/// Flutter web does not read the browser's "reduce motion" setting. With this
/// binding, every one-off animation in the app shortens to almost nothing.
class MotionAwareBinding extends WidgetsFlutterBinding {
  static MotionAwareBinding? _instance;

  static void ensureInitialized() => _instance ??= MotionAwareBinding();

  @override
  bool get disableAnimations =>
      super.disableAnimations || browserPrefersReducedMotion();
}
