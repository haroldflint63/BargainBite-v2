import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/bb_state.dart';
import 'data/usage.dart';
import 'nav.dart';
import 'screens/ask_screen.dart';
import 'screens/campus/campus_screen.dart';
import 'screens/deals_screen.dart';
import 'screens/demo_screen.dart';
import 'screens/engineering_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/meal_plan_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/recipes_screen.dart';
import 'screens/satellite_lab_screen.dart';
import 'screens/savings_screen.dart';
import 'services/browser_stub.dart'
    if (dart.library.js_interop) 'services/browser_web.dart';
import 'theme/bb_theme.dart';
import 'widgets/bb_widgets.dart';

/// The app's frame: a bottom bar on phones, a side bar on wider screens.
/// Ctrl+K or Cmd+K opens the assistant from anywhere.
class BBV2Shell extends StatefulWidget {
  const BBV2Shell({super.key});

  @override
  State<BBV2Shell> createState() => _BBV2ShellState();
}

class _BBV2ShellState extends State<BBV2Shell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<BBAppState>();
      state.primeLoad();
      state.refreshForecast();
      WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) {
        final time = timeSincePageOpened();
        if (time != null) state.addTime(UsageTime.firstScreen, time);
      });
    });
  }

  static Widget _screen(AppPage page) => switch (page) {
        AppPage.home => const HomeScreen(),
        AppPage.deals => const DealsScreen(),
        AppPage.ask => const AskScreen(),
        AppPage.map => const MapScreen(),
        AppPage.plan => const MealPlanScreen(),
        AppPage.recipes => const RecipesScreen(),
        AppPage.savings => const SavingsScreen(),
        AppPage.campus => const CampusScreen(),
        AppPage.profile => const ProfileScreen(),
        AppPage.demo => const DemoScreen(),
        AppPage.engineering => const EngineeringScreen(),
        AppPage.satelliteLab => const SatelliteLabScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final wide = MediaQuery.sizeOf(context).width >= BBBreakpoints.wide;
    final nav = context.watch<AppNav>();
    void openAsk() => nav.open(AppPage.ask);
    final body = AnimatedSwitcher(
      duration: BBTokens.fast,
      child: Center(
        key: ValueKey(nav.page),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: nav.page.maxWidth),
          child: _screen(nav.page),
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): openAsk,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): openAsk,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: c.bg,
          body: wide
              ? Row(children: [
                  _SideBar(selected: nav.page, onSelect: nav.open),
                  Expanded(child: body),
                ])
              : body,
          bottomNavigationBar:
              wide ? null : _BottomBar(selected: nav.page, onSelect: nav.open),
        ),
      ),
    );
  }
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ExcludeSemantics(
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BBTokens.csunRed,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text('B', style: BBText.h3.copyWith(color: Colors.white)),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
          child: Text('BargainByte', style: BBText.h3.copyWith(color: c.ink))),
    ]);
  }
}

class _SideBar extends StatelessWidget {
  const _SideBar({required this.selected, required this.onSelect});

  final AppPage selected;
  final ValueChanged<AppPage> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.divider)),
      ),
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 10, 8, 20),
            child: Align(alignment: Alignment.centerLeft, child: Wordmark()),
          ),
          for (final page in AppPage.values.where((p) => p.listed))
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: _PageLink(page,
                  selected: page == selected, onTap: () => onSelect(page)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
            child: Text('Ctrl+K or ⌘K opens Ask AI',
                style: BBText.caption.copyWith(color: c.muted)),
          ),
        ]),
      ),
    );
  }
}

class _PageLink extends StatelessWidget {
  const _PageLink(this.page, {required this.selected, required this.onTap});

  final AppPage page;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? c.brand.withValues(alpha: 0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(BBTokens.r12),
        child: InkWell(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Icon(page.icon, size: 20, color: selected ? c.link : c.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(page.label,
                    style: BBText.bodyStrong
                        .copyWith(color: selected ? c.link : c.ink)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.selected, required this.onSelect});

  final AppPage selected;
  final ValueChanged<AppPage> onSelect;

  static const _pages = [
    AppPage.home,
    AppPage.map,
    AppPage.ask,
    AppPage.recipes,
  ];

  Future<void> _more(BuildContext context) async {
    final page = await showPanel<AppPage>(
      context,
      (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          children: [
            for (final page in AppPage.values)
              if (page.listed && !_pages.contains(page))
                _PageLink(page,
                    selected: page == selected,
                    onTap: () => Navigator.pop(context, page)),
          ],
        ),
      ),
    );
    if (page != null) onSelect(page);
  }

  @override
  Widget build(BuildContext context) {
    final index = _pages.indexOf(selected);
    return NavigationBar(
      selectedIndex: index < 0 ? _pages.length : index,
      onDestinationSelected: (i) =>
          i < _pages.length ? onSelect(_pages[i]) : _more(context),
      destinations: [
        for (final page in _pages)
          NavigationDestination(icon: Icon(page.icon), label: page.label),
        const NavigationDestination(
            icon: Icon(Icons.more_horiz_rounded), label: 'More'),
      ],
    );
  }
}
