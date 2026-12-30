import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/money.dart';
import '../../data/recipe.dart';
import '../../data/recipe_search.dart';
import '../../data/shopping.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Adds what [recipe] still needs to the grocery list, for [factor] times the
/// recipe, and says what happened.
void addMissingToShopping(BuildContext context, Recipe recipe,
    {double factor = 1}) {
  final state = context.read<BBAppState>();
  final missing = PantryMatch(recipe, state.pantry).missing;
  state.addToShopping(shoppingFor(missing, factor: factor));
  showAddedToShopping(
      context,
      missing.isEmpty
          ? 'Everything it needs is in your pantry.'
          : '${missing.length} ${missing.length == 1 ? 'item' : 'items'} added '
              'to your grocery list.');
}

void showAddedToShopping(BuildContext context, String message) {
  final nav = context.read<AppNav>();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    action: SnackBarAction(
      label: 'See the list',
      onPressed: () => nav.open(AppPage.recipes, section: RecipeSection.pantry),
    ),
  ));
}

/// What to buy, with a box to tick for each thing.
class ShoppingList extends StatelessWidget {
  const ShoppingList({super.key});

  Future<void> _copy(BuildContext context, List<ShoppingItem> items) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(
      text: [
        for (final item in items)
          if (!item.bought) item.label,
      ].join('\n'),
    ));
    messenger
        .showSnackBar(const SnackBar(content: Text('Grocery list copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final items = state.shopping;
    final left = items.where((i) => !i.bought);
    final cents = left.fold(0, (sum, i) => sum + (i.cents ?? 0));
    final bought = items.length - left.length;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child:
                  Text('Grocery list', style: BBText.h2.copyWith(color: c.ink)),
            ),
            if (left.isNotEmpty)
              IconButton(
                tooltip: 'Copy the list',
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () => _copy(context, items),
              ),
          ]),
          if (items.isEmpty)
            Text(
                'Nothing to buy. A recipe or a budget plan can add what you '
                'need.',
                style: BBText.body.copyWith(color: c.muted)),
          for (final item in items)
            Row(children: [
              Expanded(
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  activeColor: c.brand,
                  value: item.bought,
                  onChanged: (on) => state.setBought(item, on!),
                  title: Text(
                    item.label,
                    style: BBText.body.copyWith(
                      color: item.bought ? c.muted : c.ink,
                      decoration:
                          item.bought ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ),
              if (item.cents case final cents?)
                Text(formatCents(cents),
                    style: BBText.body.copyWith(color: c.muted)),
              IconButton(
                tooltip: 'Remove ${item.name}',
                icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
                onPressed: () => state.removeFromShopping(item),
              ),
            ]),
          if (left.isNotEmpty) ...[
            Divider(color: c.divider),
            Text('About ${formatCents(cents)} left to buy',
                style: BBText.bodyStrong.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(
                'Estimates for whole packages, not store prices.'
                '${left.any((i) => i.cents == null) ? ' Items without a price are not counted.' : ''}',
                style: BBText.caption.copyWith(color: c.muted)),
          ],
          if (bought > 0) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: state.putAwayShopping,
              icon: const Icon(Icons.kitchen_outlined, size: 20),
              label: Text('Move $bought bought '
                  '${bought == 1 ? 'item' : 'items'} to my pantry'),
            ),
          ],
        ],
      ),
    );
  }
}
