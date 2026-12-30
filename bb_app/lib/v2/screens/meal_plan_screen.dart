import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../data/bb_state.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../planner/calendar_export.dart';
import '../planner/week_planner.dart';
import '../services/week_coach_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'meal_plan/coach_pane.dart';
import 'meal_plan/course_form.dart';
import 'meal_plan/day_card.dart';
import 'meal_plan/dining_pane.dart';
import 'meal_plan/import_schedule_sheet.dart';
import 'meal_plan/plan_preferences_row.dart';
import 'meal_plan/plan_summary_card.dart';

enum _Pane {
  schedule('Week'),
  dining('Dining dollars'),
  coach('Coach');

  const _Pane(this.label);
  final String label;
}

/// The week planner: the student's classes, with meals in the gaps. A short
/// gap gets a venue nearby, and a long one gets a recipe to cook at home.
class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  var _pane = _Pane.schedule;
  late int _expandedDay = context.read<BBAppState>().now().weekday - 1;

  String? _coachText;
  String? _coachPrompt;
  bool _coachIsAi = false;
  bool _coachLoading = false;

  final _coach = WeekCoachService();

  @override
  void dispose() {
    _coach.dispose();
    super.dispose();
  }

  Future<void> _importClasses(BBAppState state) async {
    final added = await ImportScheduleSheet.show(context);
    if (added == null || added.isEmpty) return;
    state.addClasses(added);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(added.length == 1
          ? '1 class meeting added.'
          : '${added.length} class meetings added.'),
      action: SnackBarAction(label: 'Undo', onPressed: state.undoClasses),
    ));
  }

  Future<void> _exportCalendar(BBAppState state) async {
    final ics = weekPlanToIcs(state.weekPlan,
        classes: state.classes, from: state.now());
    try {
      await XFile.fromData(
        utf8.encode(ics),
        mimeType: 'text/calendar',
        name: 'bargainbyte-week.ics',
      ).saveTo('bargainbyte-week.ics');
    } catch (e) {
      debugPrint('[MealPlan] export failed: $e');
      _notify('The calendar file was not saved. Check that your browser allows '
          'downloads.');
      return;
    }
    _notify('Calendar file saved. Open it to add your week.');
  }

  Future<void> _copyPlan(WeekPlan plan) async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: plan.toText()));
      message = 'Plan copied.';
    } catch (_) {
      message = 'The plan was not copied. Check your browser permissions.';
    }
    _notify(message);
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ---- AI ----

  /// Asks for advice when the Coach tab is open. The free AI plan allows few
  /// requests a day, so an unchanged plan is not sent again unless [force].
  Future<void> _loadCoach({bool force = false}) async {
    if (!mounted || _pane != _Pane.coach) return;
    final state = context.read<BBAppState>();
    final plan = state.weekPlan;
    final pacing = plan.diningPacing(state.diningBalance);
    final classes = state.classes
        .map((c) => '${c.label} day ${c.day + 1} ${c.timeLabel}')
        .join('; ');

    final prompt =
        'Dining-dollar fact, already calculated, do not contradict it: '
        '$pacing\n'
        'Classes this week (day 1 is Monday): $classes\n'
        'Meal plan:\n${plan.toText()}\n'
        'Goal: ${state.goal.label}. '
        'Weekly food budget: \$${state.weeklyBudget.toStringAsFixed(0)}, '
        'planned: \$${plan.totalCost.toStringAsFixed(2)}.\n'
        'Give 3 short bullets: 1 restating the dining-dollar fact, 1 on an '
        '"eat at" meal from the plan with its day and time (or a "cook" meal '
        'if there are none), 1 prep tip for a "cook" meal in the plan. '
        'Use only the facts above.';
    if (_coachLoading || (!force && prompt == _coachPrompt)) return;
    setState(() => _coachLoading = true);

    final fallback = _tips(plan, pacing);
    final text = await _coach.coach(prompt: prompt, fallback: fallback);
    if (!mounted) return;
    setState(() {
      _coachText = text;
      _coachIsAi = text != fallback;
      _coachPrompt = prompt;
      _coachLoading = false;
    });
  }

  /// Advice worked out from the plan, for when the AI is not available.
  static String _tips(WeekPlan plan, String pacing) {
    final cooked = plan.dormMeals.toList()
      ..sort((a, b) => a.cost.compareTo(b.cost));
    final dearest = plan.campusMeals.toList()
      ..sort((a, b) => b.cost.compareTo(a.cost));
    return [
      '• $pacing',
      if (cooked.firstOrNull case final meal?)
        '• The cheapest planned meal is ${meal.title}, at about '
            '\$${meal.cost.toStringAsFixed(2)}.',
      if (dearest.firstOrNull case final meal?)
        '• The most expensive is ${meal.title}, at about '
            '\$${meal.cost.toStringAsFixed(2)}. Cook that meal to save the most.',
    ].join('\n');
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final plan = state.weekPlan;

    return Scaffold(
      backgroundColor: BBColors.of(context).bg,
      body: SafeArea(
        child: PageList(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader(
                'Meal plan', 'Meals that fit between your classes.'),
            if (state.exampleSchedule) ...[
              _exampleNote(state),
              const SizedBox(height: 16),
            ],
            PlanSummaryCard(
              plan: plan,
              diningBalance: state.diningBalance,
              weeklyBudget: state.weeklyBudget,
            ),
            const SizedBox(height: 16),
            SegmentedSelector<_Pane>(
              options: _Pane.values,
              selected: _pane,
              labelBuilder: (p) => p.label,
              onChanged: (p) {
                setState(() => _pane = p);
                _loadCoach();
              },
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: BBTokens.med,
              child: KeyedSubtree(
                key: ValueKey(_pane),
                child: switch (_pane) {
                  _Pane.schedule => _schedulePane(state, plan),
                  _Pane.dining => DiningPane(plan: plan),
                  _Pane.coach => CoachPane(
                      text: _coachText,
                      isAi: _coachIsAi,
                      onRefresh:
                          _coachLoading ? null : () => _loadCoach(force: true),
                    ),
                },
              ),
            ),
            const SizedBox(height: 20),
            Wrap(spacing: 10, runSpacing: 10, children: [
              if (kIsWeb)
                OutlinedButton.icon(
                  onPressed: () => _exportCalendar(state),
                  icon: const Icon(Icons.calendar_month_outlined, size: 20),
                  label: const Text('Export to calendar'),
                ),
              OutlinedButton.icon(
                onPressed: () => _copyPlan(plan),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy the plan'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  /// A recipe the student chose that the plan can no longer use.
  Widget _unplaced(BBAppState state, MealPick pick) {
    final c = BBColors.of(context);
    final recipe = SampleRecipes.byId(pick.recipeId);
    final when = '${WeekPlan.longDayNames[pick.day]}, '
        '${pick.meal.toLowerCase()}';
    final conflict = recipe == null ? null : state.rules.conflict(recipe);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        borderColor: c.warn,
        child: Row(children: [
          Expanded(
            child: Text(
              recipe == null
                  ? 'The recipe you chose for $when no longer exists.'
                  : '${recipe.name} was left out of $when. '
                      '${conflict ?? 'Your classes leave too little time'}.',
              style: BBText.body.copyWith(color: c.ink),
            ),
          ),
          TextButton(
            onPressed: () => state.removePick(pick.day, pick.meal),
            child: const Text('Remove'),
          ),
        ]),
      ),
    );
  }

  Widget _exampleNote(BBAppState state) {
    final c = BBColors.of(context);
    return GlassCard(
      borderColor: c.warn,
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const DataTag(DataKind.demo),
          Text('These classes are an example. Replace them with yours.',
              style: BBText.body.copyWith(color: c.ink)),
          TextButton(
            onPressed: state.clearClasses,
            child: const Text('Clear the example'),
          ),
        ],
      ),
    );
  }

  Widget _schedulePane(BBAppState state, WeekPlan plan) {
    final c = BBColors.of(context);
    final next = state.nextClass;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PlanPreferencesRow(),
        const SizedBox(height: 20),
        if (next != null) ...[
          Text(
            'Next class: ${next.block.label}, '
            '${WeekPlan.dayNames[next.block.day]} at '
            '${formatMinute(next.block.start)}, ${next.block.placeLabel}',
            style: BBText.body.copyWith(color: c.muted),
          ),
          const SizedBox(height: 12),
        ],
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(
            onPressed: () => CourseForm.show(context),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add class'),
          ),
          if (AppConfig.hasAiProxy)
            OutlinedButton.icon(
              onPressed: () => _importClasses(state),
              icon: const Icon(Icons.photo_camera_outlined, size: 20),
              label: const Text('Import from a photo'),
            ),
          if (state.canUndoClasses)
            TextButton.icon(
              onPressed: state.undoClasses,
              icon: const Icon(Icons.undo_rounded, size: 20),
              label: const Text('Undo last change'),
            ),
        ]),
        const SizedBox(height: 12),
        for (final pick in plan.unplaced) _unplaced(state, pick),
        for (var day = 0; day < 7; day++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DayCard(
              day: day,
              expanded: _expandedDay == day,
              onTap: () =>
                  setState(() => _expandedDay = _expandedDay == day ? -1 : day),
              classes: state.classes.where((b) => b.day == day).toList(),
              slots: plan.days[day],
              onEditClass: (b) => CourseForm.show(context, edit: b),
              onRemoveClass: (b) => CourseForm.confirmRemove(context, b),
            ),
          ),
      ],
    );
  }
}
