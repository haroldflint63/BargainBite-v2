import 'package:web/web.dart' as web;

final _query = web.window.matchMedia('(prefers-reduced-motion: reduce)');

bool browserPrefersReducedMotion() => _query.matches;

/// Time since the browser started to open this page.
Duration? timeSincePageOpened() =>
    Duration(milliseconds: web.window.performance.now().round());
