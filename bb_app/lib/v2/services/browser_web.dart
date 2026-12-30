import 'package:web/web.dart' as web;

final _query = web.window.matchMedia('(prefers-reduced-motion: reduce)');

bool browserPrefersReducedMotion() => _query.matches;

/// Time since the browser started to open this page.
Duration? timeSincePageOpened() =>
    Duration(milliseconds: web.window.performance.now().round());

/// Moves a screen reader to the page's title, as web/accessibility.js does
/// when a page opens.
void readFromTitle() {
  (web.document.querySelector('[role="main"] h1') as web.HTMLElement?)
    ?..tabIndex = -1
    ..focus();
}
