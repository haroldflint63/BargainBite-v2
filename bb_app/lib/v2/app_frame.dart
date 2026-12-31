import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/bb_state.dart';
import 'router.dart';
import 'theme/bb_theme.dart';
import 'widgets/focus_ring.dart';

/// The app below its data: the theme, the text size, the focus ring and the
/// pages.
class AppFrame extends StatelessWidget {
  const AppFrame(this.router, {super.key});

  final AppRouterDelegate router;

  @override
  Widget build(BuildContext context) {
    final dark = context.select<BBAppState, bool>((s) => s.darkMode);
    final textSize = context.select<BBAppState, double>((s) => s.textSize);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: BBTheme.light(),
      darkTheme: BBTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      routeInformationParser: const AppRouteParser(),
      routerDelegate: router,
      builder: (context, pages) => MediaQuery(
        // On top of the text size that is set in the browser.
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(textSize))),
        child: FocusRing(child: pages!),
      ),
    );
  }
}
