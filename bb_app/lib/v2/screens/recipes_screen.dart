import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/models.dart';
import '../data/recipe_search.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';
import '../services/mealdb_service.dart';
import '../services/pinecone_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'recipes/pantry_pane.dart';
import 'recipes/recipe_card.dart';
import 'recipes/recipe_sheet.dart';

enum _Pane {
  discover('Discover'),
  saved('Saved'),
  pantry('My pantry');

  const _Pane(this.label);
  final String label;
}

/// Recipe Studio: find a recipe, keep it, or start from what is in the pantry.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key, this.onAsk});

  /// Opens the assistant.
  final VoidCallback? onAsk;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  static const _pageSize = 18;

  var _pane = _Pane.discover;
  var _query = const RecipeQuery();
  int _shown = _pageSize;
  final _search = TextEditingController();

  late Future<List<Recipe>> _external;
  final _reranker = PineconeService();

  /// Recipe ids by relevance, best first, for each search already ranked.
  final Map<String, List<String>> _rankings = {};
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _external = MealDbService.instance.fetchCurated();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _reranker.dispose();
    _search.dispose();
    super.dispose();
  }

  String get _searchKey => _query.text.trim().toLowerCase();

  void _setQuery(RecipeQuery query) => setState(() {
        _query = query;
        _shown = _pageSize;
      });

  void _onSearch(String text) {
    _setQuery(_query.copyWith(text: text));
    _debounce?.cancel();
    if (!_reranker.isAvailable || _searchKey.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 500), _rank);
  }

  /// The reranker takes at most 100 documents, which is the whole catalog.
  Future<void> _rank() async {
    final key = _searchKey;
    if (_rankings.containsKey(key)) return;
    final ranked = await _reranker.rerank<Recipe>(
      query: key,
      documents: SampleRecipes.all.take(100).toList(),
      toText: (r) => '${r.name}. ${r.summary ?? ''} ${r.tags.join(', ')}. '
          '${r.ingredients.take(8).join(', ')}. ${r.minutes} minutes.',
    );
    if (ranked == null || !mounted) return;
    setState(() => _rankings[key] = [for (final r in ranked) r.id]);
  }

  /// Word matches, plus the closest matches by meaning once ranked. A filter
  /// always applies, however close the match is.
  List<Recipe> _results(FoodRules rules) {
    final ranking = _rankings[_searchKey];
    final closest = ranking?.take(6).toSet() ?? const <String>{};
    final found = [
      for (final r in SampleRecipes.all)
        if (_query.allowsFacts(r, rules) &&
            (_query.matchesText(r) || closest.contains(r.id)))
          r,
    ];
    if (ranking != null) {
      final place = {for (final (i, id) in ranking.indexed) id: i};
      found.sort((a, b) => (place[a.id] ?? 999).compareTo(place[b.id] ?? 999));
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    return Scaffold(
      backgroundColor: BBColors.of(context).bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader(
                'Recipes', 'Low-cost recipes, sorted by the kitchen you have.'),
            SegmentedSelector<_Pane>(
              options: _Pane.values,
              selected: _pane,
              labelBuilder: (p) => p.label,
              onChanged: (p) => setState(() => _pane = p),
            ),
            const SizedBox(height: 20),
            switch (_pane) {
              _Pane.discover => _discover(state),
              _Pane.saved => _saved(state),
              _Pane.pantry => const PantryPane(),
            },
          ],
        ),
      ),
    );
  }

  Widget _discover(BBAppState state) {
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
        _filters(state),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                  '${results.length} ${results.length == 1 ? 'recipe' : 'recipes'}',
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
            ),
          ),
          if (widget.onAsk != null)
            TextButton.icon(
              onPressed: widget.onAsk,
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: const Text('Ask the AI chef'),
            ),
        ]),
        const SizedBox(height: 8),
        if (results.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No recipe matches',
            message: 'Clear the filters, or search for one ingredient.',
            actionLabel: 'Clear filters',
            onAction: () {
              _search.clear();
              _setQuery(const RecipeQuery());
            },
          )
        else
          _grid(results.take(_shown)),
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
        _externalSection(c),
      ],
    );
  }

  Widget _filters(BBAppState state) {
    Widget chip(String label, bool on, RecipeQuery Function(bool on) change) =>
        FilterChip(
          label: Text(label),
          selected: on,
          onSelected: (on) => _setQuery(change(on)),
        );
    return FilterRow(children: [
      for (final kitchen in KitchenFilter.values)
        ChoiceChip(
          label: Text(kitchen.label),
          selected: _query.kitchen == kitchen,
          onSelected: (_) => _setQuery(_query.copyWith(kitchen: kitchen)),
        ),
      chip('Fits my profile', _query.fitsMe,
          (on) => _query.copyWith(fitsMe: on)),
      for (final dollars in const [2.0, 3.0])
        chip('Under \$${dollars.toInt()}', _query.maxCost == dollars,
            (on) => _query.copyWith(maxCost: () => on ? dollars : null)),
      chip('15 minutes or less', _query.maxMinutes == 15,
          (on) => _query.copyWith(maxMinutes: () => on ? 15 : null)),
      chip('High protein', _query.highProtein,
          (on) => _query.copyWith(highProtein: on)),
      for (final diet in const [Diet.vegetarian, Diet.vegan])
        chip(diet.label, _query.diet == diet,
            (on) => _query.copyWith(diet: on ? diet : Diet.any)),
      for (final meal in const ['breakfast', 'lunch', 'dinner', 'snack'])
        chip(
            '${meal[0].toUpperCase()}${meal.substring(1)}',
            _query.meal == meal,
            (on) => _query.copyWith(meal: () => on ? meal : null)),
    ]);
  }

  Widget _saved(BBAppState state) {
    final saved = [
      for (final r in [...SampleRecipes.all, ...MealDbService.instance.cached])
        if (state.favorites.contains(r.id)) r,
    ];
    return saved.isEmpty
        ? EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: 'No saved recipes',
            message: 'Tap the bookmark on a recipe to keep it here.',
            actionLabel: 'Find a recipe',
            onAction: () => setState(() => _pane = _Pane.discover),
          )
        : _grid(saved);
  }

  Widget _externalSection(BBColors c) => FutureBuilder<List<Recipe>>(
        future: _external,
        builder: (context, snapshot) {
          final recipes = [
            for (final r in snapshot.data ?? const <Recipe>[])
              if (_query.allows(r, context.read<BBAppState>().rules)) r,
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
                _grid(recipes.take(6)),
            ],
          );
        },
      );

  Widget _grid(Iterable<Recipe> recipes) => ResponsiveGrid(gap: 16, children: [
        for (final r in recipes)
          RecipeCard(
            key: ValueKey(r.id),
            recipe: r,
            onTap: () => RecipeSheet.show(context, r),
          ),
      ]);
}
