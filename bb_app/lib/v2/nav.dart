import 'package:flutter/material.dart';

import 'services/mealdb_service.dart';

/// Every page in the app, with the address it has on the web.
enum AppPage {
  home('', 'Home', Icons.home_outlined, maxWidth: 1180),
  deals('deals', 'Deals', Icons.local_offer_outlined, maxWidth: 1080),
  ask('ask', 'Ask AI', Icons.auto_awesome_outlined, maxWidth: 760),
  map('map', 'Map', Icons.map_outlined),
  plan('plan', 'Meal plan', Icons.calendar_today_outlined, maxWidth: 820),
  recipes('recipes', 'Recipes', Icons.menu_book_outlined, maxWidth: 1180),
  savings('savings', 'Savings', Icons.savings_outlined, maxWidth: 820),
  campus('campus-intelligence', 'Campus Intelligence',
      Icons.satellite_alt_outlined,
      maxWidth: 1180),
  profile('profile', 'Profile', Icons.person_outline_rounded, maxWidth: 760),
  demo('demo', 'AI tour', Icons.play_circle_outline_rounded, maxWidth: 820),
  engineering('engineering', 'Under the hood', Icons.insights_outlined,
      maxWidth: 900),
  satelliteLab('engineering/satellite-lab', 'Satellite lab',
      Icons.satellite_alt_outlined,
      maxWidth: 900, listed: false);

  const AppPage(this.path, this.label, this.icon,
      {this.maxWidth = double.infinity, this.listed = true});

  final String path;
  final String label;
  final IconData icon;

  /// Keeps lines readable on wide screens.
  final double maxWidth;

  /// Whether the menus show it. Others are reached from a page.
  final bool listed;

  /// The page at [address]. Unknown addresses open Home.
  static AppPage at(Uri address) {
    final path = address.pathSegments.join('/');
    return values.where((p) => p.path == path).firstOrNull ??
        (path.startsWith('${recipes.path}/') ? recipes : home);
  }
}

/// The parts of the Recipes page, each with its own address.
enum RecipeSection {
  discover('Discover'),
  watch('Watch and cook'),
  pantry('My pantry'),
  budget('Budget meals'),
  saved('Saved'),
  chef('AI chef');

  const RecipeSection(this.label);
  final String label;
}

/// What is open. The address bar follows it, and it follows the browser's back
/// and forward buttons.
class AppNav extends ChangeNotifier {
  AppNav([Uri? address]) {
    if (address != null) goTo(address);
  }

  static const _cook = 'cook';

  AppPage _page = AppPage.home;
  AppPage get page => _page;

  RecipeSection _section = RecipeSection.discover;
  RecipeSection get section => _section;

  final _recipes = <String>[];

  /// Ids of the recipes open over the page, the newest last.
  List<String> get recipes => List.unmodifiable(_recipes);

  /// Whether the newest recipe is being cooked.
  bool _cooking = false;
  bool get cooking => _cooking;

  int? _servings;

  /// How many servings are being cooked, when the student changed it.
  int? get servings => _servings;

  static Uri recipeAddress(String id, {bool cooking = false}) =>
      Uri(path: '/${AppPage.recipes.path}/$id${cooking ? '/$_cook' : ''}');

  Uri get address => switch (_recipes.lastOrNull) {
        final id? => recipeAddress(id, cooking: _cooking),
        null
            when _page == AppPage.recipes &&
                _section != RecipeSection.discover =>
          Uri(path: '/${_page.path}/${_section.name}'),
        null => Uri(path: '/${_page.path}'),
      };

  /// Follows the address bar.
  void goTo(Uri address) {
    final before = this.address;
    final path = address.pathSegments;
    final page = AppPage.at(address);
    final id = page == AppPage.recipes ? path.elementAtOrNull(1) : null;
    final section = RecipeSection.values.where((s) => s.name == id).firstOrNull;
    if (id != null && section == null && isRecipeId(id)) {
      final open = _recipes.indexOf(id);
      if (open >= 0) {
        _recipes.removeRange(open + 1, _recipes.length);
      } else {
        if (_recipes.isEmpty) _page = AppPage.recipes;
        _recipes
          ..clear()
          ..add(id);
        _servings = null;
      }
      _cooking = path.elementAtOrNull(2) == _cook;
    } else {
      _recipes.clear();
      _cooking = false;
      _page = page;
      _section = section ?? RecipeSection.discover;
    }
    if (this.address != before) notifyListeners();
  }

  String? _venue;

  /// The place the map should open at, once.
  String? takeVenue() {
    final id = _venue;
    _venue = null;
    return id;
  }

  /// Opens [page] in place of everything that is open. The map can start at a
  /// [venue].
  void open(
    AppPage page, {
    RecipeSection section = RecipeSection.discover,
    String? venue,
  }) {
    _venue = venue;
    final before = address;
    _page = page;
    _section = section;
    _recipes.clear();
    _cooking = false;
    if (address != before) notifyListeners();
  }

  void openRecipe(String id) => _openRecipe(id, cooking: false);

  /// Opens the steps of a recipe one at a time, for this many [servings] or
  /// for as many as it was written for.
  void cook(String id, {int? servings}) =>
      _openRecipe(id, cooking: true, servings: servings);

  void _openRecipe(String id, {required bool cooking, int? servings}) {
    _recipes
      ..remove(id)
      ..add(id);
    _cooking = cooking;
    _servings = servings;
    notifyListeners();
  }

  void stopCooking() {
    if (!_cooking) return;
    _cooking = false;
    notifyListeners();
  }

  void closeRecipe(String id) {
    if (!_recipes.remove(id)) return;
    _cooking = false;
    notifyListeners();
  }
}
