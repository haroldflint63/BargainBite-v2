import 'cook_device.dart';

CookDevice createCookDevice() => const _NoDevice();

class _NoDevice implements CookDevice {
  const _NoDevice();

  @override
  bool get canSpeak => false;

  @override
  void speak(String text) {}

  @override
  bool get canListen => false;

  @override
  void listen({
    required void Function(String words) onWords,
    required void Function() onRefused,
  }) {}

  @override
  void stopListening() {}

  @override
  void Function() ring(Duration wait) => () {};

  @override
  void keepScreenOn() {}

  @override
  void dispose() {}
}
