import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../planner/budget_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/responsive_grid.dart';
import 'recipe_sheet.dart';

String _dollars(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';
String _capital(String word) => '${word[0].toUpperCase()}${word.substring(1)}';

/// Plans several days of cooking for the lowest bill at the store.
class BudgetPane extends StatefulWidget {
  const BudgetPane({super.key});

  @override
  State<BudgetPane> createState() => _BudgetPaneState();
}

class _BudgetPaneState extends State<BudgetPane> {
  static const _allMeals = ['breakfast', 'lunch', 'dinner'];

  late final _budget = TextEditingController(
      text: context.read<BBAppState>().weeklyBudget.toStringAsFixed(0));
  int _days = 5;
  Set<String> _meals = {..._allMeals};
  int _protein = 0;
  int _repeats = 3;

  String? _error;
  bool _working = false;
  int _variant = 1;
  BudgetRequest? _planned;
  BudgetResult? _result;

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  Future<void> _plan({bool another = false}) async {
    final dollars = double.tryParse(_budget.text.replaceAll('\$', '').trim());
    if (dollars == null || dollars <= 0 || dollars > 1000) {
      setState(() => _error = 'Enter a budget in dollars, such as 40.');
      return;
    }
    final state = context.read<BBAppState>();
    final request = BudgetRequest(
      budgetCents: (dollars * 100).round(),
      days: _days,
      meals: [..._allMeals.where(_meals.contains)],
      minProteinPerDay: _protein,
      maxRepeats: _repeats,
      rules: state.rules,
      pantryFoods: state.pantryFoods,
    );
    setState(() {
      _error = null;
      _working = true;
      _variant = another ? _variant + 1 : 1;
    });
    // Planning holds the page for a moment, so show the button's state first.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final result = BudgetPlanner(request, seed: _variant).plan();
    if (!mounted) return;
    setState(() {
      _working = false;
      _planned = request;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _form(c),
        const SizedBox(height: 24),
        switch (_result) {
          null => Text(
              'The plan follows the equipment, diet and allergens in your '
              'profile, and leaves out foods in your pantry.',
              style: BBText.body.copyWith(color: c.muted)),
          final BudgetPlan plan => _found(c, plan),
          final NoBudgetPlan none => _notFound(c, none),
        },
      ],
    );
  }

  Widget _form(BBColors c) {
    Widget choice(String label, int value, Map<int, String> options,
            ValueChanged<int> onChanged) =>
        DropdownButtonFormField<int>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final MapEntry(:key, :value) in options.entries)
              DropdownMenuItem(value: key, child: Text(value)),
          ],
          onChanged: (v) => setState(() => onChanged(v!)),
        );
    final fields = [
      TextField(
        controller: _budget,
        keyboardType: TextInputType.number,
        onSubmitted: (_) => _plan(),
        decoration: const InputDecoration(
            labelText: 'Grocery budget', prefixText: '\$ '),
      ),
      choice('Days', _days, {for (var d = 1; d <= 7; d++) d: '$d'},
          (d) => _days = d),
      choice(
          'Protein a day',
          _protein,
          {
            0: 'No target',
            for (final g in const [40, 60, 80, 100]) g: '$g g or more',
          },
          (g) => _protein = g),
      choice(
          'Same dish',
          _repeats,
          {
            1: 'Once only',
            for (var n = 2; n <= 5; n++) n: 'Up to $n times',
          },
          (n) => _repeats = n),
    ];
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Plan groceries for one',
              style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text('Looks for the lowest bill at the store, in whole packages.',
              style: BBText.body.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            final columns = box.maxWidth >= 640 ? 4 : 2;
            final width =
                ((box.maxWidth - 12 * (columns - 1)) / columns).floorToDouble();
            return Wrap(spacing: 12, runSpacing: 12, children: [
              for (final field in fields) SizedBox(width: width, child: field),
            ]);
          }),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final meal in _allMeals)
              FilterChip(
                label: Text(_capital(meal)),
                selected: _meals.contains(meal),
                onSelected: (on) => setState(() {
                  final meals = {..._meals};
                  on ? meals.add(meal) : meals.remove(meal);
                  if (meals.isNotEmpty) _meals = meals;
                }),
              ),
          ]),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(error, style: BBText.body.copyWith(color: c.link)),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _working ? null : _plan,
            child: Text(_working ? 'Planning…' : 'Make a plan'),
          ),
        ],
      ),
    );
  }

  Widget _notFound(BBColors c, NoBudgetPlan none) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text('No plan meets every limit',
                style: BBText.h2.copyWith(color: c.ink)),
          ),
          const SizedBox(height: 4),
          Text(none.reason, style: BBText.body.copyWith(color: c.ink)),
          if (none.cheapest case final plan?) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() {
                _budget.text = '${(plan.checkoutCents / 100).ceil()}';
                _result = plan;
              }),
              child: Text('See the ${_dollars(plan.checkoutCents)} plan'),
            ),
          ],
        ],
      );

  Widget _found(BBColors c, BudgetPlan plan) {
    final request = _planned!;
    final tiles = [
      ('At the store', _dollars(plan.checkoutCents)),
      ('Per meal', _dollars((plan.checkoutCents / plan.dishes.length).round())),
      ('Protein a day', '${plan.proteinPerDay(request.days).round()} g'),
      (
        'Left in packages',
        _dollars(max(0, plan.checkoutCents - plan.usedCents))
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
              '${plan.dishes.length} meals for '
              '${_dollars(plan.checkoutCents)}',
              style: BBText.h2.copyWith(color: c.ink)),
        ),
        const SizedBox(height: 12),
        ResponsiveGrid(minColumnWidth: 140, children: [
          for (final (label, value) in tiles)
            StatTile(label: label, value: value),
        ]),
        const SizedBox(height: 8),
        Text(
          'Prices are estimates, from U.S. averages where they exist. Your '
          'store will differ.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
        const SizedBox(height: 24),
        LayoutBuilder(builder: (context, box) {
          final dishes = _dishes(c, plan, request);
          final groceries = _groceries(c, plan);
          return box.maxWidth >= 760
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: dishes),
                  const SizedBox(width: 24),
                  Expanded(flex: 2, child: groceries),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [dishes, const SizedBox(height: 24), groceries],
                );
        }),
      ],
    );
  }

  Widget _dishes(BBColors c, BudgetPlan plan, BudgetRequest request) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text('Meals', style: BBText.h2.copyWith(color: c.ink))),
            TextButton(
              onPressed: _working ? null : () => _plan(another: true),
              child: const Text('Try another plan'),
            ),
          ]),
          for (var day = 0; day < request.days; day++) ...[
            const SizedBox(height: 12),
            Text('Day ${day + 1}',
                style: BBText.bodyStrong.copyWith(color: c.ink)),
            for (final dish in plan.dishes.where((d) => d.day == day))
              InkWell(
                onTap: () => RecipeSheet.show(context, dish.recipe),
                borderRadius: BorderRadius.circular(BBTokens.r8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(children: [
                    SizedBox(
                      width: 84,
                      child: Text(_capital(dish.meal),
                          style: BBText.caption.copyWith(color: c.muted)),
                    ),
                    Expanded(
                      child: Text(dish.recipe.name,
                          style: BBText.body.copyWith(color: c.ink)),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.muted),
                  ]),
                ),
              ),
          ],
        ],
      );

  Widget _groceries(BBColors c, BudgetPlan plan) {
    Widget row(String label, int cents, TextStyle style) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(label, style: style.copyWith(color: c.ink))),
            Text(_dollars(cents), style: style.copyWith(color: c.ink)),
          ]),
        );
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text('Grocery list',
                    style: BBText.h2.copyWith(color: c.ink))),
            IconButton(
              tooltip: 'Copy the list',
              icon: const Icon(Icons.copy_rounded, size: 20),
              onPressed: () => _copy(plan),
            ),
          ]),
          for (final line in plan.groceries)
            row(line.label, line.cents, BBText.body),
          Divider(color: c.divider),
          row('Total', plan.checkoutCents, BBText.bodyStrong),
        ],
      ),
    );
  }

  Future<void> _copy(BudgetPlan plan) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(
        text: [for (final line in plan.groceries) line.label].join('\n')));
    messenger
        .showSnackBar(const SnackBar(content: Text('Grocery list copied.')));
  }
}
