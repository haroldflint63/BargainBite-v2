import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../data/recipe_search.dart';
import '../../data/recipes.dart';
import '../../data/student_data.dart';
import '../../data/usage.dart';
import '../../recommend/recommender.dart';
import '../../recommend/today_rule.dart';
import '../../search/recipe_retriever.dart';
import '../../search/search_request.dart';
import '../../services/mealdb_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/food_tile.dart';
import '../../widgets/responsive_grid.dart';
import 'equipment_panel.dart';
import 'recipe_card.dart';

/// Search and filters over every recipe.
class DiscoverPane extends StatefulWidget {
  const DiscoverPane({super.key});

  @override
  State<DiscoverPane> createState() => _DiscoverPaneState();
}

class _DiscoverPaneState extends State<DiscoverPane> {
  static const _pageSize = 18;
  static const _noQuery = RecipeQuery();

  var _query = _noQuery;
  var _request = SearchRequest('');
  int _shown = _pageSize;
  final _search = TextEditingController();

  late Future<List<Recipe>> _external = MealDbService.instance.fetchCurated();
  final _retriever = RecipeRetriever();

  /// Recipe ids by relevance, best first, for each search already ranked.
  final Map<String, List<String>> _rankings = {};

  /// Searches that only compared words, because the server did not answer.
  final _byWords = <String>{};
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _retriever.dispose();
    _search.dispose();
    super.dispose();
  }

  String get _searchKey => _query.text.trim().toLowerCase();

  void _setQuery(RecipeQuery query) {
    final usage = context.read<BBAppState>().usage;
    query.isEmpty
        ? usage.cancel(UsageTime.recipeFound)
        : usage.start(UsageTime.recipeFound);
    setState(() {
      if (query.text != _query.text) _request = SearchRequest(query.text);
      _query = query;
      _shown = _pageSize;
    });
  }

  void _clear() {
    _search.clear();
    _setQuery(_noQuery);
  }

  void _onSearch(String text) {
    _setQuery(_query.copyWith(text: text));
    _debounce?.cancel();
    if (_searchKey.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 500), _rank);
  }

  Future<void> _rank() async {
    final state = context.read<BBAppState>();
    final key = _searchKey;
    if (!_rankings.containsKey(key) || _byWords.contains(key)) {
      final watch = Stopwatch()..start();
      final (:recipes, :byMeaning) = await _retriever.search(key);
      if (!mounted) return;
      if (byMeaning) state.addTime(UsageTime.recipeSearch, watch.elapsed);
      setState(() {
        _rankings[key] = [for (final r in recipes) r.id];
        byMeaning ? _byWords.remove(key) : _byWords.add(key);
      });
    }
    state.count(UsageCount.searches);
    if (_results(state.rules).isEmpty) state.count(UsageCount.emptySearches);
  }

  /// Recipes with every word, plus the closest ones once they are ranked. A
  /// filter always applies, however close the match is.
  List<Recipe> _results(FoodRules rules) {
    final ranking = _rankings[_searchKey];
    final closest = ranking?.take(6).toSet() ?? const <String>{};
    final found = [
      for (final r in SampleRecipes.all)
        if (_allows(r, rules) &&
            (_request.matches(r) || closest.contains(r.id)))
          r,
    ];
    if (ranking != null) {
      final place = {for (final (i, id) in ranking.indexed) id: i};
      found.sort((a, b) => (place[a.id] ?? 999).compareTo(place[b.id] ?? 999));
    }
    return found;
  }

  bool _allows(Recipe r, FoodRules rules) =>
      _query.allows(r, rules) && _request.allows(r);

  Future<void> _chooseEquipment() async {
    final chosen = await EquipmentPanel.show(context, _query.canUse);
    if (chosen == null || !mounted) return;
    context.read<BBAppState>().count(UsageCount.equipmentFilters);
    final all = chosen.length == Equipment.values.length;
    _setQuery(_query.copyWith(canUse: () => all ? null : chosen));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final results = _results(state.rules);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchField(
          hint: 'Search by dish or ingredient',
          controller: _search,
          onChanged: _onSearch,
        ),
        const SizedBox(height: 12),
        _kitchens(),
        const SizedBox(height: 8),
        _categories(),
        if (_query.isEmpty) _today(state),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                  '${results.length} ${results.length == 1 ? 'recipe' : 'recipes'}',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
            ),
          ),
          if (!_query.isEmpty)
            TextButton(onPressed: _clear, child: const Text('Clear filters')),
        ]),
        for (final note in [
          if (_request.note case final leftOut?) leftOut,
          if (_byWords.contains(_searchKey))
            'Search by meaning is not available right now, so this only '
                'compared words. Try the name of a dish or an ingredient.',
        ])
          Text(note, style: BBText.caption.copyWith(color: c.muted)),
        const SizedBox(height: 12),
        if (results.isEmpty)
          const EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No recipe matches',
            message: 'Clear the filters, or search for one ingredient.',
          )
        else
          RecipeGrid(results.take(_shown)),
        if (results.length > _shown) ...[
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton(
              onPressed: () => setState(() => _shown += _pageSize),
              child: Text('Show ${results.length - _shown} more'),
            ),
          ),
        ],
        const SizedBox(height: 40),
        _externalSection(c, state.rules),
      ],
    );
  }

  Widget _chip(String label, bool on, RecipeQuery Function(bool on) change) =>
      FilterChip(
        label: Text(label),
        selected: on,
        onSelected: (on) => _setQuery(change(on)),
      );

  Widget _kitchens() => FilterRow(children: [
        for (final kitchen in KitchenFilter.values)
          ChoiceChip(
            label: Text(kitchen.label),
            selected: _query.kitchen == kitchen,
            onSelected: (_) => _setQuery(_query.copyWith(kitchen: kitchen)),
          ),
        _chip('Fits my profile', _query.fitsMe,
            (on) => _query.copyWith(fitsMe: on)),
        FilterChip(
          avatar: const Icon(Icons.tune_rounded, size: 18),
          showCheckmark: false,
          label: Text(switch (_query.canUse) {
            null => 'Equipment',
            final tools => 'Equipment: ${tools.length} of '
                '${Equipment.values.length}',
          }),
          selected: _query.canUse != null,
          onSelected: (_) => _chooseEquipment(),
        ),
      ]);

  Widget _categories() => FilterRow(children: [
        for (final (meal, label) in const [
          ('breakfast', 'Breakfast'),
          ('lunch', 'Lunch'),
          ('dinner', 'Dinner'),
          ('snack', 'Snacks'),
          ('dessert', 'Desserts'),
        ])
          _chip(label, _query.meal == meal,
              (on) => _query.copyWith(meal: () => on ? meal : null)),
        _chip('No cooking', _query.noCooking,
            (on) => _query.copyWith(noCooking: on)),
        _chip('Microwave', _query.microwave,
            (on) => _query.copyWith(microwave: on)),
        for (final dollars in const [2.0, 3.0])
          _chip('Under \$${dollars.toInt()}', _query.maxCost == dollars,
              (on) => _query.copyWith(maxCost: () => on ? dollars : null)),
        _chip('15 minutes or less', _query.maxMinutes == 15,
            (on) => _query.copyWith(maxMinutes: () => on ? 15 : null)),
        _chip('High protein', _query.highProtein,
            (on) => _query.copyWith(highProtein: on)),
        for (final diet in const [Diet.vegetarian, Diet.vegan])
          _chip(diet.label, _query.diet == diet,
              (on) => _query.copyWith(diet: on ? diet : Diet.any)),
      ]);

  /// Shown until the student searches or filters.
  Widget _today(BBAppState state) {
    final rule = TodayRule.beforeClass(state) ?? TodayRule.weather(state);
    if (rule == null) return const SizedBox.shrink();
    final best = Recommender(state).recommend(ignoreTime: true).items;
    return FoodRow(
      title: 'Good for today',
      note: rule.note,
      tiles: [
        for (final r in best
            .where((r) => r.option.cooked && rule.suits(r.option))
            .take(10))
          FoodTile(key: ValueKey(r.option.id), r.option),
      ],
    );
  }

  Widget _externalSection(BBColors c, FoodRules rules) =>
      FutureBuilder<List<Recipe>>(
        future: _external,
        builder: (context, snapshot) {
          final recipes = [
            for (final r in snapshot.data ?? const <Recipe>[])
              if (_allows(r, rules) && _request.matches(r)) r,
          ];
          final loading = snapshot.connectionState == ConnectionState.waiting;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'More from TheMealDB',
                subtitle: 'Shown as published. Costs, times and nutrition are '
                    'not listed, so filters on them hide these.',
              ),
              if (loading)
                const ResponsiveGrid(
                    gap: 16, children: [RecipeSkeleton(), RecipeSkeleton()])
              else if (snapshot.hasError)
                ErrorBanner(
                  message: 'TheMealDB did not respond. The recipes above are '
                      'built in and still work.',
                  onRetry: () => setState(
                      () => _external = MealDbService.instance.fetchCurated()),
                )
              else if (recipes.isEmpty)
                Text('No TheMealDB recipe matches these filters.',
                    style: BBText.body.copyWith(color: c.muted))
              else
                RecipeGrid(recipes.take(6)),
            ],
          );
        },
      );
}
