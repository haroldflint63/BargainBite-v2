import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'agent/agent_tools.dart';
import 'agent/ask_controller.dart';
import 'agent/dining_agent.dart';
import 'data/bb_state.dart';
import 'screens/ask_screen.dart';
import 'screens/deals_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/map_screen.dart';
import 'screens/meal_plan_screen.dart';
import 'screens/recipes_screen.dart';
import 'theme/bb_theme.dart';

enum _Tab {
  home('Home', Icons.home_rounded, maxWidth: 1080),
  deals('Deals', Icons.local_offer_rounded, maxWidth: 1080),
  ask('Ask AI', Icons.auto_awesome_rounded, maxWidth: 760),
  map('Map', Icons.map_rounded),
  plan('Plan', Icons.restaurant_menu_rounded, maxWidth: 760),
  recipes('Recipes', Icons.menu_book_rounded, maxWidth: 1080);

  const _Tab(this.label, this.icon, {this.maxWidth = double.infinity});

  final String label;
  final IconData icon;

  /// Keeps lines readable on wide screens.
  final double maxWidth;
}

/// The app's frame: a bottom bar on phones, a side rail on wider screens.
/// Ctrl+K or Cmd+K opens the assistant from anywhere.
class BBV2Shell extends StatefulWidget {
  const BBV2Shell({super.key});

  @override
  State<BBV2Shell> createState() => _BBV2ShellState();
}

class _BBV2ShellState extends State<BBV2Shell> {
  _Tab _tab = _Tab.home;

  late final _ask = AskController(
    DiningAgent(tools: AgentTools(context.read<BBAppState>())),
  );

  @override
  void dispose() {
    _ask.dispose();
    super.dispose();
  }

  void _open(_Tab tab) => setState(() => _tab = tab);

  Widget _screen() => switch (_tab) {
        _Tab.home => HomeDashboardScreen(
            onAsk: () => _open(_Tab.ask),
            onOpenPlan: () => _open(_Tab.plan),
          ),
        _Tab.deals => const DealsScreen(),
        _Tab.ask => const AskScreen(),
        _Tab.map => const MapScreen(),
        _Tab.plan => const MealPlanScreen(),
        _Tab.recipes => const RecipesScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final wide = MediaQuery.sizeOf(context).width >= BBBreakpoints.wide;
    final body = PageTransitionSwitcher(
      index: _tab.index,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _tab.maxWidth),
          child: _screen(),
        ),
      ),
    );

    void openAsk() => _open(_Tab.ask);
    return ChangeNotifierProvider.value(
      value: _ask,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): openAsk,
          const SingleActivator(LogicalKeyboardKey.keyK, control: true):
              openAsk,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: c.bg,
            body: wide
                ? Row(children: [
                    _SideRail(selected: _tab, onSelect: _open),
                    Expanded(child: body),
                  ])
                : body,
            bottomNavigationBar:
                wide ? null : _BottomBar(selected: _tab, onSelect: _open),
          ),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.selected, required this.onSelect});

  final _Tab selected;
  final ValueChanged<_Tab> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final tab in _Tab.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Semantics(
                button: true,
                selected: tab == selected,
                child: AnimatedContainer(
                  duration: BBTokens.fast,
                  decoration: BoxDecoration(
                    color: c.brand.withValues(alpha: tab == selected ? 0.1 : 0),
                    borderRadius: BorderRadius.circular(BBTokens.r12),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(BBTokens.r12),
                      onTap: () => onSelect(tab),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Icon(tab.icon,
                              size: 20,
                              color: tab == selected ? c.brand : c.muted),
                          const SizedBox(width: 12),
                          Text(tab.label,
                              style: BBText.bodyStrong.copyWith(
                                  color: tab == selected ? c.brand : c.ink)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Press Ctrl+K or ⌘K to ask',
                style: BBText.caption.copyWith(color: c.muted)),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.selected, required this.onSelect});

  final _Tab selected;
  final ValueChanged<_Tab> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            for (final tab in _Tab.values)
              Expanded(child: _item(c, tab, active: tab == selected)),
          ]),
        ),
      ),
    );
  }

  Widget _item(BBColors c, _Tab tab, {required bool active}) {
    final color = active ? BBTokens.csunRed : c.muted;
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: () => onSelect(tab),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: BBTokens.med,
              curve: Curves.easeOutCubic,
              width: active ? 28 : 0,
              height: 3,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: BBTokens.csunRed,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            AnimatedScale(
              scale: active ? 1.08 : 1.0,
              duration: BBTokens.med,
              curve: Curves.easeOutBack,
              child: Icon(tab.icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: BBTokens.fast,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: color),
              child: Text(tab.label),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cross-fade + slight slide between tab bodies.
class PageTransitionSwitcher extends StatelessWidget {
  const PageTransitionSwitcher(
      {super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final offset = Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(anim);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey(index), child: child),
    );
  }
}

class BBV2Root extends StatelessWidget {
  const BBV2Root({super.key});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => BBAppState(),
      child: const BBV2Shell(),
    );
  }
}
