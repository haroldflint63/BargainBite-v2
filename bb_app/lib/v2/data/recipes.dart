import 'recipe.dart';
import 'recipe_catalog.g.dart';

/// The recipes that ship with the app. `tools/recipes` writes them.
class SampleRecipes {
  SampleRecipes._();

  static const List<Recipe> all = catalogRecipes;

  static final _byId = {for (final r in all) r.id: r};

  /// Null when there is no such recipe.
  static Recipe? byId(String id) => _byId[id];
}
