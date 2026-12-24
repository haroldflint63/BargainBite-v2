import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../data/models.dart';
import '../data/recipes.dart';
import '../services/mealdb_service.dart';
import '../services/pinecone_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'recipes/recipe_card.dart';
import 'recipes/recipe_sheet.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String _query = '';
  String _filter = 'All'; // All / Dorm / Kitchen
  bool _smartSort = true;
  late Future<List<Recipe>> _apiFuture;

  final _pinecone = PineconeService();

  /// Recipe ids by relevance, best first, for each query already ranked.
  final Map<String, List<String>> _rankings = {};
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _apiFuture = MealDbService.instance.fetchCurated();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pinecone.dispose();
    super.dispose();
  }

  String _docText(Recipe r) => '${r.name}. ${r.tags.join(", ")}. Ingredients: '
      '${r.ingredients.take(8).join(", ")}. '
      '${r.minutes} min, ${r.proteinGrams}g protein, '
      '${r.dormFriendly ? "dorm-friendly" : "needs kitchen"}.';

  String get _queryKey => _query.trim().toLowerCase();

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _scheduleRanking();
  }

  void _scheduleRanking() {
    _debounce?.cancel();
    if (!_smartSort || !_pinecone.isAvailable || _queryKey.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 500), _rank);
  }

  Future<void> _rank() async {
    final key = _queryKey;
    if (_rankings.containsKey(key)) return;
    final ranked = await _pinecone.rerank<Recipe>(
      query: key,
      documents: [...SampleRecipes.all, ...MealDbService.instance.cached],
      toText: _docText,
    );
    if (ranked == null || !mounted) return;
    setState(() => _rankings[key] = [for (final r in ranked) r.id]);
  }

  Future<void> _refresh() async {
    setState(() {
      _apiFuture = MealDbService.instance.fetchCurated();
    });
    try {
      await _apiFuture;
    } catch (_) {
      // The FutureBuilder shows the error.
    }
  }

  /// Plain text matches, plus the closest matches by meaning once ranked.
  List<Recipe> _applyFilters(List<Recipe> all) {
    final ranking = _smartSort ? _rankings[_queryKey] : null;
    final closest = ranking?.take(6).toSet() ?? const <String>{};
    final matches = all.where((r) {
      final matchesQuery = _queryKey.isEmpty ||
          closest.contains(r.id) ||
          r.name.toLowerCase().contains(_queryKey) ||
          r.ingredients.any((i) => i.toLowerCase().contains(_queryKey));
      final matchesFilter = _filter == 'All' ||
          (_filter == 'Dorm' && r.dormFriendly) ||
          (_filter == 'Kitchen' && !r.dormFriendly);
      return matchesQuery && matchesFilter;
    }).toList();
    if (ranking != null) {
      int rank(Recipe r) {
        final i = ranking.indexOf(r.id);
        return i < 0 ? ranking.length : i;
      }

      matches.sort((a, b) => rank(a).compareTo(rank(b)));
    }
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: FutureBuilder<List<Recipe>>(
            future: _apiFuture,
            builder: (context, snap) {
              final apiRecipes = snap.data ?? const <Recipe>[];
              final featured = _applyFilters(SampleRecipes.all);
              final browse = _applyFilters(apiRecipes);
              final loading = snap.connectionState == ConnectionState.waiting;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Text('Recipes', style: BBText.h1.copyWith(color: c.ink)),
                  const SizedBox(height: 4),
                  Text(
                    loading
                        ? 'Loading more recipes from TheMealDB…'
                        : '${featured.length + browse.length} recipes · ${featured.length} dorm-friendly',
                    style: BBText.body.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: 16),
                  _searchBar(c),
                  const SizedBox(height: 12),
                  Row(children: [
                    _filterChip(c, 'All'),
                    const SizedBox(width: 8),
                    _filterChip(c, 'Dorm'),
                    const SizedBox(width: 8),
                    _filterChip(c, 'Kitchen'),
                    const Spacer(),
                    if (_pinecone.isAvailable) _smartSortToggle(c),
                  ]),
                  const SizedBox(height: 20),
                  if (featured.isNotEmpty) ...[
                    _sectionHeader(c, 'Dorm-friendly', Icons.home_work_rounded,
                        '${featured.length} hand-picked'),
                    const SizedBox(height: 10),
                    _grid(featured),
                  ],
                  const SizedBox(height: 22),
                  _sectionHeader(c, 'Browse more', Icons.travel_explore_rounded,
                      'Free · TheMealDB API'),
                  const SizedBox(height: 10),
                  if (loading && apiRecipes.isEmpty)
                    ...List.generate(3, (i) => const RecipeSkeleton())
                  else if (browse.isEmpty && snap.hasError)
                    _errorBox(c, snap.error)
                  else if (browse.isEmpty)
                    EmptyState(
                      icon: Icons.restaurant_rounded,
                      title: 'No matches',
                      message: 'Try a different search or filter.',
                    )
                  else
                    _grid(browse),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _grid(List<Recipe> recipes) => ResponsiveGrid(
        gap: 14,
        children: [
          for (final (i, recipe) in recipes.indexed)
            RecipeCard(
              recipe: recipe,
              onTap: () => RecipeSheet.show(context, recipe),
            )
                .animate(delay: (40 * i).ms)
                .fadeIn(duration: 260.ms)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
        ],
      );

  Widget _sectionHeader(BBColors c, String title, IconData icon, String hint) {
    return Row(children: [
      Icon(icon, size: 18, color: c.ink),
      const SizedBox(width: 8),
      Text(title, style: BBText.h3.copyWith(color: c.ink)),
      const Spacer(),
      Text(hint, style: BBText.caption.copyWith(color: c.muted)),
    ]);
  }

  Widget _errorBox(BBColors c, Object? err) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.divider),
      ),
      child: Row(children: [
        Icon(Icons.cloud_off_rounded, color: c.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Could not reach TheMealDB. Pull to retry.',
            style: BBText.caption.copyWith(color: c.ink),
          ),
        ),
      ]),
    );
  }

  Widget _searchBar(BBColors c) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.divider),
      ),
      child: Row(children: [
        Icon(Icons.search_rounded, size: 20, color: c.muted),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            onChanged: _onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Search recipes or ingredients',
              hintStyle: BBText.body.copyWith(color: c.muted),
              border: InputBorder.none,
              isCollapsed: true,
            ),
            style: BBText.body.copyWith(color: c.ink),
          ),
        ),
      ]),
    );
  }

  Widget _filterChip(BBColors c, String label) {
    final active = _filter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? c.brand : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? c.brand : c.divider),
        ),
        child: Text(
          label,
          style: BBText.caption.copyWith(
            color: active ? Colors.white : c.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _smartSortToggle(BBColors c) {
    final on = _smartSort;
    return GestureDetector(
      onTap: () {
        setState(() => _smartSort = !_smartSort);
        _scheduleRanking();
      },
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color:
              on ? const Color(0xFF1B6FFF).withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: on ? const Color(0xFF1B6FFF) : c.divider,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.auto_awesome_rounded,
              size: 12, color: on ? const Color(0xFF1B6FFF) : c.muted),
          const SizedBox(width: 5),
          Text('Smart',
              style: BBText.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: on ? const Color(0xFF1B6FFF) : c.muted)),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: on ? const Color(0xFF1B6FFF) : c.divider,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('Pinecone',
                style: BBText.caption.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: on ? Colors.white : c.muted)),
          ),
        ]),
      ),
    );
  }
}
