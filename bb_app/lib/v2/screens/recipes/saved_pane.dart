import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/recipe.dart';
import '../../nav.dart';
import '../../services/mealdb_service.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'recipe_card.dart';

/// The recipes the student bookmarked.
class SavedPane extends StatefulWidget {
  const SavedPane({super.key});

  @override
  State<SavedPane> createState() => _SavedPaneState();
}

class _SavedPaneState extends State<SavedPane> {
  /// Loads the saved recipes from TheMealDB that the app does not have yet,
  /// and says how many could not be loaded.
  late Future<int> _missing = _load();

  Future<int> _load() async {
    final wanted = context
        .read<BBAppState>()
        .favorites
        .where((id) => findRecipe(id) == null);
    final loaded = await Future.wait<Recipe?>([
      for (final id in wanted)
        MealDbService.instance.byId(id).catchError((_) => null),
    ]);
    return loaded.where((r) => r == null).length;
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<BBAppState>().favorites;
    if (favorites.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved recipes',
        message: 'Select the bookmark on a recipe to keep it here.',
        actionLabel: 'Find a recipe',
        onAction: () => context.read<AppNav>().open(AppPage.recipes),
      );
    }
    final c = BBColors.of(context);
    return FutureBuilder(
      future: _missing,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (snapshot.data case final n? when n > 0) ...[
            ErrorBanner(
              message: '$n saved ${n == 1 ? 'recipe' : 'recipes'} from '
                  'TheMealDB could not be loaded.',
              onRetry: () => setState(() => _missing = _load()),
            ),
            const SizedBox(height: 16),
          ],
          RecipeGrid(favorites.map(findRecipe).nonNulls),
          if (!snapshot.hasData) ...[
            const SizedBox(height: 16),
            Text('Loading recipes from TheMealDB…',
                style: BBText.caption.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }
}
