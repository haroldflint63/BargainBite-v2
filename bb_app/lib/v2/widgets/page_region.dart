import 'package:flutter/material.dart';

/// The main part of the window. When a new one appears, the browser moves a
/// screen reader to its first heading.
///
/// Flutter gives every route the role of a dialog. web/accessibility.js turns
/// it into a main landmark where it finds this [identifier].
class PageRegion extends StatelessWidget {
  const PageRegion({super.key, required this.title, required this.child});

  static const identifier = 'page';

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        identifier: identifier,
        container: true,
        explicitChildNodes: true,
        scopesRoute: true,
        namesRoute: true,
        label: title,
        child: child,
      );
}

/// A route for a whole page. Its content should have a [PageRegion], because
/// [MaterialPageRoute] would announce a dialog without a name.
class ScreenRoute<T> extends PageRoute<T> with MaterialRouteTransitionMixin<T> {
  ScreenRoute(this.builder, {super.settings});

  final WidgetBuilder builder;

  @override
  bool get maintainState => true;

  @override
  Widget buildContent(BuildContext context) => builder(context);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      buildContent(context);
}

/// [ScreenRoute] for a [Navigator] that is given its pages.
class ScreenPage extends Page<void> {
  const ScreenPage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _ScreenPageRoute(this);
}

class _ScreenPageRoute extends ScreenRoute<void> {
  _ScreenPageRoute(ScreenPage page) : super((_) => page.child, settings: page);

  // The page can be replaced while the route stays.
  @override
  Widget buildContent(BuildContext context) => (settings as ScreenPage).child;
}
