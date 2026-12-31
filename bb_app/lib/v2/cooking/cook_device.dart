import 'cook_device_stub.dart'
    if (dart.library.js_interop) 'cook_device_web.dart';

/// What the cooking page asks of the device.
abstract interface class CookDevice {
  /// The browser on the web. Elsewhere it can do nothing.
  factory CookDevice() => createCookDevice();

  bool get canSpeak;

  /// Reads [text] aloud. Listening pauses meanwhile, so that the page does not
  /// hear itself.
  void speak(String text);

  /// Whether the browser can turn speech into words. Firefox cannot.
  bool get canListen;

  /// Passes on what is said until [stopListening]. [onRefused] is called when
  /// the student does not allow the microphone.
  void listen({
    required void Function(String words) onWords,
    required void Function() onRefused,
  });

  void stopListening();

  /// Plans an alarm, and returns a function that cancels it.
  void Function() ring(Duration wait);

  /// Keeps the screen from turning off until [dispose].
  void keepScreenOn();

  void dispose();
}
