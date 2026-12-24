import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/receipt_scan_page.dart';
import 'v2/data/bb_state.dart';
import 'v2/data/deals_repository.dart';
import 'v2/data/local_store.dart';
import 'v2/services/motion_preference.dart';
import 'v2/services/supabase_service.dart';
import 'v2/shell.dart';
import 'v2/theme/bb_theme.dart';

void main() async {
  MotionAwareBinding.ensureInitialized();
  // Flutter web draws to a canvas. This adds a DOM that screen readers and
  // search engines can read.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
  await SupabaseService.init();
  LocalStore? store;
  try {
    store = LocalStore(await SharedPreferences.getInstance());
  } catch (e) {
    debugPrint('Settings will not be saved: $e');
  }
  runApp(MyApp(store: store));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.store});

  final LocalStore? store;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DealsRepository>(create: (_) => DealsRepository()),
        ChangeNotifierProvider(
            create: (c) =>
                BBAppState(deals: c.read<DealsRepository>(), store: store)),
      ],
      child: Builder(builder: (context) {
        final dark = context.watch<BBAppState>().darkMode;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'BargainByte: cheap CSUN campus meals, planned by AI',
          theme: BBTheme.light(),
          darkTheme: BBTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          initialRoute: '/',
          routes: {
            '/': (context) => const BBV2Shell(),
            '/receipts': (context) => const ReceiptScanPage(),
          },
        );
      }),
    );
  }
}
