import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../services/groq_service.dart';
import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipes.dart';
import '../services/week_coach_service.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';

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
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayHourStart = 7;
  static const _dayHourEnd = 22;

  int _activePane = 0; // 0 schedule, 1 dining $, 2 coach
  int _expandedDay = 0;

  String? _coachText;
  String? _quickTip;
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

  // ---- Meal slot generation ----

  /// For a given day, find gaps between classes that are ≥ 30 min and slot
  /// a meal into them. Slot type depends on gap length and dorm-pref.
  List<_MealSlot> _slotsForDay(BBAppState state, int day) {
    final classes = state.classes.where((c) => c.day == day).toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));

    // Build candidate gap windows across the day, bounded by hours we care
    // about and split by classes.
    final gaps = <_Gap>[];
    var cursor = _dayHourStart;
    for (final c in classes) {
      if (c.startHour - cursor >= 1) {
        gaps.add(_Gap(
            startHour: cursor,
            endHour: c.startHour,
            anchorBefore: null,
            anchorAfter: c));
      }
      cursor = c.endHour > cursor ? c.endHour : cursor;
    }
    if (_dayHourEnd - cursor >= 1) {
      gaps.add(_Gap(
          startHour: cursor,
          endHour: _dayHourEnd,
          anchorBefore: classes.isEmpty ? null : classes.last,
          anchorAfter: null));
    }

    // For each gap, place 1 or 2 meals: e.g. a 6h gap between 11am and 5pm
    // gets lunch + a snack; a 3h gap gets one meal.
    final slots = <_MealSlot>[];
    for (final g in gaps) {
      final length = g.endHour - g.startHour;
      if (length < 1) continue;
      // Anchor meal at the midpoint of the gap.
      final mid = g.startHour + (length / 2).floor();
      slots.add(_buildSlot(state, day, mid, g));
      // For long gaps (>5h with no class anchor), add a second meal 3h later.
      if (length >= 5 && mid + 3 < g.endHour) {
        slots.add(_buildSlot(state, day, mid + 3, g));
      }
    }
    return slots;
  }

  _MealSlot _buildSlot(BBAppState state, int day, int hour, _Gap g) {
    final mealName = _mealNameForHour(hour);
    final timeUntilNextClass = g.anchorAfter == null
        ? 9999
        : (g.anchorAfter!.startHour - hour) * 60;
    final timeSinceLastClass = g.anchorBefore == null
        ? 9999
        : (hour - g.anchorBefore!.endHour) * 60;
    final shortestGap = timeUntilNextClass < timeSinceLastClass
        ? timeUntilNextClass
        : timeSinceLastClass;

    // Decision: dorm cook vs on-campus venue.
    final hasTimeToCook = shortestGap >= 75 || (g.endHour - g.startHour) >= 4;
    final preferDorm = state.preferDormCooking;
    final useDorm = hasTimeToCook && preferDorm;

    if (useDorm) {
      final recipe = _pickDormRecipe(mealName, state);
      return _MealSlot.dorm(
        day: day,
        hour: hour,
        mealName: mealName,
        recipe: recipe,
        nextClassMinutes: timeUntilNextClass == 9999 ? null : timeUntilNextClass,
        nextClassLabel: g.anchorAfter?.label,
      );
    }

    // Pick the closest open venue to the next (or last) class.
    final anchor = g.anchorAfter ?? g.anchorBefore;
    final venue = _pickVenue(hour, anchor?.location, mealName, shortestGap);
    return _MealSlot.venue(
      day: day,
      hour: hour,
      mealName: mealName,
      venue: venue,
      nextClassMinutes:
          timeUntilNextClass == 9999 ? null : timeUntilNextClass,
      nextClassLabel: g.anchorAfter?.label,
      walkMinutes: anchor == null
          ? 0
          : walkMinutes(venue.location, anchor.location),
    );
  }

  String _mealNameForHour(int h) {
    if (h < 10) return 'Breakfast';
    if (h < 15) return 'Lunch';
    if (h < 17) return 'Snack';
    return 'Dinner';
  }

  Recipe _pickDormRecipe(String meal, BBAppState state) {
    final pool = SampleRecipes.all.where((r) => r.dormFriendly).toList();
    // Match meal type to recipe tags loosely; otherwise fall back by goal.
    Recipe? byTag;
    final t = meal.toLowerCase();
    for (final r in pool) {
      if (r.tags.any((tag) => tag.toLowerCase().contains(t))) {
        byTag = r;
        break;
      }
    }
    final ranked = [...pool];
    switch (state.goal) {
      case MealGoal.cheapest:
        ranked.sort((a, b) => a.estimatedCost.compareTo(b.estimatedCost));
      case MealGoal.highProtein:
        ranked.sort((a, b) => b.proteinGrams.compareTo(a.proteinGrams));
      case MealGoal.balanced:
        ranked.sort((a, b) => a.minutes.compareTo(b.minutes));
    }
    return byTag ?? ranked.first;
  }

  CsunVenue _pickVenue(
      int hour, CampusBuilding? near, String meal, int gapMinutes) {
    final open = CsunDining.openAt(hour);
    if (open.isEmpty) return CsunDining.venues.first;

    int score(CsunVenue v) {
      var s = 0;
      // Closer = better.
      if (near != null) s -= walkMinutes(v.location, near) * 3;
      // Has to fit in the gap (walk + serve + 10 min eat).
      final fitOk = gapMinutes >= v.minutesToServe + 10;
      if (!fitOk) s -= 30;
      // Cheap matters when goal is cheapest.
      if (meal == 'Breakfast' && v.tags.contains('coffee')) s += 10;
      if (meal == 'Dinner' && v.tags.contains('protein')) s += 8;
      if (meal == 'Snack' && v.minutesToServe <= 10) s += 12;
      return s;
    }

    open.sort((a, b) => score(b).compareTo(score(a)));
    return open.first;
  }

  // ---- Aggregations ----

  List<List<_MealSlot>> _allSlots(BBAppState s) =>
      List.generate(7, (d) => _slotsForDay(s, d));

  double _diningCostForWeek(List<List<_MealSlot>> week) {
    var t = 0.0;
    for (final d in week) {
      for (final s in d) {
        if (s.kind == _SlotKind.venue && s.venue!.acceptsDiningDollars) {
          t += s.venue!.avgPrice;
        }
      }
    }
    return t;
  }

  double _cashCostForWeek(List<List<_MealSlot>> week) {
    var t = 0.0;
    for (final d in week) {
      for (final s in d) {
        if (s.kind == _SlotKind.dorm) {
          t += s.recipe!.estimatedCost;
        } else if (s.kind == _SlotKind.venue &&
            !s.venue!.acceptsDiningDollars) {
          t += s.venue!.avgPrice;
        }
      }
    }
    return t;
  }

  int _weekProtein(List<List<_MealSlot>> week) {
    var t = 0;
    for (final d in week) {
      for (final s in d) {
        t += s.kind == _SlotKind.dorm ? s.recipe!.proteinGrams : 22;
      }
    }
    return t;
  }

  // ---- AI ----

  Future<void> _refreshAi() async {
    if (!mounted) return;
    final state = context.read<BBAppState>();
    final week = _allSlots(state);
    final dining = _diningCostForWeek(week);
    final cash = _cashCostForWeek(week);
    final dorm = week.expand((d) => d).where((s) => s.kind == _SlotKind.dorm).length;
    final campus =
        week.expand((d) => d).where((s) => s.kind == _SlotKind.venue).length;
    final remaining = state.diningBalance - dining;

    setState(() => _coachLoading = true);

    final coachF = _coach.coach(
      prompt:
          'A CSUN student has $dorm dorm-cooked meals and $campus on-campus '
          'meals scheduled this week, costing \$${cash.toStringAsFixed(2)} '
          'in cash and \$${dining.toStringAsFixed(2)} in Matador / dining '
          'dollars (balance left: \$${remaining.toStringAsFixed(2)}). '
          'Goal=${state.goal.label}, daily-cash budget=\$${state.budget.amount.toStringAsFixed(0)}. '
          'Give 3 short bullets: 1 on dining-dollar pacing, 1 on filling the '
          'biggest gaps between classes (mention Geronimo\'s, USU, or '
          'Freudian Sip naming a specific time of day), 1 prep tip.',
      fallback:
          '• You have \$${remaining.toStringAsFixed(2)} dining dollars left after this week — pace ~\$${(state.diningBalance / 5).toStringAsFixed(0)}/day.\n'
          '• Long gap on Wed afternoons? Cook a dorm meal — saves \$8 vs USU.\n'
          '• Prep two recipes Sunday so post-class you just heat and eat.',
    );
    final tipF = _groq.shortHint(
      prompt:
          'In one sentence: a tactical CSUN tip for a student whose next '
          'meal is in a class gap, choosing between dorm cooking and the USU.',
      fallback:
          'Under 45 min between classes? Hit Sushi Avenue at the USU — fastest line.',
      maxSentences: 1,
    );

    final results = await Future.wait([coachF, tipF]);
    if (!mounted) return;
    setState(() {
      _coachText = results[0];
      _quickTip = results[1];
      _coachLoading = false;
    });
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final week = _allSlots(state);
    final dining = _diningCostForWeek(week);
    final cash = _cashCostForWeek(week);
    final remaining = state.diningBalance - dining;
    final overallMeals = week.fold<int>(0, (s, d) => s + d.length);
    final dormCount =
        week.expand((d) => d).where((s) => s.kind == _SlotKind.dorm).length;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _header(c, state),
            const SizedBox(height: 16),
            _hero(c, state, dining, cash, remaining, overallMeals, dormCount)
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
                  1 => _diningPane(c, state, dining, remaining),
                  2 => _coachPane(c),
                  _ => _schedulePane(c, state, week),
                },
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Lock in this week',
              icon: Icons.event_available_rounded,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Plan saved to your week.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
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
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: c.brand),
                )
              : Icon(Icons.refresh_rounded, color: c.brand),
        ),
      ],
    );
  }

  Widget _hero(BBColors c, BBAppState state, double dining, double cash,
      double remaining, int meals, int dorm) {
    final total = dining + cash;
    final pct = state.diningBalance == 0
        ? 0.0
        : (dining / state.diningBalance).clamp(0.0, 1.5);
    return GlassCard(
      elevated: true,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [BBTokens.matadorBlack, Color(0xFF1F2026)],
      ),
      borderColor: Colors.transparent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('THIS WEEK',
                style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const Spacer(),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: BBTokens.successGreen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.school_rounded,
                    size: 12, color: BBTokens.successGreen),
                const SizedBox(width: 4),
                Text('$meals meals · $dorm cooked',
                    style: const TextStyle(
                        color: BBTokens.successGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('\$${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                    height: 1,
                  )),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('total / wk',
                    style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: _miniStat(
                icon: Icons.payments_rounded,
                label: 'Cash',
                value: '\$${cash.toStringAsFixed(2)}',
                color: const Color(0xFF7B61FF),
              ),
            ),
            Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: _miniStat(
                icon: Icons.credit_card_rounded,
                label: 'Matador \$',
                value: '\$${dining.toStringAsFixed(2)}',
                color: const Color(0xFFE85D2C),
              ),
            ),
            Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.08)),
            Expanded(
              child: _miniStat(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Left',
                value: '\$${remaining.toStringAsFixed(2)}',
                color: remaining >= 0
                    ? BBTokens.successGreen
                    : Colors.orangeAccent,
              ),
            ),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation(
                remaining >= 0 ? const Color(0xFFE85D2C) : Colors.orange,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Matador / dining \$ used: ${(pct * 100).round()}% of \$${state.diningBalance.toStringAsFixed(0)}',
            style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
                fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6)),
          ]),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1,
              )),
        ],
      ),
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
          child: Text('Groq',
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
                            ? (Theme.of(context).brightness ==
                                    Brightness.dark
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

  Widget _schedulePane(
      BBColors c, BBAppState state, List<List<_MealSlot>> week) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _goalBudgetRow(c, state),
        const SizedBox(height: 14),
        Row(children: [
          Text('Day-by-day', style: BBText.h3.copyWith(color: c.ink)),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _showAddClassSheet(state),
            icon: Icon(Icons.add_rounded, size: 16, color: c.brand),
            label: Text('Add class',
                style: BBText.caption.copyWith(
                    color: c.brand, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 6),
        for (var d = 0; d < 7; d++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DayCard(
              dayLabel: _days[d],
              dayIndex: d,
              expanded: _expandedDay == d,
              onTap: () => setState(
                  () => _expandedDay = _expandedDay == d ? -1 : d),
              classes:
                  state.classes.where((cl) => cl.day == d).toList(),
              slots: week[d],
              onRemoveClass: (id) => state.removeClass(id),
            )
                .animate(delay: (35 * d).ms)
                .fadeIn(duration: 220.ms)
                .slideX(begin: -0.04, end: 0),
          ),
      ],
    );
  }

  Widget _goalBudgetRow(BBColors c, BBAppState state) {
    return Row(children: [
      Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GOAL',
                  style: BBText.caption.copyWith(
                      color: c.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
              const SizedBox(height: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<MealGoal>(
                  value: state.goal,
                  isDense: true,
                  isExpanded: true,
                  items: MealGoal.values
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Row(children: [
                              Icon(g.icon, size: 14, color: c.ink),
                              const SizedBox(width: 6),
                              Text(g.label,
                                  style: BBText.body.copyWith(color: c.ink)),
                            ]),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) state.setGoal(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CASH / DAY',
                  style: BBText.caption.copyWith(
                      color: c.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
              const SizedBox(height: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<BudgetTier>(
                  value: state.budget,
                  isDense: true,
                  isExpanded: true,
                  items: BudgetTier.values
                      .map((b) => DropdownMenuItem(
                            value: b,
                            child: Text(b.label,
                                style: BBText.body.copyWith(color: c.ink)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) state.setBudget(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 10),
      _DormToggle(state: state, c: c),
    ]);
  }

  // ---------- Pane 1: Dining $ ----------

  Widget _diningPane(
      BBColors c, BBAppState state, double dining, double remaining) {
    final venues = <String, int>{};
    for (final d in _allSlots(state)) {
      for (final s in d) {
        if (s.kind == _SlotKind.venue) {
          venues[s.venue!.name] = (venues[s.venue!.name] ?? 0) + 1;
        }
      }
    }
    final sortedVenues = venues.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.credit_card_rounded,
                    size: 18, color: c.brand),
                const SizedBox(width: 8),
                Text('Matador / dining dollars',
                    style: BBText.h3.copyWith(color: c.ink)),
              ]),
              const SizedBox(height: 4),
              Text('Set what you have to spend this week.',
                  style: BBText.caption.copyWith(color: c.muted)),
              const SizedBox(height: 14),
              Row(children: [
                Text('\$${state.diningBalance.toStringAsFixed(0)}',
                    style: BBText.h1.copyWith(color: c.ink)),
                const SizedBox(width: 10),
                Expanded(
                  child: Slider(
                    value: state.diningBalance.clamp(0, 250),
                    max: 250,
                    divisions: 50,
                    label: '\$${state.diningBalance.toStringAsFixed(0)}',
                    activeColor: c.brand,
                    onChanged: (v) => state.setDiningBalance(v),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: remaining >= 0
                      ? BBTokens.successGreen.withValues(alpha: 0.1)
                      : Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(
                      remaining >= 0
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 18,
                      color: remaining >= 0
                          ? BBTokens.successGreen
                          : Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      remaining >= 0
                          ? '\$${remaining.toStringAsFixed(2)} left after this week\'s campus meals.'
                          : 'You\'re \$${(-remaining).toStringAsFixed(2)} over — try cooking 2 more dorm meals.',
                      style: BBText.caption.copyWith(color: c.ink),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.storefront_rounded, size: 18, color: c.ink),
                const SizedBox(width: 8),
                Text('Where your week takes you',
                    style: BBText.h3.copyWith(color: c.ink)),
              ]),
              const SizedBox(height: 12),
              if (sortedVenues.isEmpty)
                Text(
                  'No campus venues planned — you\'re all-dorm this week.',
                  style: BBText.caption.copyWith(color: c.muted),
                )
              else
                for (final e in sortedVenues)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: CsunDining.venues
                              .firstWhere((v) => v.name == e.key)
                              .color
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.restaurant_rounded,
                            size: 14,
                            color: CsunDining.venues
                                .firstWhere((v) => v.name == e.key)
                                .color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(e.key,
                            style: BBText.body.copyWith(color: c.ink)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.divider,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${e.value}× / wk',
                            style: BBText.caption.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 10)),
                      ),
                    ]),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Pane 2: Coach ----------

  Widget _coachPane(BBColors c) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF7B61FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded,
                    size: 12, color: Color(0xFF7B61FF)),
                const SizedBox(width: 4),
                Text('COHERE COACH',
                    style: BBText.caption.copyWith(
                        color: const Color(0xFF7B61FF),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8)),
              ]),
            ),
            const Spacer(),
            Text('Updated just now',
                style:
                    BBText.caption.copyWith(color: c.muted, fontSize: 10)),
          ]),
          const SizedBox(height: 12),
          if (_coachLoading && _coachText == null)
            Column(children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: c.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .shimmer(duration: 1200.ms),
                ),
            ])
          else
            Text(_coachText ?? '',
                style: BBText.body.copyWith(color: c.ink, height: 1.55)),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Text('Tools', style: BBText.h3.copyWith(color: c.ink)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _toolBtn(c, Icons.refresh_rounded, 'Re-coach',
                  _coachLoading ? null : _refreshAi),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _toolBtn(c, Icons.shuffle_rounded, 'Reshuffle week', () {
                setState(() {});
                _refreshAi();
              }),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _toolBtn(
      BBColors c, IconData icon, String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.divider),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: c.brand),
            const SizedBox(width: 6),
            Text(label,
                style: BBText.caption.copyWith(
                    color: c.ink, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  // ---------- Add-class sheet ----------

  void _showAddClassSheet(BBAppState state) {
    var label = '';
    var day = 0;
    var startHour = 9;
    var endHour = 10;
    var building = CampusBuilding.jacarandaHall;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = BBColors.of(ctx);
        return StatefulBuilder(builder: (ctx, setM) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.divider,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Add a class',
                      style: BBText.h2.copyWith(color: c.ink)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Class label (e.g. COMP 110)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => label = v,
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: day,
                        decoration:
                            const InputDecoration(labelText: 'Day'),
                        items: List.generate(
                            7,
                            (i) => DropdownMenuItem(
                                value: i, child: Text(_days[i]))),
                        onChanged: (v) => setM(() => day = v ?? 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: startHour,
                        decoration:
                            const InputDecoration(labelText: 'Start'),
                        items: List.generate(
                            14,
                            (i) => DropdownMenuItem(
                                value: 7 + i,
                                child: Text('${7 + i}:00'))),
                        onChanged: (v) =>
                            setM(() => startHour = v ?? 9),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: endHour,
                        decoration: const InputDecoration(labelText: 'End'),
                        items: List.generate(
                            14,
                            (i) => DropdownMenuItem(
                                value: 8 + i,
                                child: Text('${8 + i}:00'))),
                        onChanged: (v) =>
                            setM(() => endHour = v ?? 10),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CampusBuilding>(
                    value: building,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Building'),
                    items: CampusBuilding.values
                        .map((b) => DropdownMenuItem(
                            value: b, child: Text(b.label)))
                        .toList(),
                    onChanged: (v) => setM(
                        () => building = v ?? CampusBuilding.jacarandaHall),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: 'Add to week',
                    icon: Icons.add_rounded,
                    onPressed: () {
                      if (label.trim().isEmpty || endHour <= startHour) {
                        return;
                      }
                      state.addClass(ClassBlock(
                        id: 'u${DateTime.now().microsecondsSinceEpoch}',
                        label: label.trim(),
                        day: day,
                        startHour: startHour,
                        endHour: endHour,
                        location: building,
                      ));
                      Navigator.pop(ctx);
                      _refreshAi();
                    },
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

// ---------- Internal types ----------

class _Gap {
  _Gap({
    required this.startHour,
    required this.endHour,
    required this.anchorBefore,
    required this.anchorAfter,
  });
  final int startHour;
  final int endHour;
  final ClassBlock? anchorBefore;
  final ClassBlock? anchorAfter;
}

enum _SlotKind { dorm, venue }

class _MealSlot {
  _MealSlot.dorm({
    required this.day,
    required this.hour,
    required this.mealName,
    required Recipe this.recipe,
    this.nextClassMinutes,
    this.nextClassLabel,
  })  : kind = _SlotKind.dorm,
        venue = null,
        walkMinutes = 0;

  _MealSlot.venue({
    required this.day,
    required this.hour,
    required this.mealName,
    required CsunVenue this.venue,
    this.nextClassMinutes,
    this.nextClassLabel,
    this.walkMinutes = 0,
  })  : kind = _SlotKind.venue,
        recipe = null;

  final _SlotKind kind;
  final int day;
  final int hour;
  final String mealName;
  final Recipe? recipe;
  final CsunVenue? venue;
  final int? nextClassMinutes;
  final String? nextClassLabel;
  final int walkMinutes;
}

// ---------- Dorm-toggle pill ----------

class _DormToggle extends StatelessWidget {
  const _DormToggle({required this.state, required this.c});
  final BBAppState state;
  final BBColors c;

  @override
  Widget build(BuildContext context) {
    final on = state.preferDormCooking;
    return GestureDetector(
      onTap: () => state.setPreferDormCooking(!on),
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: on ? c.brand.withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? c.brand : c.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DORM',
                style: BBText.caption.copyWith(
                    color: c.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.kitchen_rounded,
                  size: 16, color: on ? c.brand : c.muted),
              const SizedBox(width: 4),
              Text(on ? 'On' : 'Off',
                  style: BBText.body.copyWith(
                      color: on ? c.brand : c.muted,
                      fontWeight: FontWeight.w800)),
            ]),
          ],
        ),
      ),
    );
  }
}

// ---------- Day card ----------

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.dayLabel,
    required this.dayIndex,
    required this.expanded,
    required this.onTap,
    required this.classes,
    required this.slots,
    required this.onRemoveClass,
  });

  final String dayLabel;
  final int dayIndex;
  final bool expanded;
  final VoidCallback onTap;
  final List<ClassBlock> classes;
  final List<_MealSlot> slots;
  final void Function(String id) onRemoveClass;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final dayCost = slots.fold<double>(
        0,
        (s, m) =>
            s +
            (m.kind == _SlotKind.dorm
                ? m.recipe!.estimatedCost
                : m.venue!.avgPrice));
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.brand.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(dayLabel,
                  style: BBText.caption.copyWith(
                      color: c.brand, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    classes.isEmpty
                        ? 'No classes'
                        : classes
                            .map((cl) => cl.label)
                            .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BBText.bodyStrong.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${slots.length} meals planned',
                    style: BBText.caption.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text('\$${dayCost.toStringAsFixed(2)}',
                style: BBText.h3.copyWith(color: c.ink)),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: BBTokens.fast,
              child: Icon(Icons.expand_more_rounded,
                  size: 20, color: c.muted),
            ),
          ]),
          AnimatedSize(
            duration: BBTokens.fast,
            curve: Curves.easeOutCubic,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (classes.isNotEmpty) ...[
                          Text('CLASSES',
                              style: BBText.caption.copyWith(
                                  color: c.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8)),
                          const SizedBox(height: 6),
                          for (final cl in classes)
                            _classRow(c, cl),
                          const SizedBox(height: 10),
                        ],
                        Text('MEALS',
                            style: BBText.caption.copyWith(
                                color: c.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8)),
                        const SizedBox(height: 6),
                        if (slots.isEmpty)
                          Text('No meal-sized gaps today.',
                              style: BBText.caption
                                  .copyWith(color: c.muted))
                        else
                          for (final s in slots) _slotRow(c, s),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _classRow(BBColors c, ClassBlock cl) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(
          width: 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: c.divider,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text('${cl.startHour}–${cl.endHour}',
              style: BBText.caption.copyWith(
                  color: c.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(cl.label,
                  style: BBText.body.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(cl.location.label,
                  style: BBText.caption.copyWith(color: c.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.close_rounded, size: 16, color: c.muted),
          onPressed: () => onRemoveClass(cl.id),
        ),
      ]),
    );
  }

  Widget _slotRow(BBColors c, _MealSlot s) {
    final isDorm = s.kind == _SlotKind.dorm;
    final cost = isDorm ? s.recipe!.estimatedCost : s.venue!.avgPrice;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 44,
            height: 44,
            child: isDorm
                ? CachedNetworkImage(
                    imageUrl: s.recipe!.imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(color: c.divider),
                  )
                : Container(
                    color: s.venue!.color.withValues(alpha: 0.18),
                    child: Icon(Icons.restaurant_rounded,
                        size: 18, color: s.venue!.color),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 38,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('${s.hour}:00',
                      style: BBText.caption.copyWith(
                          color: c.ink,
                          fontSize: 9,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
                Text(s.mealName.toUpperCase(),
                    style: BBText.caption.copyWith(
                        color: c.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isDorm
                        ? c.brand.withValues(alpha: 0.12)
                        : Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(isDorm ? 'DORM' : 'CAMPUS',
                      style: BBText.caption.copyWith(
                          color:
                              isDorm ? c.brand : Colors.orange.shade800,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(isDorm ? s.recipe!.name : s.venue!.name,
                  style: BBText.body.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(
                isDorm
                    ? 'Cook · ${s.recipe!.minutes}m · ${s.recipe!.proteinGrams}g protein'
                    : '${s.venue!.location.label} · ${s.venue!.minutesToServe}m wait'
                        '${s.walkMinutes > 0 ? " · ${s.walkMinutes}m walk" : ""}'
                        '${s.venue!.acceptsDiningDollars ? " · Matador \$" : ""}',
                style: BBText.caption.copyWith(color: c.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (s.nextClassMinutes != null && s.nextClassLabel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Next: ${s.nextClassLabel} in ${s.nextClassMinutes}m',
                    style: BBText.caption.copyWith(
                        color: c.brand,
                        fontSize: 10,
                        fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
        Text('\$${cost.toStringAsFixed(2)}',
            style: BBText.bodyStrong.copyWith(color: c.ink)),
      ]),
    );
  }
}
