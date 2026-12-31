import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/agent/ask_controller.dart';
import 'package:bb_app/v2/agent/dining_agent.dart';
import 'package:bb_app/v2/app_frame.dart';
import 'package:bb_app/v2/campus/campus_map.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/router.dart';
import 'package:bb_app/v2/screens/map/map_layers.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/services/open_data.dart';
import 'package:bb_app/v2/shell.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  /// Shows the whole app: its frame, its menus and whatever [nav] has open.
  /// Files load in real time, so this waits for them.
  Future<void> pumpApp(WidgetTester tester,
      {Size size = const Size(390, 844)}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // See [loadAppFiles].
    rootBundle.clear();
    // The app opens what the address bar says.
    final address = nav.address;
    tester.platformDispatcher.defaultRouteNameTestValue = '$address';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final router = AppRouterDelegate(nav, shell: const BBV2Shell());
    addTearDown(router.dispose);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<OpenData>(
            create: (_) => OpenData(
                client: MockClient((_) async => http.Response('', 404)))),
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider.value(value: nav),
        ChangeNotifierProvider.value(value: ask),
      ],
      child: AppFrame(router),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(nav.address, address);
  }

  /// Removes the page and lets image and animation timers finish.
  static Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }
}

/// Loads the fonts the app ships with, so that text has its real size. Tests
/// draw every letter as a square otherwise. Also loads the files that the app
/// keeps: one that a test has loaded never arrives in the next test.
Future<void> loadAppFiles() async {
  await (CampusMap.load(), Vegetation.load()).wait;
  final families =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final {'family': String family, 'fonts': List fonts}
      in families.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family);
    for (final {'asset': String asset} in fonts.cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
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
