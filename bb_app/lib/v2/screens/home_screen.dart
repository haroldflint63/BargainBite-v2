import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipes.dart';
import '../recommend/food_option.dart';
import '../recommend/recommender.dart';
import '../router.dart';
import '../shell.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/food_tile.dart';
import '../widgets/responsive_grid.dart';
import 'home/food_filter.dart';
import 'home/today_cards.dart';

/// The day at a glance, then food that fits it.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _maxResults = 24;

  final _search = TextEditingController();
  final _filters = <FoodFilter>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
        _search.clear();
        _filters.clear();
      });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final searching = _search.text.trim().isNotEmpty || _filters.isNotEmpty;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
          children: [
            _greeting(state, c),
            const SizedBox(height: 20),
            SearchField(
              hint: 'Search meals, recipes and places',
              controller: _search,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _filterRow(),
            const SizedBox(height: 20),
            if (searching) _results(state, c) else ..._today(state, c),
          ],
        ),
      ),
    );
  }

  Widget _greeting(BBAppState state, BBColors c) {
    final hour = state.now().hour;
    final greeting = switch (hour) {
      < 5 => 'Good evening',
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    final compact = MediaQuery.sizeOf(context).width < BBBreakpoints.wide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (compact)
          const Padding(
              padding: EdgeInsets.only(bottom: 16), child: Wordmark()),
        Semantics(
          header: true,
          child: Text(
              state.name.isEmpty ? greeting : '$greeting, ${state.name}',
              style: BBText.h1.copyWith(color: c.ink)),
        ),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text('Walking times are from',
                style: BBText.body.copyWith(color: c.muted)),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: DropdownButton<CampusBuilding>(
                value: state.home,
                isExpanded: true,
                style: BBText.bodyStrong.copyWith(color: c.link),
                items: [
                  for (final b in CampusBuilding.values)
                    DropdownMenuItem(value: b, child: Text(b.label)),
                ],
                onChanged: (b) => state.setHome(b!),
              ),
            ),
            TextButton.icon(
              onPressed: () => context.read<AppNav>().open(AppPage.demo),
              icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
              label: const Text('Explore BargainByte AI'),
              style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(left: 4, right: 12)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _filterRow() => FilterRow(children: [
        for (final f in FoodFilter.values)
          FilterChip(
            label: Text(f.label),
            selected: _filters.contains(f),
            onSelected: (on) =>
                setState(() => on ? _filters.add(f) : _filters.remove(f)),
          ),
      ]);

  // ---- Search ----

  Widget _results(BBAppState state, BBColors c) {
    final words = _search.text.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    bool matches(String text) {
      final lower = text.toLowerCase();
      return words.every(lower.contains);
    }

    final food = [
      for (final o in [
        ...state.deals.map(FoodOption.deal),
        ...SampleRecipes.all.map(FoodOption.recipe),
      ])
        if (matches('${o.name} ${o.deal?.store.name ?? ''} '
                '${o.recipe?.tags.join(' ') ?? ''} '
                '${o.recipe?.ingredients.join(' ') ?? ''}') &&
            _filters.every((f) => f.allows(o, state)))
          o,
    ];
    final places = words.isEmpty
        ? const <CsunVenue>[]
        : [
            for (final v in CsunDining.venues)
              if (matches('${v.name} ${v.kind} ${v.location.label}')) v,
          ];
    if (food.isEmpty && places.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Nothing matches',
        message: 'Remove a filter, or search for one ingredient or place.',
        actionLabel: 'Clear search and filters',
        onAction: _clear,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final v in places.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassCard(
              onTap: () =>
                  context.read<AppNav>().open(AppPage.map, venue: v.id),
              child: Row(children: [
                Icon(Icons.storefront_outlined, color: c.muted),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(v.name,
                        style: BBText.bodyStrong.copyWith(color: c.ink))),
                Text('${v.walkFrom(state.home)} min walk',
                    style: BBText.caption.copyWith(color: c.muted)),
              ]),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              food.length > _maxResults
                  ? 'Showing $_maxResults of ${food.length} results'
                  : '${food.length} ${food.length == 1 ? 'result' : 'results'}',
              style: BBText.bodyStrong.copyWith(color: c.ink),
            ),
          ),
        ),
        ResponsiveGrid(minColumnWidth: 260, gap: 16, children: [
          for (final o in food.take(_maxResults))
            FoodTile(key: ValueKey(o.id), o),
        ]),
      ],
    );
  }

  // ---- Sections ----

  List<Widget> _today(BBAppState state, BBColors c) {
    final nav = context.read<AppNav>();
    final recommender = Recommender(state);
    var best = recommender.recommend();
    final tooTight = best.items.isEmpty && best.minutesFree != null;
    if (tooTight) best = recommender.recommend(ignoreTime: true);
    final all = tooTight ? best : recommender.recommend(ignoreTime: true);
    final feels = recommender.situation.feelsLike;

    List<FoodTile> pick(bool Function(FoodOption o) test,
            [Recommendations? from]) =>
        [
          for (final r
              in (from ?? all).items.where((r) => test(r.option)).take(10))
            FoodTile(key: ValueKey(r.option.id), r.option),
        ];
    List<FoodTile> byId(Iterable<String> ids) => [
          for (final id in ids)
            if (SampleRecipes.byId(id) case final recipe?)
              FoodTile(FoodOption.recipe(recipe)),
        ];
    void recipes() => nav.open(AppPage.recipes);

    return [
      TodayCards(onOpen: nav.open),
      FoodRow(
        title: 'Recommended for you',
        note: tooTight
            ? 'Nothing fits before your next class, so these are for after it.'
            : best.minutesFree == null
                ? 'Within your budget, equipment and diet.'
                : 'Fits the ${_span(best.minutesFree!)} before your next '
                    'class, your budget, equipment and diet.',
        tiles: [
          for (final r in best.items.take(10))
            FoodTile(key: ValueKey(r.option.id), r.option, recommendation: r),
        ],
      ),
      if (best.items.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: EmptyState(
            icon: Icons.tune_rounded,
            title: 'Nothing fits all your limits',
            message: 'Your equipment, diet and allergens are never relaxed for '
                'you. Change them in your profile if they are out of date.',
            actionLabel: 'Open profile',
            onAction: () => nav.open(AppPage.profile),
          ),
        ),
      if (state.forecast != null && (feels < 60 || feels > 80))
        FoodRow(
          title: 'For the weather',
          note: feels < 60
              ? 'It feels like ${feels.round()}°F, so these are served warm.'
              : 'It feels like ${feels.round()}°F, so these need no heat.',
          tiles: pick((o) => o.warm == (feels < 60)),
        ),
      if (!tooTight && best.minutesFree != null)
        FoodRow(
          title: 'Quick bites before class',
          note: 'Ready in 10 minutes or less.',
          tiles: pick((o) => (o.minutes ?? 99) <= 10, best),
        ),
      FoodRow(
        title: 'Campus deals',
        tiles: [
          for (final d in state.deals.where((d) => d.savingsPct != null))
            FoodTile(FoodOption.deal(d)),
        ],
        actionLabel: 'See all',
        onAction: () => nav.open(AppPage.deals),
      ),
      FoodRow(title: 'Under \$5', tiles: pick((o) => o.price! < 5)),
      FoodRow(
        title: 'High protein',
        note: '${Recipe.highProteinGrams} grams or more.',
        tiles: pick((o) => (o.protein ?? 0) >= Recipe.highProteinGrams),
      ),
      FoodRow(
        title: 'Dorm-friendly',
        note: 'No stove or oven. Check which appliances your housing allows.',
        tiles: pick((o) => o.recipe?.dormFriendly ?? false),
        actionLabel: 'All recipes',
        onAction: recipes,
      ),
      FoodRow(
        title: 'Watch and cook',
        note: 'Recipes with a related video.',
        tiles: pick((o) => o.recipe?.videoUrl != null),
      ),
      FoodRow(title: 'Saved', tiles: byId(state.favorites)),
      FoodRow(title: 'Recently viewed', tiles: byId(state.recent)),
    ];
  }

  static String _span(int minutes) => minutes < 60
      ? '$minutes minutes'
      : minutes % 60 == 0
          ? '${minutes ~/ 60} ${minutes < 120 ? 'hour' : 'hours'}'
          : '${minutes ~/ 60} h ${minutes % 60} min';
}
