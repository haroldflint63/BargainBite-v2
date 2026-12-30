import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../cooking/cook_command.dart';
import '../../cooking/cook_device.dart';
import '../../cooking/cook_timers.dart';
import '../../data/amounts.dart';
import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../data/recipe_search.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/page_region.dart';
import '../ask/ask_recipe_panel.dart';
import 'log_meal_panel.dart';
import 'recipe_card.dart';
import 'recipe_video.dart';

/// Watch and cook: the video beside one large step at a time, with timers and
/// an ingredient checklist. Works by touch, keyboard and voice.
class CookScreen extends StatefulWidget {
  const CookScreen(this.recipe, {super.key, this.device});

  final Recipe recipe;

  /// Replaced in tests.
  final CookDevice? device;

  @override
  State<CookScreen> createState() => _CookScreenState();
}

class _CookScreenState extends State<CookScreen> {
  static const _textSizes = [1.0, 1.3, 1.6];

  late final CookDevice _device = widget.device ?? CookDevice();
  late final _timers = CookTimers(ring: _device.ring, onDone: _timerDone);
  final _focus = FocusNode(skipTraversal: true);
  final _pages = PageController();

  /// 0 is the ingredient checklist. The steps follow, then the finish page.
  int _page = 0;

  /// The page that is sliding in. Counting from here lets a quick second press
  /// go two steps.
  int? _next;
  final _gathered = <int>{};

  int _textSize = 0;
  bool _showVideo = true;
  bool _reading = false;
  bool _listening = false;

  Recipe get recipe => widget.recipe;
  List<RecipeStep> get _steps => recipe.method;
  int get _last => _steps.length + 1;

  /// The step on screen, or null on the first and the last page.
  int? get _step => _page == 0 || _page == _last ? null : _page - 1;

  late final int? _servings = context.read<AppNav>().servings;
  double get _factor => recipe.servings == null || _servings == null
      ? 1
      : _servings / recipe.servings!;

  @override
  void initState() {
    super.initState();
    _device.keepScreenOn();
  }

  @override
  void dispose() {
    _timers.dispose();
    _device.dispose();
    _focus.dispose();
    _pages.dispose();
    super.dispose();
  }

  // ---- Moving through the steps ----

  Future<void> _go(int page) async {
    final target = page.clamp(0, _last);
    if (target == (_next ?? _page)) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      return _pages.jumpToPage(target);
    }
    _next = target;
    await _pages.animateToPage(target,
        duration: BBTokens.med, curve: Curves.easeOutCubic);
    if (_next == target) _next = null;
  }

  Future<void> _move(int steps) => _go((_next ?? _page) + steps);

  /// Follows a button. Browsers leave the focus on a clicked button, where the
  /// space bar would press it again instead of starting the timer. Someone who
  /// pressed it with a key keeps their place.
  void _press(int steps) {
    if (HardwareKeyboard.instance.logicalKeysPressed.isEmpty) {
      _focus.requestFocus();
    }
    _move(steps);
  }

  void _arrived(int page) {
    setState(() => _page = page);
    if (_reading) _device.speak(_spoken);
  }

  String get _spoken => switch (_step) {
        final step? => 'Step ${step + 1}. ${_steps[step].text}',
        null => _page == 0
            ? 'Gather your ingredients. Say next to start.'
            : 'Ready to eat.',
      };

  // ---- Timers ----

  static Duration _length(RecipeStep step) => Duration(seconds: step.seconds);

  void _toggleTimer(int step) => _timers.isRunning(step)
      ? _timers.pause(step)
      : _timers.start(step, _length(_steps[step]));

  void _timerDone(int step) {
    if (!mounted) return;
    if (_reading) _device.speak('The timer for step ${step + 1} is done.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Step ${step + 1} timer is done.'),
      duration: const Duration(seconds: 10),
      action:
          SnackBarAction(label: 'Go to step', onPressed: () => _go(step + 1)),
    ));
  }

  // ---- Keyboard and voice ----

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final step = _step;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
        _move(1);
      case LogicalKeyboardKey.arrowLeft:
        _move(-1);
      // On a button, the space bar presses that button.
      case LogicalKeyboardKey.space
          when node.hasPrimaryFocus && step != null && _steps[step].seconds > 0:
        _toggleTimer(step);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _onWords(String words) {
    final step = _step;
    switch (commandIn(words)) {
      case CookCommand.next:
        _move(1);
      case CookCommand.back:
        _move(-1);
      case CookCommand.repeat:
        _device.speak(_spoken);
      case CookCommand.startTimer when step != null:
        if (_steps[step].seconds > 0) {
          _timers.start(step, _length(_steps[step]));
        }
      case CookCommand.stopTimer when step != null:
        _timers.pause(step);
      default:
    }
  }

  Future<void> _setUpHandsFree() async {
    if (_reading || _listening) {
      _device.stopListening();
      return setState(() => _reading = _listening = false);
    }
    final listen = await showPanel<bool>(
        context, (_) => _HandsFreePanel(canListen: _device.canListen));
    if (listen == null || !mounted) return;
    setState(() {
      _reading = true;
      _listening = listen;
    });
    if (listen) {
      _device.listen(
        onWords: _onWords,
        onRefused: () {
          if (!mounted) return;
          setState(() => _listening = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Allow the microphone in your browser to use voice '
                'commands. Steps are still read aloud.'),
          ));
        },
      );
    }
    _device.speak(_spoken);
  }

  // ---- Page ----

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final size = MediaQuery.sizeOf(context);
    final hasVideo = recipe.videoId != null && _showVideo;
    final beside = hasVideo && BBBreakpoints.isWide(context);
    final steps = Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pages,
          onPageChanged: _arrived,
          itemCount: _last + 1,
          itemBuilder: (context, page) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SizedBox(
                  width: double.infinity,
                  child: page == 0
                      ? _firstPage(c)
                      : page == _last
                          ? _finish(c)
                          : _stepPage(c, page - 1),
                ),
              ),
            ),
          ),
        ),
      ),
      _navigation(),
    ]);

    return PageRegion(
      title: 'Cook ${recipe.name}',
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        includeSemantics: false,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: c.bg,
          appBar: _bar(c),
          body: Column(children: [
            if (_listening) const _ListeningNote(),
            ListenableBuilder(
              listenable: _timers,
              builder: (context, _) => Wrap(children: [
                for (final step in _timers.running)
                  if (step != _step)
                    TextButton.icon(
                      onPressed: () => _go(step + 1),
                      icon: const Icon(Icons.timer_outlined, size: 18),
                      label: Text(
                          'Step ${step + 1}: ${_clock(_timers.left(step)!)}'),
                    ),
              ]),
            ),
            Expanded(
              child: beside
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Expanded(
                            flex: 3,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(24, 24, 0, 24),
                              child: RecipeVideo(recipe),
                            ),
                          ),
                          Expanded(flex: 2, child: steps),
                        ])
                  : Column(children: [
                      if (hasVideo)
                        ConstrainedBox(
                          constraints:
                              BoxConstraints(maxHeight: size.height * 0.34),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: VideoPlayer(recipe),
                          ),
                        ),
                      Expanded(child: steps),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }

  AppBar _bar(BBColors c) => AppBar(
        excludeHeaderSemantics: true, // It has a heading already.
        // The buttons leave no room for the name on a phone. It is on the
        // first page there.
        title: Heading(BBBreakpoints.isWide(context) ? recipe.name : 'Cooking',
            level: 1, style: BBText.h3),
        actions: [
          if (recipe.videoId != null)
            IconButton(
              tooltip: _showVideo ? 'Hide the video' : 'Show the video',
              icon: Icon(_showVideo
                  ? Icons.videocam_outlined
                  : Icons.videocam_off_outlined),
              onPressed: () => setState(() => _showVideo = !_showVideo),
            ),
          IconButton(
            tooltip: 'Change the text size',
            icon: const Icon(Icons.format_size_rounded),
            onPressed: () =>
                setState(() => _textSize = (_textSize + 1) % _textSizes.length),
          ),
          if (_device.canSpeak)
            IconButton(
              tooltip: _reading ? 'Turn off hands-free' : 'Hands-free',
              isSelected: _reading,
              icon: const Icon(Icons.record_voice_over_outlined),
              selectedIcon: Icon(Icons.voice_over_off_outlined, color: c.link),
              onPressed: _setUpHandsFree,
            ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: _page / _last,
            color: c.brand,
            backgroundColor: c.divider,
            semanticsLabel: 'Progress through the recipe',
          ),
        ),
      );

  Widget _navigation() {
    final back = SizedBox(
      height: 60,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: _page == 0 ? null : () => _press(-1),
        child: const Text('Previous'),
      ),
    );
    final next = SizedBox(
      height: 60,
      child: FilledButton(
        onPressed:
            _page == _last ? () => Navigator.pop(context) : () => _press(1),
        child: Text(_page == 0
            ? 'Start step 1'
            : _page == _last
                ? 'Close'
                : _page == _steps.length
                    ? 'Finish'
                    : 'Next step'),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BBBreakpoints.isLargeText(context)
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [next, back])
            : Row(spacing: 12, children: [
                Expanded(child: back),
                Expanded(flex: 2, child: next),
              ]),
      ),
    );
  }

  Widget _firstPage(BBColors c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!BBBreakpoints.isWide(context)) ...[
            Text(recipe.name,
                style: BBText.bodyStrong.copyWith(color: c.muted)),
            const SizedBox(height: 4),
          ],
          const Heading('Gather your ingredients', style: BBText.h1),
          if (_servings case final n?) ...[
            const SizedBox(height: 4),
            Text(
                'For $n ${n == 1 ? 'serving' : 'servings'}.'
                '${_factor == 1 ? '' : ' The steps and times are for '
                    '${recipe.servings}.'}',
                style: BBText.body.copyWith(color: c.muted)),
          ],
          const SizedBox(height: 12),
          _checklist(c),
          if (recipe.equipmentLabels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('You also need: ${recipe.equipmentLabels.join(', ')}',
                style: BBText.body.copyWith(color: c.muted)),
          ],
        ],
      );

  Widget _checklist(BBColors c) => Column(children: [
        for (final (i, item) in recipe.items.indexed)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: c.brand,
            value: _gathered.contains(i),
            onChanged: (on) =>
                setState(() => on! ? _gathered.add(i) : _gathered.remove(i)),
            title: Text(
              '${scaleAmount(item.text, _factor)}'
              '${item.optional ? ' (optional)' : ''}',
              style: BBText.body.copyWith(color: c.ink),
              textScaler: _scaler,
            ),
          ),
      ]);

  Widget _stepPage(BBColors c, int index) {
    final step = _steps[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step ${index + 1} of ${_steps.length}',
            style: BBText.bodyStrong.copyWith(color: c.muted)),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            step.text,
            style: BBText.h2.copyWith(color: c.ink, height: 1.4),
            textScaler: _scaler,
          ),
        ),
        if (step.seconds > 0) ...[
          const SizedBox(height: 24),
          ListenableBuilder(
            listenable: _timers,
            builder: (context, _) => _timer(c, index),
          ),
        ],
        const SizedBox(height: 24),
        GlassCard(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            shape: const Border(),
            title: Text('Ingredients',
                style: BBText.bodyStrong.copyWith(color: c.ink)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            children: [_checklist(c)],
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => AskRecipePanel.show(context, recipe, step: index),
          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
          label: const Text('Ask the AI chef'),
        ),
        if (BBBreakpoints.isWide(context))
          Text(
              'Arrow keys change steps.'
              '${step.seconds > 0 ? ' The space bar starts the timer.' : ''}',
              style: BBText.caption.copyWith(color: c.muted)),
      ],
    );
  }

  Widget _timer(BBColors c, int step) {
    final running = _timers.isRunning(step);
    final left = _timers.left(step) ?? _length(_steps[step]);
    return GlassCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            label: 'Time left',
            child: Text(_clock(left),
                style: BBText.display.copyWith(
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => _toggleTimer(step),
              icon: Icon(running ? Icons.pause_rounded : Icons.timer_outlined),
              label: Text(running
                  ? 'Pause'
                  : left == Duration.zero
                      ? 'Start again'
                      : _timers.left(step) == null
                          ? 'Start timer'
                          : 'Continue'),
            ),
          ),
          if (running)
            TextButton(
              onPressed: () => _timers.extend(step, const Duration(minutes: 1)),
              child: const Text('Add 1 minute'),
            ),
        ],
      ),
    );
  }

  Widget _finish(BBColors c) {
    final related = relatedRecipes(recipe, context.read<BBAppState>().rules);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('Ready to eat', style: BBText.h1),
        const SizedBox(height: 12),
        Text(
            'Refrigerate leftovers within 2 hours, and eat them within 3 to '
            '4 days.',
            style: BBText.body.copyWith(color: c.muted)),
        const SizedBox(height: 24),
        if (recipe.estimatedCost != null)
          FilledButton.icon(
            onPressed: () => LogMealPanel.show(context, recipe: recipe),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Log this meal'),
          ),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 32),
          const Heading('Cook next'),
          const SizedBox(height: 12),
          RecipeGrid(related, minColumnWidth: 220),
        ],
      ],
    );
  }

  /// Larger than the size set in the browser, never smaller.
  TextScaler get _scaler => TextScaler.linear(
      MediaQuery.textScalerOf(context).scale(1) * _textSizes[_textSize]);

  /// Rounds up, so that a timer shows 0:01 until it is done.
  static String _clock(Duration left) {
    final seconds = (left.inMilliseconds / 1000).ceil();
    String two(int n) => n.toString().padLeft(2, '0');
    return seconds >= 3600
        ? '${seconds ~/ 3600}:${two(seconds % 3600 ~/ 60)}:${two(seconds % 60)}'
        : '${seconds ~/ 60}:${two(seconds % 60)}';
  }
}

class _ListeningNote extends StatelessWidget {
  const _ListeningNote();

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Row(children: [
        Icon(Icons.mic_rounded, size: 18, color: c.link),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Listening. Say next, back, repeat, start timer or stop timer.',
            style: BBText.caption.copyWith(color: c.ink),
          ),
        ),
      ]),
    );
  }
}

/// Explains hands-free cooking before the microphone goes on. Closes with true
/// to listen, and with false to only read aloud.
class _HandsFreePanel extends StatelessWidget {
  const _HandsFreePanel({required this.canListen});

  final bool canListen;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return PanelBody(title: 'Cook hands-free', children: [
      const SizedBox(height: 8),
      Text(
        canListen
            ? 'Each step is read aloud. You can say next, back, repeat, '
                'start timer or stop timer.'
            : 'Each step is read aloud. This browser has no voice '
                'commands. Chrome, Edge and Safari do.',
        style: BBText.body.copyWith(color: c.ink),
      ),
      if (canListen) ...[
        const SizedBox(height: 8),
        Text(
          'Your browser turns speech into words, and may send the sound '
          'to its maker to do so. BargainByte does not record or keep '
          'it. The microphone goes off when you leave this page.',
          style: BBText.body.copyWith(color: c.muted),
        ),
      ],
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        if (canListen)
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Read aloud and listen'),
          ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Only read aloud'),
        ),
      ]),
    ]);
  }
}
