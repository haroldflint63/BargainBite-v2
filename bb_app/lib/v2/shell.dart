import 'dart:async';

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
import 'widgets/page_region.dart';

/// The app's frame: a bottom bar on phones, a side bar on wider screens.
/// Ctrl+K or Cmd+K goes to the assistant's question field.
class BBV2Shell extends StatefulWidget {
  const BBV2Shell({super.key});

  @override
  State<BBV2Shell> createState() => _BBV2ShellState();
}

class _BBV2ShellState extends State<BBV2Shell> {
  /// Where the next Tab key starts after a page opens.
  final _content = FocusNode(debugLabel: 'content', skipTraversal: true);
  final _question = FocusNode(debugLabel: 'question');
  late final _nav = context.read<AppNav>();
  late AppPage _page;
  late final Timer _everyMinute;
  late final AppLifecycleListener _visibility;

  @override
  void initState() {
    super.initState();
    _page = _nav.page;
    _nav.addListener(_onNavigate);
    _everyMinute = Timer.periodic(const Duration(minutes: 1), (_) => _update());
    _visibility = AppLifecycleListener(onShow: _update);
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

  @override
  void dispose() {
    _everyMinute.cancel();
    _visibility.dispose();
    _nav.removeListener(_onNavigate);
    _content.dispose();
    _question.dispose();
    super.dispose();
  }

  /// A page in a hidden tab waits until it is visible again.
  void _update() {
    final life = WidgetsBinding.instance.lifecycleState;
    if (life == AppLifecycleState.hidden || life == AppLifecycleState.paused) {
      return;
    }
    context.read<BBAppState>().minutePassed();
  }

  void _onNavigate() {
    if (_nav.page == _page) return;
    _page = _nav.page;
    _content.requestFocus();
  }

  void _skipMenu() {
    _content.requestFocus();
    // After Flutter has taken the focus off the link.
    WidgetsBinding.instance.addPostFrameCallback((_) => readFromTitle());
  }

  void _ask() {
    _nav.open(AppPage.ask);
    _question.requestFocus();
  }

  Widget _screen(AppPage page) => switch (page) {
        AppPage.home => const HomeScreen(),
        AppPage.deals => const DealsScreen(),
        AppPage.ask => AskScreen(question: _question),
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

  /// The old page fades out behind the new one. It must not be read or tapped
  /// any more.
  static Widget _fade(Widget page, Animation<double> shown) => AnimatedBuilder(
        animation: shown,
        builder: (_, page) {
          final leaving = shown.status == AnimationStatus.reverse;
          return ExcludeSemantics(
            excluding: leaving,
            child: IgnorePointer(ignoring: leaving, child: page),
          );
        },
        child: FadeTransition(opacity: shown, child: page),
      );

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final wide = BBBreakpoints.isWide(context);
    final nav = context.watch<AppNav>();
    final body = AnimatedSwitcher(
      duration: BBTokens.fast,
      transitionBuilder: _fade,
      child: PageRegion(
        key: ValueKey(nav.page),
        title: nav.page.label,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: nav.page.maxWidth),
            child: _screen(nav.page),
          ),
        ),
      ),
    );
    // The Tab key goes through the menu and the page one after the other.
    final content = FocusTraversalGroup(
      child: Stack(fit: StackFit.passthrough, children: [
        body,
        // In the corner, so that Tab goes on to the first control.
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: Focus(
              focusNode: _content,
              includeSemantics: false,
              child: const SizedBox()),
        ),
      ]),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _ask,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _ask,
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        includeSemantics: false,
        child: Scaffold(
          backgroundColor: c.bg,
          body: wide
              ? Row(children: [
                  _Navigation(
                    child: _SideBar(
                      selected: nav.page,
                      onSelect: nav.open,
                      onSkip: _skipMenu,
                    ),
                  ),
                  Expanded(child: content),
                ])
              : content,
          bottomNavigationBar: wide
              ? null
              : _Navigation(
                  child: _BottomBar(selected: nav.page, onSelect: nav.open)),
        ),
      ),
    );
  }
}

/// web/accessibility.js turns this into a navigation landmark.
class _Navigation extends StatelessWidget {
  const _Navigation({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        identifier: 'navigation',
        container: true,
        explicitChildNodes: true,
        child: FocusTraversalGroup(child: child),
      );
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
  const _SideBar({
    required this.selected,
    required this.onSelect,
    required this.onSkip,
  });

  final AppPage selected;
  final ValueChanged<AppPage> onSelect;

  /// Moves the keyboard past the links.
  final VoidCallback onSkip;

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
        child: Stack(children: [
          ListView(padding: const EdgeInsets.all(12), children: [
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
          Positioned(left: 12, top: 12, child: _SkipLink(onSkip)),
        ]),
      ),
    );
  }
}

/// Shows only while it has the keyboard focus, as on most websites.
class _SkipLink extends StatefulWidget {
  const _SkipLink(this.onPressed);

  final VoidCallback onPressed;

  @override
  State<_SkipLink> createState() => _SkipLinkState();
}

class _SkipLinkState extends State<_SkipLink> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !_shown,
        child: Opacity(
          opacity: _shown ? 1 : 0,
          alwaysIncludeSemantics: true,
          child: FilledButton(
            onFocusChange: (focused) => setState(() => _shown = focused),
            onPressed: widget.onPressed,
            child: const Text('Skip to content'),
          ),
        ),
      );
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
      container: true,
      button: true,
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
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 0, 8),
              child: PanelTitle('More pages'),
            ),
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
        for (final (icon, label) in [
          for (final page in _pages) (page.icon, page.label),
          (Icons.more_horiz_rounded, 'More'),
        ])
          // The label always shows. A tooltip would only repeat it, and turn
          // the button into a group for a screen reader.
          NavigationDestination(icon: Icon(icon), label: label, tooltip: ''),
      ],
    );
  }
}
