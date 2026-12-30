import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../nav.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'recipes/budget_pane.dart';
import 'recipes/chef_pane.dart';
import 'recipes/discover_pane.dart';
import 'recipes/pantry_pane.dart';
import 'recipes/saved_pane.dart';
import 'recipes/watch_pane.dart';

/// Recipe Studio: six ways to decide what to cook.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs =
      TabController(length: RecipeSection.values.length, vsync: this);

  /// Discover keeps its search and filters while another section is open.
  bool _discovered = false;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final nav = context.read<AppNav>();
    final section = context.select<AppNav, RecipeSection>((n) => n.section);
    final discover = section == RecipeSection.discover;
    _discovered |= discover;
    if (_tabs.index != section.index) _tabs.index = section.index;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader(
                'Recipes', 'Low-cost recipes, sorted by the kitchen you have.'),
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.symmetric(horizontal: 14),
              labelStyle: BBText.bodyStrong,
              unselectedLabelStyle: BBText.bodyStrong,
              labelColor: c.link,
              unselectedLabelColor: c.muted,
              indicatorColor: c.link,
              dividerColor: c.divider,
              onTap: (i) =>
                  nav.open(AppPage.recipes, section: RecipeSection.values[i]),
              tabs: [for (final s in RecipeSection.values) Tab(text: s.label)],
            ),
            const SizedBox(height: 20),
            Column(children: [
              if (_discovered)
                Offstage(
                  offstage: !discover,
                  child: TickerMode(
                      enabled: discover, child: const DiscoverPane()),
                ),
              switch (section) {
                RecipeSection.discover => const SizedBox.shrink(),
                RecipeSection.watch => const WatchPane(),
                RecipeSection.pantry => const PantryPane(),
                RecipeSection.budget => const BudgetPane(),
                RecipeSection.saved => const SavedPane(),
                RecipeSection.chef => const ChefPane(),
              },
            ]),
          ],
        ),
      ),
    );
  }
}
