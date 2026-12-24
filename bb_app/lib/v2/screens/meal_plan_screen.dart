import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../services/groq_service.dart';
import '../data/bb_state.dart';
import '../data/models.dart';
import '../planner/week_planner.dart';
import '../services/week_coach_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'meal_plan/add_class_sheet.dart';
import 'meal_plan/coach_pane.dart';
import 'meal_plan/day_card.dart';
import 'meal_plan/dining_pane.dart';
import 'meal_plan/plan_preferences_row.dart';
import 'meal_plan/plan_summary_card.dart';

/// CSUN Week Planner.
///
/// Built around a CSUN student's actual life: they put in their class
/// schedule, the planner finds the meal-sized gaps between classes and slots
/// in either an on-campus venue (if the gap is short and they're near the
/// USU/Sierra) or a dorm-cooked recipe (if the gap is long enough to cook).
///
/// Tracks both cash spend and Matador / dining-dollars balance, and uses
/// Cohere for weekly coaching + Groq for one-line "next meal" tips.
class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  int _activePane = 0; // 0 schedule, 1 dining $, 2 coach
  int _expandedDay = 0;

  String? _coachText;
  String? _quickTip;
  bool _coachIsAi = false;
  bool _tipIsAi = false;
  bool _coachLoading = false;

  final _coach = WeekCoachService();
  final _groq = GroqService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAi());
  }

  @override
  void dispose() {
    _coach.dispose();
    _groq.dispose();
    super.dispose();
  }

  WeekPlan _planFor(BBAppState state) => WeekPlanner(
        classes: state.classes,
        goal: state.goal,
        preferDorm: state.preferDormCooking,
      ).plan();

  Future<void> _addClass(BBAppState state) async {
    final added = await AddClassSheet.show(context);
    if (added == null) return;
    state.addClass(added);
    await _refreshAi();
  }

  // ---- AI ----

  Future<void> _refreshAi() async {
    if (!mounted) return;
    final state = context.read<BBAppState>();
    final plan = _planFor(state);
    final pacing = plan.diningPacing(state.diningBalance);
    final classes = state.classes
        .map((c) =>
            '${c.label} day ${c.day + 1} ${c.startHour}:00-${c.endHour}:00')
        .join('; ');

    setState(() => _coachLoading = true);

    final coachFallback = '• $pacing\n'
        '• Long gap between classes? Cooking in your dorm usually costs less than eating at the USU.\n'
        '• Prep two recipes Sunday so post-class you just heat and eat.';
    const tipFallback =
        'Under 45 min between classes? Pick a grab-and-go spot at the USU.';

    final coachF = _coach.coach(
      prompt: 'Dining-dollar fact, already calculated, do not contradict it: '
          '$pacing\n'
          'Classes this week (day 1 is Monday, 24-hour times): $classes\n'
          'Meal plan:\n${plan.toText()}\n'
          'Goal: ${state.goal.label}. '
          'Daily cash budget: \$${state.budget.amount.toStringAsFixed(0)}.\n'
          'Give 3 short bullets: 1 restating the dining-dollar fact, 1 on an '
          '"eat at" meal from the plan with its day and time (or a "cook" '
          'meal if there are none), 1 prep tip for a "cook" meal in the plan. '
          'Use only the facts above.',
      fallback: coachFallback,
    );
    final tipF = _groq.shortHint(
      prompt: 'In one sentence: a tactical CSUN tip for a student whose next '
          'meal is in a class gap, choosing between dorm cooking and the USU.',
      fallback: tipFallback,
      maxSentences: 1,
    );

    final results = await Future.wait([coachF, tipF]);
    if (!mounted) return;
    setState(() {
      _coachText = results[0];
      _quickTip = results[1];
      _coachIsAi = results[0] != coachFallback;
      _tipIsAi = results[1] != tipFallback;
      _coachLoading = false;
    });
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final plan = _planFor(state);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _header(c, state),
            const SizedBox(height: 16),
            PlanSummaryCard(plan: plan, diningBalance: state.diningBalance)
                .animate()
                .fadeIn(duration: 240.ms)
                .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
            const SizedBox(height: 14),
            _quickTipChip(c),
            const SizedBox(height: 18),
            _segmented(c),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(_activePane),
                child: switch (_activePane) {
                  1 => DiningPane(plan: plan),
                  2 => CoachPane(
                      text: _coachText,
                      isAi: _coachIsAi,
                      onRefresh: _coachLoading ? null : _refreshAi,
                    ),
                  _ => _schedulePane(c, state, plan),
                },
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Copy this week\'s plan',
              icon: Icons.copy_rounded,
              onPressed: () => _copyPlan(plan),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyPlan(WeekPlan plan) async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: plan.toText()));
      message = 'Plan copied. Paste it into your notes or calendar.';
    } catch (_) {
      message = 'Could not copy the plan.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _header(BBColors c, BBAppState state) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CSUN Week Planner',
                  style: BBText.h1.copyWith(color: c.ink)),
              const SizedBox(height: 4),
              Text(
                '${state.classes.length} classes · meals slotted around your schedule',
                style: BBText.body.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Refresh AI',
          onPressed: _coachLoading ? null : _refreshAi,
          icon: _coachLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child:
                      CircularProgressIndicator(strokeWidth: 2, color: c.brand),
                )
              : Icon(Icons.refresh_rounded, color: c.brand),
        ),
      ],
    );
  }

  Widget _quickTipChip(BBColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.divider),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: c.brand,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(_tipIsAi ? 'AI tip' : 'Tip',
              style: BBText.caption.copyWith(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(_quickTip ?? 'Loading next-meal tip…',
              style: BBText.caption.copyWith(color: c.ink),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }

  Widget _segmented(BBColors c) {
    final tabs = const ['Schedule', 'Dining \$', 'Coach'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.divider),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _activePane == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _activePane = i),
              child: AnimatedContainer(
                duration: BBTokens.fast,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active ? c.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(tabs[i],
                    style: BBText.caption.copyWith(
                        color: active
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? Colors.black
                                : Colors.white)
                            : c.ink,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ---------- Pane 0: Schedule ----------

  Widget _schedulePane(BBColors c, BBAppState state, WeekPlan plan) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PlanPreferencesRow(),
        const SizedBox(height: 14),
        Row(children: [
          Text('Day-by-day', style: BBText.h3.copyWith(color: c.ink)),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _addClass(state),
            icon: Icon(Icons.add_rounded, size: 16, color: c.brand),
            label: Text('Add class',
                style: BBText.caption
                    .copyWith(color: c.brand, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 6),
        for (var d = 0; d < 7; d++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DayCard(
              dayLabel: WeekPlan.dayNames[d],
              expanded: _expandedDay == d,
              onTap: () =>
                  setState(() => _expandedDay = _expandedDay == d ? -1 : d),
              classes: state.classes.where((cl) => cl.day == d).toList(),
              slots: plan.days[d],
              onRemoveClass: state.removeClass,
            )
                .animate(delay: (35 * d).ms)
                .fadeIn(duration: 220.ms)
                .slideX(begin: -0.04, end: 0),
          ),
      ],
    );
  }
}
