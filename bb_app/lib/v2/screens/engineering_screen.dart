import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/usage.dart';
import '../nav.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/outside_link.dart';
import '../widgets/responsive_grid.dart';

typedef _Json = Map<String, dynamic>;

/// How each part of the app was measured. The numbers come from the files that
/// the evaluation scripts write, so they cannot drift from the last run.
class EngineeringScreen extends StatefulWidget {
  const EngineeringScreen({super.key, this.read});

  /// Replaces reading from the app's files in tests.
  final Future<String> Function(String path)? read;

  static const files = [
    'guardrails',
    'agent',
    'search',
    'ranking',
    'budget',
    'page_load',
  ];
  static const _source = 'https://github.com/haroldflint63/BargainBite-v2';

  @override
  State<EngineeringScreen> createState() => _EngineeringScreenState();
}

class _EngineeringScreenState extends State<EngineeringScreen> {
  late final _results = _load();

  Future<Map<String, _Json>> _load() async {
    final read = widget.read ?? rootBundle.loadString;
    return {
      for (final name in EngineeringScreen.files)
        name: jsonDecode(await read('evals/results/$name.json')) as _Json,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: FutureBuilder(
          future: _results,
          builder: (context, snapshot) => PageList(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
            children: [
              const PageHeader(
                'Under the hood',
                'How each part of BargainByte was tested, and what it scored. '
                    'No real student data was used.',
              ),
              if (snapshot.data case final results?)
                ..._sections(c, results)
              else if (snapshot.hasError)
                const ErrorBanner(message: 'The results could not be loaded.')
              else
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(BBColors c, Map<String, _Json> r) {
    final guard = r['guardrails']!;
    final agent = r['agent']!;
    final search = r['search']!;
    final ranking = r['ranking']!;
    final budget = r['budget']!;
    final loading = r['page_load']!;
    final devices = (loading['results'] as _Json).values.cast<_Json>();
    final searches = (search['results'] as _Json).cast<String, dynamic>();
    final rankers = (ranking['results'] as _Json).cast<String, dynamic>();
    final wide = BBBreakpoints.isWide(context);
    return [
      ResponsiveGrid(minColumnWidth: wide ? 195 : 150, children: [
        StatTile(
            label: 'Answer checks',
            value: '${guard['handled_correctly']} of ${guard['cases']}'),
        StatTile(
            label: 'Live questions',
            value: '${agent['passed']} of ${agent['questions']}'),
        StatTile(
            label: 'Search recall at 5',
            value: _percent(searches['Meaning (in the app)']['recall_at_5'])),
        StatTile(
            label: 'Lowest bill found',
            value: '${budget['exact_minimum_found']} of ${budget['compared']}'),
      ]),
      _section(
        c,
        'Assistant',
        'A model picks from 16 tools. Code then checks its answer for prices, '
            'numbers and claims that no tool gave. A failed answer goes back '
            'once, and after that the app answers without the model.',
        [
          for (final MapEntry(:key, :value)
              in (guard['groups'] as _Json).entries)
            (
              _checks[key] ?? key,
              [
                for (final count in ['stopped', 'let_through'])
                  switch ((value as _Json)[count]) {
                    '0 of 0' => 'None',
                    final other => '$other',
                  },
              ]
            ),
        ],
        columns: const ['Wrong, and stopped', 'Fine, and let through'],
        note: '${guard['written']} cases were written by hand and '
            '${guard['generated']} were generated from the menu and recipes. '
            'The checks were improved on these cases, so expect new wording to '
            'do worse. The live questions ran once on ${agent['date']}, with a '
            'median answer time of ${_seconds(agent['median_ms'])}. '
            '${_mostReplies(agent['answered_by'] as _Json)}',
      ),
      _section(
        c,
        'Recipe search',
        'The app compares the meaning of a request with every recipe. Without '
            'a connection it ranks by keywords.',
        [
          for (final MapEntry(:key, :value) in searches.entries)
            (
              key,
              [
                _percent((value as _Json)['recall_at_5']),
                (value['mrr'] as num).toStringAsFixed(2),
              ]
            ),
        ],
        columns: const ['Recall at 5', 'Mean reciprocal rank'],
        best: 'Meaning (in the app)',
        note: '${search['queries']} requests over ${search['recipes']} '
            'recipes, all written by the developer. The embedding model was '
            'chosen on the same requests, so this is optimistic.',
      ),
      _section(
        c,
        'Meal ranking',
        'A linear choice model orders food after hard limits such as '
            'allergens are applied. It can explain every suggestion exactly.',
        [
          for (final MapEntry(:key, :value) in rankers.entries)
            (
              key,
              [
                '${_percent((value as _Json)['top1'])} '
                    '(${_percent(value['top1_low'])} to '
                    '${_percent(value['top1_high'])})',
                _percent(value['top3']),
              ]
            ),
        ],
        columns: const ['First pick right (95% interval)', 'In top 3'],
        best: 'Choice model (in the app)',
        note: 'Trained and tested on made-up students with real campus '
            'weather, so it shows that the method works, not how well it fits '
            'real people. The gain over "Nearest first" is within the margin '
            'of error. Satellite sunlight did not help, so it was left out.',
      ),
      _section(
        c,
        'Grocery planner',
        'A search that runs in the browser looks for the lowest bill in whole '
            'packages. An exact solver, OR-Tools, checks it.',
        [
          ('Requests with a plan', ['${budget['compared']}']),
          ('Matched the exact minimum', ['${budget['exact_minimum_found']}']),
          (
            'Impossible, and reported as impossible',
            ['${budget['impossible_and_reported_as_such']}']
          ),
          ('Median time', ['${budget['median_ms']} ms']),
        ],
        columns: const ['Result'],
        note: '${budget['requests']} generated requests that were not used to '
            'tune the search. Times are from a laptop, not a phone.',
      ),
      _section(
        c,
        'Loading',
        'The time until Home shows. The first visit downloads '
            '${_megabytes(devices.first['first_visit'])} MB, most of it the '
            'drawing engine. Later visits only ask whether there is a new '
            'release.',
        [
          for (final device in devices)
            (
              device['label'] as String,
              [
                for (final visit in ['first_visit', 'second_visit'])
                  _seconds((device[visit] as _Json)['home_shown_ms']),
              ]
            ),
        ],
        columns: const ['First visit', 'Second visit'],
        note: 'The middle of ${loading['runs']} runs with the built site on a '
            'laptop. The phone and its connection are imitated. Photos and '
            'data from other sites are not included.',
      ),
      ..._thisDevice(c),
      const SizedBox(height: 32),
      Wrap(spacing: 12, runSpacing: 12, children: [
        const OutsideLink('Source code', EngineeringScreen._source,
            icon: Icons.code_rounded),
        OutlinedButton.icon(
          onPressed: () => context.read<AppNav>().open(AppPage.satelliteLab),
          icon: const Icon(Icons.satellite_alt_outlined, size: 18),
          label: const Text('Satellite lab'),
        ),
      ]),
    ];
  }

  /// What the visitor's own use measured.
  List<Widget> _thisDevice(BBColors c) {
    final state = context.watch<BBAppState>();
    final usage = state.usage;
    if (usage.isEmpty) return const [];
    return [
      _section(
        c,
        'On this device',
        'Measured while you used BargainByte here. These numbers stay in this '
            'browser and are never sent.',
        [
          for (final what in UsageTime.values)
            if (usage.timeOf(what) case (:final medianMs, :final times))
              (what.label, [_duration(medianMs), '$times']),
          for (final what in UsageCount.values)
            if (usage.of(what) case final count when count > 0)
              (what.label, ['', '$count']),
        ],
        columns: const ['Median time', 'Count'],
        note: 'Times cover the last 20 uses of each part. Counts never '
            'include what you typed or searched for.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: state.clearUsage,
          child: const Text('Clear these numbers'),
        ),
      ),
    ];
  }

  /// What each group of cases checks for.
  static const _checks = {
    'emergency': 'Emergencies, answered without the model',
    'distress': 'Signs of distress, answered without the model',
    'ordinary question': 'Ordinary questions',
    'price': 'Prices',
    'number': 'Protein, calories and times',
    'allergy': 'Promises about allergens',
    'promise': 'Promises about safety, access and shade',
    'medical': 'Medical claims',
    'already done': 'Claims to have changed your data',
    'weather claim': 'Weather and satellite claims',
    'link': 'Web links',
  };

  static String _percent(Object? share) =>
      '${((share as num) * 100).toStringAsFixed(share == 1 ? 0 : 1)}%';
  static String _megabytes(Object? visit) =>
      (((visit as _Json)['kilobytes'] as num) / 1024).toStringAsFixed(1);
  static String _seconds(Object? ms) =>
      '${((ms as num) / 1000).toStringAsFixed(1)} s';

  /// Names the model that a score belongs to.
  static String _mostReplies(_Json answeredBy) {
    final counts = answeredBy.cast<String, int>().entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = counts.fold(0, (sum, entry) => sum + entry.value);
    final MapEntry(key: model, value: most) = counts.first;
    return '${model.split('/').last} gave $most of the $total replies.';
  }

  static String _duration(int ms) => ms < 1000 ? '$ms ms' : _seconds(ms);

  Widget _section(
    BBColors c,
    String title,
    String about,
    List<(String, List<String>)> rows, {
    required List<String> columns,
    required String note,
    String? best,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(title),
          const SizedBox(height: 4),
          Text(about, style: BBText.body.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: _Results(rows, columns: columns, best: best),
          ),
          const SizedBox(height: 8),
          Text(note, style: BBText.caption.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}

/// A table of results. Where its words would not fit side by side, each result
/// is a block with one value below the other.
class _Results extends StatelessWidget {
  const _Results(this.rows, {required this.columns, this.best});

  final List<(String, List<String>)> rows;
  final List<String> columns;

  /// The row in bold.
  final String? best;

  /// How much wider than the others the first column is.
  static const _firstColumn = 1.6;
  static const _padding = EdgeInsets.symmetric(vertical: 10, horizontal: 8);

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final needed = MediaQuery.textScalerOf(context).scale(80) *
        (_firstColumn + columns.length);
    return LayoutBuilder(
      builder: (_, box) => box.maxWidth < needed ? _blocks(c) : _table(c),
    );
  }

  TextStyle _style(BBColors c, String label) =>
      (label == best ? BBText.bodyStrong : BBText.body).copyWith(color: c.ink);

  Widget _table(BBColors c) {
    Widget cell(String text, TextStyle style,
            {TextAlign align = TextAlign.right, String? column}) =>
        Padding(
          padding: _padding,
          child: Text(text,
              // Flutter has no tables for screen readers yet, so each value
              // says which column it is in.
              semanticsLabel: column == null ? null : '$column: $text',
              textAlign: align,
              style: style),
        );
    return Table(
      columnWidths: const {0: FlexColumnWidth(_firstColumn)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(horizontalInside: BorderSide(color: c.divider)),
      children: [
        TableRow(children: [
          const SizedBox.shrink(),
          for (final column in columns)
            cell(column, BBText.caption.copyWith(color: c.ink)),
        ]),
        for (final (label, values) in rows)
          TableRow(children: [
            cell(label, _style(c, label), align: TextAlign.left),
            for (final (i, value) in values.indexed)
              cell(value, _style(c, label), column: columns[i]),
          ]),
      ],
    );
  }

  Widget _blocks(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (label, values)) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: c.divider),
            Padding(
              padding: _padding,
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: BBText.bodyStrong.copyWith(color: c.ink)),
                    for (final (i, value) in values.indexed)
                      if (value.isNotEmpty)
                        Text('${columns[i]}: $value', style: _style(c, label)),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
}
