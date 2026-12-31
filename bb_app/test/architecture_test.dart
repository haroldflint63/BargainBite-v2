// Which parts of the app may use which. Rules and data must not depend on
// screens, so that they can be tested and reused without drawing anything.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _logic = {
  'agent',
  'campus',
  'cooking',
  'data',
  'planner',
  'recommend',
  'satellite',
  'search',
  'services',
};

/// What only code that draws may use.
final _drawing = RegExp(r'package:flutter/material\.dart|package:provider/|'
    r'(^|/)(screens|theme|widgets)/|(^|/)(app_frame|router|shell)\.dart');

final _import = RegExp(r"^(?:import|export) '([^']+)'", multiLine: true);

Iterable<(String, String)> _importsOf(String folder) => [
      for (final file in Directory('lib/v2/$folder')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')))
        for (final match in _import.allMatches(file.readAsStringSync()))
          (file.path, match[1]!),
    ];

void main() {
  test('rules and data do not depend on screens', () {
    expect([
      for (final folder in _logic)
        for (final (file, used) in _importsOf(folder))
          if (used.contains(_drawing)) '$file uses $used',
    ], isEmpty);
  });

  test('shared widgets do not depend on a screen', () {
    expect([
      for (final (file, used) in _importsOf('widgets'))
        if (used.contains('screens/')) '$file uses $used',
    ], isEmpty);
  });

  test('every folder is covered', () {
    final folders = {
      for (final entry in Directory('lib/v2').listSync().whereType<Directory>())
        entry.path.split('/').last,
    };
    expect(folders.difference(_logic), {'demo', 'screens', 'theme', 'widgets'});
  });
}
