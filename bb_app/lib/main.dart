import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'v2/data/bb_state.dart';
import 'v2/data/campus_time.dart';
import 'v2/data/deals_repository.dart';
import 'v2/data/local_store.dart';
import 'v2/router.dart';
import 'v2/services/conditions_service.dart';
import 'v2/services/motion_preference.dart';
import 'v2/services/open_data.dart';
import 'v2/services/supabase_service.dart';
import 'v2/shell.dart';
import 'v2/theme/bb_theme.dart';

void main() async {
  MotionAwareBinding.ensureInitialized();
  usePathUrlStrategy(); // Addresses such as /recipes, without a #.
  // Flutter web draws to a canvas. This adds a DOM that screen readers and
  // search engines can read.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
  await SupabaseService.init();
  SharedPreferences? prefs;
  LocalStore? store;
  try {
    prefs = await SharedPreferences.getInstance();
    store = LocalStore(prefs);
  } catch (e) {
    debugPrint('Settings will not be saved: $e');
  }
  runApp(MyApp(
    store: store,
    openData: OpenData(prefs: prefs, clock: campusNow),
  ));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.store, this.openData});

  final LocalStore? store;

  /// Null in tests, which must not use the network.
  final OpenData? openData;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _nav = AppNav(AppPage.at(Uri.base));
  late final _router = AppRouterDelegate(_nav, BBV2Shell(nav: _nav));

  @override
  void dispose() {
    _router.dispose();
    _nav.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DealsRepository>(create: (_) => DealsRepository()),
        Provider<OpenData>(create: (_) => widget.openData ?? OpenData()),
        ChangeNotifierProvider(
          create: (c) => BBAppState(
            deals: c.read<DealsRepository>(),
            store: widget.store,
            conditions: switch (widget.openData) {
              final data? => ConditionsService(data),
              null => null,
            },
          ),
        ),
      ],
      child: Builder(builder: (context) {
        final dark = context.select<BBAppState, bool>((s) => s.darkMode);
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: BBTheme.light(),
          darkTheme: BBTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          routeInformationParser: const AppRouteParser(),
          routerDelegate: _router,
        );
      }),
    );
  }
}
