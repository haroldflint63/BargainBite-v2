import 'package:web/web.dart' as web;

final _query = web.window.matchMedia('(prefers-reduced-motion: reduce)');

bool browserPrefersReducedMotion() => _query.matches;
