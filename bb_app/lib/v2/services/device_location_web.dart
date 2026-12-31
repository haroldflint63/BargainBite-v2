import 'dart:async';
import 'dart:js_interop';

import 'package:latlong2/latlong.dart';
import 'package:web/web.dart' as web;

/// Asks the browser where the device is. The browser asks the student first.
/// Null when they say no or it cannot tell. The answer is never saved or sent.
Future<LatLng?> deviceLocation() {
  final answer = Completer<LatLng?>();
  void finish(LatLng? place) {
    if (!answer.isCompleted) answer.complete(place);
  }

  web.window.navigator.geolocation.getCurrentPosition(
    ((web.GeolocationPosition p) =>
        finish(LatLng(p.coords.latitude, p.coords.longitude))).toJS,
    ((web.GeolocationPositionError _) => finish(null)).toJS,
    web.PositionOptions(enableHighAccuracy: true, timeout: 10000),
  );
  return answer.future;
}
