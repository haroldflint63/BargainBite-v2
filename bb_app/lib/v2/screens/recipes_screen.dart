import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';
import '../data/models.dart';
import '../data/recipes.dart';
import '../services/mealdb_service.dart';
import '../services/pinecone_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';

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
  final Map<String, List<int>> _rerankCache = {};
  bool _reranking = false;

  @override
  void initState() {
    super.initState();
    _apiFuture = MealDbService.instance.fetchCurated();
  }

  @override
  void dispose() {
    _pinecone.dispose();
    super.dispose();
  }

  String _docText(Recipe r) =>
      '${r.name}. ${r.tags.join(", ")}. Ingredients: '
      '${r.ingredients.take(8).join(", ")}. '
      '${r.minutes} min, ${r.proteinGrams}g protein, '
      '${r.dormFriendly ? "dorm-friendly" : "needs kitchen"}.';

  Future<void> _maybeRerank(List<Recipe> all) async {
    if (!_smartSort || _query.trim().length < 3) return;
    if (!_pinecone.isAvailable) return;
    final key = '${_query.trim().toLowerCase()}|${all.length}';
    if (_rerankCache.containsKey(key)) return;
    if (_reranking) return;
    _reranking = true;
    final ranked = await _pinecone.rerank<Recipe>(
      query: _query,
      documents: all,
      toText: _docText,
      topN: all.length.clamp(1, 50),
    );
    _rerankCache[key] = ranked.map((r) => all.indexOf(r)).toList();
    _reranking = false;
    if (mounted) setState(() {});
  }

  List<Recipe> _smartOrder(List<Recipe> filtered, List<Recipe> sourceAll) {
    if (!_smartSort || _query.trim().length < 3) return filtered;
    final key = '${_query.trim().toLowerCase()}|${sourceAll.length}';
    final order = _rerankCache[key];
    if (order == null) return filtered;
    final inFiltered = filtered.toSet();
    final out = <Recipe>[];
    for (final i in order) {
      if (i >= 0 && i < sourceAll.length) {
        final r = sourceAll[i];
        if (inFiltered.contains(r)) out.add(r);
      }
    }
    return out.isEmpty ? filtered : out;
  }

  Future<void> _refresh() async {
    setState(() {
      _apiFuture = MealDbService.instance.fetchCurated();
    });
    await _apiFuture;
  }

  List<Recipe> _applyFilters(List<Recipe> all) {
    return all.where((r) {
      final matchesQuery = _query.isEmpty ||
          r.name.toLowerCase().contains(_query.toLowerCase()) ||
          r.ingredients
              .any((i) => i.toLowerCase().contains(_query.toLowerCase()));
      final matchesFilter = _filter == 'All' ||
          (_filter == 'Dorm' && r.dormFriendly) ||
          (_filter == 'Kitchen' && !r.dormFriendly);
      return matchesQuery && matchesFilter;
    }).toList();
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
              final featuredRaw = _applyFilters(SampleRecipes.all);
              final browseRaw = _applyFilters(apiRecipes);
              final featured = _smartOrder(featuredRaw, SampleRecipes.all);
              final browse = _smartOrder(browseRaw, apiRecipes);
              final loading =
                  snap.connectionState == ConnectionState.waiting;
              // Fire reranks in the background; rebuilds when results arrive.
              _maybeRerank(SampleRecipes.all);
              _maybeRerank(apiRecipes);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Text('Recipes', style: BBText.h1.copyWith(color: c.ink)),
                  const SizedBox(height: 4),
                  Text(
                    loading
                        ? 'Loading more recipes from TheMealDB…'
                        : '${featured.length + browse.length} recipes · ${featured.length} dorm-tested',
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
                    if (AppConfig.hasPinecone) _smartSortToggle(c),
                  ]),
                  const SizedBox(height: 20),
                  if (featured.isNotEmpty) ...[
                    _sectionHeader(c, 'Dorm-tested', Icons.home_work_rounded,
                        '${featured.length} hand-picked'),
                    const SizedBox(height: 10),
                    for (var i = 0; i < featured.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _RecipeCard(
                          recipe: featured[i],
                          onTap: () =>
                              _RecipeSheet.show(context, featured[i]),
                        )
                            .animate(delay: (50 * i).ms)
                            .fadeIn(duration: 280.ms)
                            .slideY(
                                begin: 0.06,
                                end: 0,
                                curve: Curves.easeOutCubic),
                      ),
                  ],
                  const SizedBox(height: 8),
                  _sectionHeader(c, 'Browse more',
                      Icons.travel_explore_rounded, 'Free · TheMealDB API'),
                  const SizedBox(height: 10),
                  if (loading && apiRecipes.isEmpty)
                    ...List.generate(3, (i) => const _RecipeSkeleton())
                  else if (browse.isEmpty && snap.hasError)
                    _errorBox(c, snap.error)
                  else if (browse.isEmpty)
                    EmptyState(
                      icon: Icons.restaurant_rounded,
                      title: 'No matches',
                      message: 'Try a different search or filter.',
                    )
                  else
                    for (var i = 0; i < browse.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _RecipeCard(
                          recipe: browse[i],
                          onTap: () =>
                              _RecipeSheet.show(context, browse[i]),
                        )
                            .animate(delay: (40 * i).ms)
                            .fadeIn(duration: 260.ms)
                            .slideY(
                                begin: 0.05,
                                end: 0,
                                curve: Curves.easeOutCubic),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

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
            onChanged: (v) => setState(() => _query = v),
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
        setState(() {
          _smartSort = !_smartSort;
          if (_smartSort) _rerankCache.clear();
        });
      },
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: on
              ? const Color(0xFF1B6FFF).withValues(alpha: 0.12)
              : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: on ? const Color(0xFF1B6FFF) : c.divider,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.auto_awesome_rounded,
              size: 12,
              color: on ? const Color(0xFF1B6FFF) : c.muted),
          const SizedBox(width: 5),
          Text('Smart',
              style: BBText.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: on ? const Color(0xFF1B6FFF) : c.muted)),
          const SizedBox(width: 4),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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

class _RecipeSkeleton extends StatelessWidget {
  const _RecipeSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.divider),
        ),
      ).animate(onPlay: (c) => c.repeat()).shimmer(
            duration: 1400.ms,
            color: Colors.white.withValues(alpha: 0.06),
          ),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.onTap});
  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Hero(
                tag: 'recipe-${recipe.id}',
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: recipe.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: c.divider),
                      errorWidget: (_, __, ___) => Container(
                        color: c.divider,
                        alignment: Alignment.center,
                        child:
                            const Icon(Icons.restaurant_rounded, size: 32),
                      ),
                      fadeInDuration: const Duration(milliseconds: 220),
                    ),
                    if (recipe.videoUrl != null)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.shade700,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.play_arrow_rounded,
                                    size: 14, color: Colors.white),
                                const SizedBox(width: 2),
                                Text('Video',
                                    style: BBText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11)),
                              ]),
                        ),
                      ),
                    if (recipe.dormFriendly)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: c.brand,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.home_work_rounded,
                                    size: 12, color: Colors.white),
                                const SizedBox(width: 4),
                                Text('Dorm OK',
                                    style: BBText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11)),
                              ]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.name, style: BBText.h3.copyWith(color: c.ink)),
                const SizedBox(height: 8),
                Row(children: [
                  _metric(c, Icons.schedule_rounded, '${recipe.minutes} min'),
                  const SizedBox(width: 12),
                  _metric(c, Icons.attach_money_rounded,
                      '\$${recipe.estimatedCost.toStringAsFixed(2)}'),
                  const SizedBox(width: 12),
                  _metric(c, Icons.fitness_center_rounded,
                      '${recipe.proteinGrams}g'),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in recipe.tags.take(3))
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(t,
                            style: BBText.caption.copyWith(
                                color: c.brand,
                                fontWeight: FontWeight.w700,
                                fontSize: 11)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BBColors c, IconData icon, String text) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: c.muted),
      const SizedBox(width: 4),
      Text(text, style: BBText.caption.copyWith(color: c.muted)),
    ]);
  }
}

class _RecipeSheet extends StatelessWidget {
  const _RecipeSheet({required this.recipe});
  final Recipe recipe;

  static Future<void> show(BuildContext context, Recipe recipe) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RecipeSheet(recipe: recipe),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) {
        return Container(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Hero(
                    tag: 'recipe-${recipe.id}',
                    child: CachedNetworkImage(
                      imageUrl: recipe.imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          Container(color: c.divider),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.name,
                        style: BBText.h1.copyWith(color: c.ink)),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _stat(c, Icons.schedule_rounded,
                          '${recipe.minutes} min'),
                      _stat(c, Icons.attach_money_rounded,
                          '\$${recipe.estimatedCost.toStringAsFixed(2)}'),
                      _stat(c, Icons.local_fire_department_rounded,
                          '${recipe.calories} kcal'),
                      _stat(c, Icons.fitness_center_rounded,
                          '${recipe.proteinGrams}g protein'),
                    ]),
                    if (recipe.dormFriendly) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: c.brand.withValues(alpha: 0.25)),
                        ),
                        child: Row(children: [
                          Icon(Icons.home_work_rounded,
                              size: 18, color: c.brand),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dorm friendly · only need ${recipe.gear.join(", ")}',
                              style: BBText.caption.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ]),
                      ),
                    ],
                    if (recipe.videoUrl != null) ...[
                      const SizedBox(height: 18),
                      Text('Watch tutorial',
                          style: BBText.h3.copyWith(color: c.ink)),
                      const SizedBox(height: 8),
                      _VideoTile(recipe: recipe),
                    ],
                    const SizedBox(height: 18),
                    Text('Find this recipe on',
                        style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    _SourceLinks(recipe: recipe),
                    const SizedBox(height: 22),
                    Text('Ingredients',
                        style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    for (final i in recipe.ingredients)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: c.brand,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(i,
                                    style:
                                        BBText.body.copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    const SizedBox(height: 22),
                    Text('Steps', style: BBText.h3.copyWith(color: c.ink)),
                    const SizedBox(height: 8),
                    for (var i = 0; i < recipe.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                margin: const EdgeInsets.only(top: 1),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.brand,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('${i + 1}',
                                    style: BBText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(recipe.steps[i],
                                    style: BBText.body
                                        .copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    if (recipe.tip != null) ...[
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: c.brand.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lightbulb_rounded,
                                  size: 18, color: c.brand),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(recipe.tip!,
                                    style: BBText.body
                                        .copyWith(color: c.ink)),
                              ),
                            ]),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(BBColors c, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.divider),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: c.muted),
        const SizedBox(width: 6),
        Text(text,
            style: BBText.caption
                .copyWith(color: c.ink, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({required this.recipe});
  final Recipe recipe;

  Future<void> _open(BuildContext context) async {
    final url = recipe.videoUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.platformDefault);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open manually: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final thumb = recipe.videoThumbnailUrl;
    return GestureDetector(
      onTap: () => _open(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          color: c.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumb != null)
                      CachedNetworkImage(
                        imageUrl: thumb,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            Container(color: c.divider),
                      )
                    else
                      Container(color: c.divider),
                    Container(color: Colors.black.withValues(alpha: 0.25)),
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.play_arrow_rounded,
                            size: 36, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Row(children: [
                  Icon(Icons.smart_display_rounded, size: 16, color: c.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      recipe.videoCreator ?? 'Watch on YouTube',
                      style: BBText.caption.copyWith(
                          color: c.ink, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Icon(Icons.open_in_new_rounded, size: 14, color: c.muted),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceLinks extends StatelessWidget {
  const _SourceLinks({required this.recipe});
  final Recipe recipe;

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url),
        mode: LaunchMode.platformDefault);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final q = Uri.encodeComponent(recipe.name);
    final sources = <_Src>[
      _Src('Allrecipes', 'https://www.allrecipes.com/search?q=$q',
          const Color(0xFFE3242B)),
      _Src('Tasty', 'https://tasty.co/search?q=$q', const Color(0xFFEE3424)),
      _Src('YouTube',
          recipe.videoUrl ??
              'https://www.youtube.com/results?search_query=${q}+recipe',
          const Color(0xFFCC0000)),
      _Src('Google', 'https://www.google.com/search?q=${q}+recipe',
          const Color(0xFF4285F4)),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in sources)
          GestureDetector(
            onTap: () => _open(context, s.url),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: s.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: s.color.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration:
                      BoxDecoration(color: s.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(s.label,
                    style: BBText.caption.copyWith(
                        color: c.ink, fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                Icon(Icons.open_in_new_rounded, size: 12, color: c.muted),
              ]),
            ),
          ),
      ],
    );
  }
}

class _Src {
  const _Src(this.label, this.url, this.color);
  final String label;
  final String url;
  final Color color;
}
