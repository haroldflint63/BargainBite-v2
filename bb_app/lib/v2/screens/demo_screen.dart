import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../demo/demo_script.dart';
import '../router.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'map/map_layers.dart';
import 'recipes/recipe_sheet.dart';

/// A short tour of how the app works. See [DemoScript] for what is real.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  static const _stepTime = Duration(seconds: 6);

  late final _script = DemoScript(context.read<BBAppState>());
  final _results = <int, DemoResult>{};
  int _step = 0;
  bool _started = false;
  bool _playing = false;
  bool _failed = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    if (_started) _script.dispose();
    super.dispose();
  }

  bool get _last => _step == _script.steps.length - 1;

  /// Runs every step up to [step] in order, because later ones build on them.
  Future<void> _open(int step) async {
    _timer?.cancel();
    setState(() {
      _started = true;
      _step = step;
      _failed = false;
    });
    try {
      for (var i = 0; i <= step; i++) {
        _results[i] ??= await _script.steps[i].run();
      }
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
    if (!mounted || _step != step) return;
    setState(() {});
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_playing) return;
    if (_last) {
      setState(() => _playing = false);
    } else {
      _timer = Timer(_stepTime, () => _open(_step + 1));
    }
  }

  void _togglePlay() {
    setState(() => _playing = !_playing);
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
          children: [
            const PageHeader(
              'Explore BargainByte AI',
              'A 90-second tour that runs the real code on a made-up student. '
                  'Nothing you saved is used or changed.',
            ),
            if (!_started) _intro(c) else ..._tour(c),
          ],
        ),
      ),
    );
  }

  Widget _intro(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            FilledButton.icon(
              onPressed: () {
                _playing = true;
                _open(0);
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play the tour'),
            ),
            OutlinedButton(
              onPressed: () => _open(0),
              child: const Text('Step through it myself'),
            ),
          ]),
          const SizedBox(height: 24),
          ResponsiveGrid(minColumnWidth: 300, children: [
            for (final (i, step) in _script.steps.indexed)
              GlassCard(
                padding: const EdgeInsets.all(14),
                onTap: () => _open(i),
                child: Row(children: [
                  Icon(step.icon, size: 22, color: c.brand),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${i + 1}. ${step.title}',
                        style: BBText.bodyStrong.copyWith(color: c.ink)),
                  ),
                ]),
              ),
          ]),
        ],
      );

  List<Widget> _tour(BBColors c) {
    final step = _script.steps[_step];
    final result = _results[_step];
    final count = _script.steps.length;
    return [
      LinearProgressIndicator(
        value: (_step + 1) / count,
        semanticsLabel: 'Tour progress',
        borderRadius: BorderRadius.circular(4),
      ),
      const SizedBox(height: 20),
      Text('Step ${_step + 1} of $count',
          style: BBText.caption.copyWith(color: c.muted)),
      const SizedBox(height: 4),
      Row(children: [
        Icon(step.icon, color: c.brand),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Text(step.title, style: BBText.h2.copyWith(color: c.ink)),
          ),
        ),
      ]),
      const SizedBox(height: 4),
      Text(step.about, style: BBText.body.copyWith(color: c.ink)),
      const SizedBox(height: 16),
      if (_failed)
        ErrorBanner(
          message: 'This step could not run.',
          onRetry: () => _open(_step),
        )
      else if (result == null)
        const SkeletonBox(height: 160)
      else
        _result(c, step, result),
      const SizedBox(height: 20),
      Wrap(spacing: 12, runSpacing: 12, children: [
        OutlinedButton(
          onPressed: _step == 0 ? null : () => _open(_step - 1),
          child: const Text('Back'),
        ),
        if (!_last) ...[
          FilledButton(
            onPressed: () => _open(_step + 1),
            child: const Text('Next'),
          ),
          TextButton.icon(
            onPressed: _togglePlay,
            icon:
                Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(_playing ? 'Pause' : 'Play'),
          ),
        ] else ...[
          FilledButton(
            onPressed: () => context.read<AppNav>().open(AppPage.engineering),
            child: const Text('See all results'),
          ),
          TextButton(
            onPressed: () => context.read<AppNav>().open(AppPage.home),
            child: const Text('Use the app'),
          ),
        ],
      ]),
    ];
  }

  Widget _result(BBColors c, DemoStep step, DemoResult result) => GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AIBadge(
              label: result.source.label,
              icon: Icons.info_outline,
              tone: switch (result.source) {
                DemoSource.simulated => BadgeTone.warn,
                DemoSource.scripted => BadgeTone.ai,
                DemoSource.live => BadgeTone.good,
                DemoSource.computed || DemoSource.saved => BadgeTone.neutral,
              },
            ),
            const SizedBox(height: 12),
            for (final (label, value) in result.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(label,
                          style: BBText.body.copyWith(color: c.muted)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Text(value,
                          style: BBText.bodyStrong.copyWith(color: c.ink)),
                    ),
                  ],
                ),
              ),
            if (step.showsPlants) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(BBTokens.r12),
                child: Image(
                  image: Vegetation.picture,
                  height: 260,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: 'Map of plant life on campus',
                ),
              ),
            ],
            if (result.takeaway case final text?) ...[
              const SizedBox(height: 8),
              Text(text, style: BBText.body.copyWith(color: c.ink)),
            ],
            if (result.recipe case final recipe?) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  if (_playing) _togglePlay();
                  RecipeSheet.show(context, recipe);
                },
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('Open the recipe and video'),
              ),
            ],
          ],
        ),
      );
}
