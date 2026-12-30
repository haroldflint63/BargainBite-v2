import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/money.dart';
import '../../data/shopping.dart';
import '../../planner/budget_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'shopping_list.dart';

/// What to buy for a plan, with the price of each line and the total.
class GroceryList extends StatelessWidget {
  const GroceryList(this.plan, {super.key});

  final BudgetPlan plan;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(
        text: [for (final line in plan.groceries) line.label].join('\n')));
    messenger
        .showSnackBar(const SnackBar(content: Text('Grocery list copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    Widget row(String label, int cents, TextStyle style) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(label, style: style.copyWith(color: c.ink))),
            Text(formatCents(cents), style: style.copyWith(color: c.ink)),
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
              onPressed: () => _copy(context),
            ),
          ]),
          for (final line in plan.groceries)
            row(line.label, line.cents, BBText.body),
          Divider(color: c.divider),
          row('Total', plan.checkoutCents, BBText.bodyStrong),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              context.read<BBAppState>().addToShopping([
                for (final line in plan.groceries)
                  ShoppingItem(
                    name: line.food.label,
                    foodId: line.food.id,
                    grams: line.gramsUsed,
                  ),
              ]);
              showAddedToShopping(
                  context,
                  '${plan.groceries.length} items added to your grocery '
                  'list.');
            },
            icon: const Icon(Icons.playlist_add_rounded, size: 20),
            label: const Text('Add to my grocery list'),
          ),
        ],
      ),
    );
  }
}
