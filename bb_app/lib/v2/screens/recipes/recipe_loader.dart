import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/recipe.dart';
import '../../nav.dart';
import '../../services/mealdb_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/page_region.dart';

/// Builds a page for the recipe called [id]. Recipes from TheMealDB may have
/// to be loaded first, for example when someone opens a shared link.
class RecipeLoader extends StatefulWidget {
  const RecipeLoader(this.id, {super.key, required this.builder});

  final String id;
  final Widget Function(Recipe recipe) builder;

  @override
  State<RecipeLoader> createState() => _RecipeLoaderState();
}

class _RecipeLoaderState extends State<RecipeLoader> {
  late Future<Recipe?> _loading = _load();

  Future<Recipe?> _load() async =>
      findRecipe(widget.id) ?? await MealDbService.instance.byId(widget.id);

  @override
  Widget build(BuildContext context) {
    if (findRecipe(widget.id) case final recipe?) return widget.builder(recipe);
    return FutureBuilder(
      future: _loading,
      builder: (context, snapshot) => switch (snapshot) {
        AsyncSnapshot(data: final recipe?) => widget.builder(recipe),
        AsyncSnapshot(connectionState: ConnectionState.waiting) =>
          _frame(const RepaintBoundary(child: CircularProgressIndicator())),
        AsyncSnapshot(hasError: true) => _frame(ErrorBanner(
            message: 'TheMealDB did not respond, so this recipe could not be '
                'loaded.',
            onRetry: () => setState(() => _loading = _load()),
          )),
        _ => _frame(EmptyState(
            icon: Icons.search_off_rounded,
            title: 'This recipe is no longer available',
            message: 'TheMealDB has no recipe with this number.',
            actionLabel: 'See all recipes',
            onAction: () => context.read<AppNav>().open(AppPage.recipes),
          )),
      },
    );
  }

  Widget _frame(Widget child) => PageRegion(
        title: 'Recipe',
        child: Scaffold(
          backgroundColor: BBColors.of(context).bg,
          appBar: AppBar(
              excludeHeaderSemantics: true, // It has a heading already.
              title: const Heading('Recipe', level: 1, style: BBText.h3)),
          body: Center(
              child: Padding(padding: const EdgeInsets.all(24), child: child)),
        ),
      );
}
