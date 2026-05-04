import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/bb_state.dart';
import 'screens/deals_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/map_screen.dart';
import 'screens/meal_plan_screen.dart';
import 'screens/recipes_screen.dart';
import 'theme/bb_theme.dart';

class BBV2Shell extends StatefulWidget {
  const BBV2Shell({super.key});

  @override
  State<BBV2Shell> createState() => _BBV2ShellState();
}

class _BBV2ShellState extends State<BBV2Shell> {
  int _index = 0;

  static const _tabs = <_TabDef>[
    _TabDef('Home', Icons.home_rounded),
    _TabDef('Deals', Icons.local_offer_rounded),
    _TabDef('Map', Icons.map_rounded),
    _TabDef('Plan', Icons.restaurant_menu_rounded),
    _TabDef('Recipes', Icons.menu_book_rounded),
  ];

  Widget _bodyFor(int i) {
    switch (i) {
      case 0:
        return const HomeDashboardScreen();
      case 1:
        return const DealsScreen();
      case 2:
        return const MapScreen();
      case 3:
        return const MealPlanScreen();
      case 4:
        return const RecipesScreen();
      default:
        return const HomeDashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: PageTransitionSwitcher(
        index: _index,
        child: _bodyFor(_index),
      ),
      bottomNavigationBar: Container(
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(_tabs.length, (i) {
                final t = _tabs[i];
                final active = i == _index;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _index = i),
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
                          child: Icon(t.icon,
                              size: 22,
                              color: active ? BBTokens.csunRed : c.muted),
                        ),
                        const SizedBox(height: 3),
                        AnimatedDefaultTextStyle(
                          duration: BBTokens.fast,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600,
                              color: active ? BBTokens.csunRed : c.muted),
                          child: Text(t.label),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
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

class _TabDef {
  final String label;
  final IconData icon;
  const _TabDef(this.label, this.icon);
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
