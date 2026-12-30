import 'package:flutter/material.dart';

import 'theme/bb_theme.dart';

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

  static AppPage at(Uri uri) {
    final path = uri.pathSegments.join('/');
    return values.where((p) => p.path == path).firstOrNull ?? home;
  }
}

/// Which page is open. The address bar follows it, and it follows the
/// browser's back and forward buttons.
class AppNav extends ChangeNotifier {
  AppNav([this._page = AppPage.home]);

  AppPage _page;
  AppPage get page => _page;

  String? _venue;

  /// The place the map should open at, once.
  String? takeVenue() {
    final id = _venue;
    _venue = null;
    return id;
  }

  /// Opens [page]. The map can start at a [venue].
  void open(AppPage page, {String? venue}) {
    _venue = venue;
    if (page == _page) return;
    _page = page;
    notifyListeners();
  }
}

class AppRouteParser extends RouteInformationParser<AppPage> {
  const AppRouteParser();

  @override
  Future<AppPage> parseRouteInformation(
          RouteInformation routeInformation) async =>
      AppPage.at(routeInformation.uri);

  @override
  RouteInformation restoreRouteInformation(AppPage configuration) =>
      RouteInformation(uri: Uri(path: '/${configuration.path}'));
}

/// Shows [shell] for the open page. Recipes and other details are pushed over
/// it with the ordinary [Navigator].
class AppRouterDelegate extends RouterDelegate<AppPage>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<AppPage> {
  AppRouterDelegate(this.nav, this.shell) {
    nav.addListener(notifyListeners);
  }

  final AppNav nav;
  final Widget shell;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey();

  @override
  AppPage get currentConfiguration => nav.page;

  @override
  Future<void> setNewRoutePath(AppPage configuration) async {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    nav.open(configuration);
  }

  @override
  Widget build(BuildContext context) => Title(
        title: nav.page == AppPage.home
            ? 'BargainByte: food and budget planning for CSUN students'
            : '${nav.page.label} | BargainByte',
        color: BBTokens.csunRed,
        child: Navigator(
          key: navigatorKey,
          pages: [MaterialPage(child: shell)],
          onDidRemovePage: (_) {},
        ),
      );

  @override
  void dispose() {
    nav.removeListener(notifyListeners);
    super.dispose();
  }
}
