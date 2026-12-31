import 'package:flutter/material.dart';

import 'nav.dart';
import 'screens/recipes/cook_screen.dart';
import 'screens/recipes/recipe_loader.dart';
import 'screens/recipes/recipe_page.dart';
import 'services/mealdb_service.dart';
import 'theme/bb_theme.dart';
import 'widgets/page_region.dart';

class AppRouteParser extends RouteInformationParser<Uri> {
  const AppRouteParser();

  @override
  Future<Uri> parseRouteInformation(RouteInformation routeInformation) async =>
      routeInformation.uri;

  @override
  RouteInformation restoreRouteInformation(Uri configuration) =>
      RouteInformation(uri: configuration);
}

/// Shows [shell] for the open page, with the open recipes over it. Panels are
/// pushed with the ordinary [Navigator].
class AppRouterDelegate extends RouterDelegate<Uri>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Uri> {
  AppRouterDelegate(this.nav, {required this.shell}) {
    nav.addListener(notifyListeners);
  }

  final AppNav nav;
  final Widget shell;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey();

  @override
  Uri get currentConfiguration => nav.address;

  @override
  Future<void> setNewRoutePath(Uri configuration) async {
    // Closes panels that belong to what was open before.
    navigatorKey.currentState?.popUntil((route) => route.settings is Page);
    nav.goTo(configuration);
  }

  String get _title {
    final name = switch (nav.recipes.lastOrNull) {
      final id? => findRecipe(id)?.name ?? 'Recipe',
      null when nav.section != RecipeSection.discover => nav.section.label,
      null => nav.page.label,
    };
    return nav.page == AppPage.home && nav.recipes.isEmpty
        ? 'BargainByte: food and budget planning for CSUN students'
        : '$name | BargainByte';
  }

  @override
  Widget build(BuildContext context) => Title(
        title: _title,
        color: BBTokens.csunRed,
        child: Navigator(
          key: navigatorKey,
          pages: [
            ScreenPage(child: shell),
            for (final id in nav.recipes)
              ScreenPage(
                key: ValueKey(id),
                child: RecipeLoader(id, builder: RecipePage.new),
              ),
            if (nav.cooking)
              ScreenPage(
                key: _cookKey,
                child: RecipeLoader(nav.recipes.last, builder: CookScreen.new),
              ),
          ],
          onDidRemovePage: (page) {
            switch (page.key) {
              case _cookKey:
                nav.stopCooking();
              case ValueKey<String>(:final value):
                nav.closeRecipe(value);
            }
          },
        ),
      );

  static const _cookKey = ValueKey(true);

  @override
  void dispose() {
    nav.removeListener(notifyListeners);
    super.dispose();
  }
}
