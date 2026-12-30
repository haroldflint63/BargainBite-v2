import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/agent/ask_controller.dart';
import 'package:bb_app/v2/agent/dining_agent.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// A forecast that is never there, or always the same.
class FixedForecast extends ForecastService {
  FixedForecast([this._forecast]);

  final Forecast? _forecast;

  @override
  Future<Forecast?> today() async => _forecast;
}

/// Everything a page reads from the widgets above it.
class TestPage {
  TestPage({BBAppState? state, AppNav? nav})
      : state = state ??
            BBAppState(
              forecast: FixedForecast(),
              clock: () => DateTime(2026, 9, 14, 8), // A Monday.
            ),
        nav = nav ?? AppNav();

  final BBAppState state;
  final AppNav nav;
  late final ask = AskController(DiningAgent(tools: AgentTools(state)));

  Future<void> pump(WidgetTester tester, Widget page,
      {Size size = const Size(430, 2400)}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider.value(value: nav),
        ChangeNotifierProvider.value(value: ask),
      ],
      child: MaterialApp(theme: BBTheme.light(), home: page),
    ));
    await tester.pump(const Duration(seconds: 2));
  }

  /// Removes the page and lets image and animation timers finish.
  static Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }
}

/// Answers every image request with one transparent pixel. Without this, a
/// test that shows an image from the web fails.
HttpClient onePixelImages() => _ImageClient();

class _ImageClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _ImageRequest();
}

class _ImageRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _ImageResponse();
}

class _Headers extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _ImageResponse extends Fake implements HttpClientResponse {
  static final _pixel = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _pixel.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(_pixel).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}
