import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'log_meal_panel.dart';
import 'recipe_sheet.dart';

/// Watch and Cook: one large step at a time, with timers and an ingredient
/// checklist. The arrow keys and the space bar work too.
class CookScreen extends StatefulWidget {
  const CookScreen({super.key, required this.recipe});

  final Recipe recipe;

  static Future<void> open(BuildContext context, Recipe recipe) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => CookScreen(recipe: recipe)));

  @override
  State<CookScreen> createState() => _CookScreenState();
}

class _CookScreenState extends State<CookScreen> {
  /// 0 is the ingredient checklist. The steps follow, then the finish page.
  int _page = 0;
  final _gathered = <int>{};

  /// Seconds left on each timer that has been started, by step.
  final _left = <int, int>{};
  final _running = <int>{};
  Timer? _tick;

  List<RecipeStep> get _steps => widget.recipe.method;
  int get _last => _steps.length + 1;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _go(int page) => setState(() => _page = page.clamp(0, _last));

  void _toggleTimer(int step) {
    setState(() {
      if (!_running.remove(step)) {
        if ((_left[step] ?? 0) == 0) _left[step] = _steps[step].seconds;
        _running.add(step);
      }
    });
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) => _countDown());
  }

  void _countDown() {
    if (_running.isEmpty) {
      _tick?.cancel();
      _tick = null;
      return;
    }
    setState(() {
      for (final step in _running.toList()) {
        _left[step] = _left[step]! - 1;
        if (_left[step] == 0) {
          _running.remove(step);
          SystemSound.play(SystemSoundType.alert);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Step ${step + 1} timer is done.'),
            duration: const Duration(seconds: 10),
          ));
        }
      }
    });
  }

  void _toggleCurrentTimer() {
    final step = _page - 1;
    if (step >= 0 && step < _steps.length && _steps[step].seconds > 0) {
      _toggleTimer(step);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _go(_page + 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _go(_page - 1),
        const SingleActivator(LogicalKeyboardKey.space): _toggleCurrentTimer,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: c.bg,
          appBar: AppBar(
            backgroundColor: c.bg,
            foregroundColor: c.ink,
            title: Text(widget.recipe.name,
                style: BBText.h3.copyWith(color: c.ink)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(
                value: _page / _last,
                color: c.brand,
                backgroundColor: c.divider,
                semanticsLabel: 'Progress through the recipe',
              ),
            ),
          ),
          body: Column(children: [
            for (final step in _running)
              if (step != _page - 1)
                TextButton(
                  onPressed: () => _go(step + 1),
                  child:
                      Text('Step ${step + 1} timer: ${_clock(_left[step]!)}'),
                ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _content(c),
                  ),
                ),
              ),
            ),
            _navigation(),
          ]),
        ),
      ),
    );
  }

  Widget _navigation() => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: SizedBox(
                height: 60,
                child: OutlinedButton(
                  onPressed: _page == 0 ? null : () => _go(_page - 1),
                  child: const Text('Back'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 60,
                child: FilledButton(
                  onPressed: _page == _last
                      ? () => Navigator.pop(context)
                      : () => _go(_page + 1),
                  child: Text(_page == 0
                      ? 'Start step 1'
                      : _page == _last
                          ? 'Close'
                          : _page == _steps.length
                              ? 'Finish'
                              : 'Next step'),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _content(BBColors c) {
    if (_page == 0) return _checklist(c);
    if (_page == _last) return _finish(c);
    final index = _page - 1;
    final step = _steps[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step ${index + 1} of ${_steps.length}',
            style: BBText.bodyStrong.copyWith(color: c.muted)),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(step.text,
              style: BBText.h1.copyWith(color: c.ink, height: 1.35)),
        ),
        if (step.seconds > 0) ...[
          const SizedBox(height: 32),
          _timer(c, index),
        ],
        const SizedBox(height: 40),
        Text('Arrow keys change steps. The space bar starts the timer.',
            style: BBText.caption.copyWith(color: c.muted)),
      ],
    );
  }

  Widget _timer(BBColors c, int step) {
    final running = _running.contains(step);
    final seconds = _left[step] ?? _steps[step].seconds;
    return GlassCard(
      child: Wrap(
        spacing: 24,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(_clock(seconds),
              style: BBText.display.copyWith(
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          FilledButton.icon(
            onPressed: () => _toggleTimer(step),
            icon: Icon(running ? Icons.pause_rounded : Icons.timer_outlined),
            label: Text(running
                ? 'Pause'
                : seconds == 0
                    ? 'Start again'
                    : 'Start timer'),
          ),
        ],
      ),
    );
  }

  Widget _checklist(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gather your ingredients',
              style: BBText.h1.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          for (final (i, item) in widget.recipe.items.indexed)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: c.brand,
              value: _gathered.contains(i),
              onChanged: (on) =>
                  setState(() => on! ? _gathered.add(i) : _gathered.remove(i)),
              title: Text(item.optional ? '${item.text} (optional)' : item.text,
                  style: BBText.body.copyWith(color: c.ink)),
            ),
          if (widget.recipe.equipmentLabels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('You also need: ${widget.recipe.equipmentLabels.join(', ')}',
                style: BBText.body.copyWith(color: c.muted)),
          ],
          if (widget.recipe.videoId != null) ...[
            const SizedBox(height: 24),
            RecipeVideo(widget.recipe),
          ],
        ],
      );

  Widget _finish(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ready to eat', style: BBText.h1.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          Text(
              'Refrigerate leftovers within 2 hours, and eat them within 3 to '
              '4 days.',
              style: BBText.body.copyWith(color: c.muted)),
          const SizedBox(height: 24),
          if (widget.recipe.estimatedCost != null)
            FilledButton.icon(
              onPressed: () =>
                  LogMealPanel.show(context, recipe: widget.recipe),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Log this meal'),
            ),
        ],
      );

  static String _clock(int seconds) => seconds >= 3600
      ? '${seconds ~/ 3600}:${_two(seconds % 3600 ~/ 60)}:${_two(seconds % 60)}'
      : '${seconds ~/ 60}:${_two(seconds % 60)}';

  static String _two(int n) => n.toString().padLeft(2, '0');
}
