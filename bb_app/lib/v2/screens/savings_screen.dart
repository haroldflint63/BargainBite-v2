import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/money.dart';
import '../data/spending.dart';
import '../nav.dart';
import '../theme/bb_theme.dart';
import '../widgets/amount_bars.dart';
import '../widgets/bar_chart.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'recipes/log_meal_panel.dart';
import 'savings/receipt_screen.dart';

/// Spending and savings, counted only from meals the student logged.
class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  SpendingPeriod _period = SpendingPeriod.week;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: PageList(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader(
                'Savings', 'What you spent, from the meals you logged.'),
            Wrap(spacing: 12, runSpacing: 12, children: [
              FilledButton.icon(
                onPressed: () => LogMealPanel.show(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Log a meal'),
              ),
              OutlinedButton.icon(
                onPressed: () => ReceiptScreen.open(context),
                icon: const Icon(Icons.receipt_long_outlined, size: 20),
                label: const Text('Scan a receipt'),
              ),
            ]),
            const SizedBox(height: 16),
            ResponsiveGrid(minColumnWidth: 300, children: [
              _saved(state, c),
              _budget(state, c),
            ]),
            const SizedBox(height: 16),
            if (state.mealLogs.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No meals logged',
                message: 'Log a meal, or open a recipe and choose "I made '
                    'this".',
                actionLabel: 'Find a recipe',
                onAction: () => context.read<AppNav>().open(AppPage.recipes),
              )
            else ...[
              ..._spending(state, c),
              const SizedBox(height: 16),
              _history(state, c),
            ],
            if (state.receipts.isNotEmpty) ...[
              const SizedBox(height: 16),
              _receipts(state, c),
            ],
            const SizedBox(height: 16),
            _planned(state, c),
          ],
        ),
      ),
    );
  }

  Widget _saved(BBAppState state, BBColors c) {
    final logs = state.mealLogs;
    final compared = logs.where((m) => m.usualCents != null).toList();
    final saved = compared.fold(0, (sum, m) => sum + m.savedCents);
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(saved < 0 ? 'Spent above your usual' : 'Saved so far',
              style: BBText.caption.copyWith(color: c.muted)),
          Text(formatCents(saved.abs()),
              textScaler: BBText.largeScaler(context),
              style: BBText.display.copyWith(color: c.ink)),
          const SizedBox(height: 8),
          Text(
            compared.isEmpty
                ? 'Savings are the price you usually pay minus what you paid. '
                    'Enter both when you log a meal.'
                : 'The price you usually pay, which you entered, minus what '
                    'you paid. Counts ${compared.length} of ${logs.length} '
                    'logged meals.',
            style: BBText.body.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }

  Widget _budget(BBAppState state, BBColors c) {
    final left = state.budgetLeft;
    final over = left < 0;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(over ? 'Over budget this week' : 'Left to spend this week',
              style: BBText.caption.copyWith(color: c.muted)),
          Text('\$${left.abs().toStringAsFixed(2)}',
              textScaler: BBText.largeScaler(context),
              style: BBText.display.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: state.weeklyBudget == 0
                ? 1
                : (state.spentThisWeek / state.weeklyBudget).clamp(0, 1),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: over ? c.warn : c.good,
            backgroundColor: c.divider,
            semanticsLabel: 'Share of the weekly budget that is spent',
          ),
          const SizedBox(height: 8),
          Text(
            '\$${state.spentThisWeek.toStringAsFixed(2)} of '
            '\$${state.weeklyBudget.toStringAsFixed(0)} spent. Dining dollars: '
            '\$${state.diningBalance.toStringAsFixed(2)}.',
            style: BBText.body.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }

  List<Widget> _spending(BBAppState state, BBColors c) {
    final spending = Spending(state.mealLogs, state.now());
    final average = spending.averageMeal(_period);
    final next = spending.nextWeek;
    final places = spending.places(_period);
    final totals = [
      (
        'Spent in ${_period.count} ${_period.noun}s',
        formatCents(Spending.total(spending.shown(_period)))
      ),
      ('Average meal', average == null ? 'No meals' : formatCents(average)),
      (
        'Next 7 days, estimated',
        next == null ? 'Not yet' : formatCents(next.cents)
      ),
    ];
    return [
      SegmentedSelector<SpendingPeriod>(
        options: SpendingPeriod.values,
        selected: _period,
        labelBuilder: (p) => p.label,
        onChanged: (p) => setState(() => _period = p),
      ),
      const SizedBox(height: 16),
      if (!BBBreakpoints.isWide(context))
        GlassCard(
          child: Column(children: [
            for (final (label, value) in totals)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Expanded(
                    child:
                        Text(label, style: BBText.body.copyWith(color: c.ink)),
                  ),
                  Text(value, style: BBText.h3.copyWith(color: c.ink)),
                ]),
              ),
          ]),
        )
      else
        ResponsiveGrid(minColumnWidth: 220, children: [
          for (final (label, value) in totals)
            StatTile(label: label, value: value),
        ]),
      const SizedBox(height: 8),
      Text(
        next == null
            ? 'The estimate needs a week of logged meals.'
            : 'The estimate is your own daily average over the last '
                '${next.days} days.',
        style: BBText.caption.copyWith(color: c.muted),
      ),
      const SizedBox(height: 16),
      GlassCard(
        child: BarChart(
          title: 'Spending by ${_period.noun}',
          limit: _period == SpendingPeriod.week ? state.weeklyBudget : null,
          limitLabel: 'Budget now',
          labelEvery: _period == SpendingPeriod.day ? 2 : 1,
          format: (v) => '\$${v.toStringAsFixed(2)}',
          bars: [
            for (final (:start, :cents) in spending.by(_period))
              (
                label: _period == SpendingPeriod.month
                    ? _months[start.month - 1]
                    : '${start.month}/${start.day}',
                value: cents / 100
              ),
          ],
        ),
      ),
      if (places.isNotEmpty) ...[
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Heading('Spending by place', style: BBText.h3),
              const SizedBox(height: 4),
              AmountBars([
                for (final (:place, :cents, :meals) in places.take(8))
                  (
                    label: place,
                    note: '$meals ${meals == 1 ? 'meal' : 'meals'}',
                    cents: cents
                  ),
              ]),
            ],
          ),
        ),
      ],
    ];
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  Widget _history(BBAppState state, BBColors c) => _list(
        c,
        'Logged meals',
        [
          for (final m in state.mealLogs.take(30))
            _entry(
              c,
              name: m.name,
              detail: [
                '${_date(m.at)}, ${formatMinute(m.at.hour * 60 + m.at.minute)}',
                if (m.place case final place?) place,
                if (m.diningDollars) 'dining dollars',
              ].join(', '),
              cents: m.cents,
              onDelete: () => _deleted('Meal deleted.',
                  () => state.removeMealLog(m.id), () => state.logMeal(m)),
            ),
        ],
      );

  Widget _receipts(BBAppState state, BBColors c) => _list(
        c,
        'Grocery receipts',
        [
          Text(
            'Listed apart from meals, because a meal you cook already counts '
            'what its ingredients cost.',
            style: BBText.caption.copyWith(color: c.muted),
          ),
          for (final r in state.receipts.take(30))
            _entry(
              c,
              name: r.store,
              detail: '${_date(r.at)}, ${r.items.length} '
                  '${r.items.length == 1 ? 'item' : 'items'}',
              cents: r.cents,
              onDelete: () => _deleted('Receipt deleted.',
                  () => state.removeReceipt(r.id), () => state.addReceipt(r)),
            ),
        ],
      );

  static String _date(DateTime at) => '${at.month}/${at.day}';

  void _deleted(String message, VoidCallback delete, VoidCallback undo) {
    delete();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      action: SnackBarAction(label: 'Undo', onPressed: undo),
    ));
  }

  Widget _list(BBColors c, String title, List<Widget> rows) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(title, style: BBText.h3),
            const SizedBox(height: 8),
            ...rows,
          ],
        ),
      );

  Widget _entry(
    BBColors c, {
    required String name,
    required String detail,
    required int cents,
    required VoidCallback onDelete,
  }) =>
      Row(children: [
        Expanded(
          child: MergeSemantics(
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: BBText.body.copyWith(color: c.ink)),
                    Text(detail,
                        style: BBText.caption.copyWith(color: c.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(formatCents(cents),
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'Delete $name',
          icon: Icon(Icons.delete_outline_rounded, size: 20, color: c.muted),
          onPressed: onDelete,
        ),
      ]);

  /// What the plan could save, kept apart from savings that happened.
  Widget _planned(BBAppState state, BBColors c) {
    final plan = state.weekPlan;
    const venues = CsunDining.venues;
    final average =
        venues.fold<double>(0, (sum, v) => sum + v.avgPrice) / venues.length;
    final difference = plan.meals.length * average - plan.totalCost;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DataTag(DataKind.estimated),
          const SizedBox(height: 10),
          Text(
            'This week\'s plan costs about \$${plan.totalCost.toStringAsFixed(2)}, '
            '${difference >= 0 ? '\$${difference.toStringAsFixed(2)} less' : '\$${(-difference).toStringAsFixed(2)} more'} '
            'than buying all ${plan.meals.length} meals on campus.',
            style: BBText.bodyStrong.copyWith(color: c.ink),
          ),
          const SizedBox(height: 6),
          Text(
            'The comparison uses \$${average.toStringAsFixed(2)}, our estimate '
            'of an average campus meal. It is not counted in your savings.',
            style: BBText.caption.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}
