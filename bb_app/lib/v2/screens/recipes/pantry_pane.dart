import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../nav.dart';
import '../../data/bb_state.dart';
import '../../data/food_names.dart';
import '../../data/models.dart';
import '../../data/recipe_catalog.g.dart';
import '../../data/recipe_search.dart';
import '../../data/recipes.dart';
import '../../data/student_data.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/responsive_grid.dart';
import '../savings/receipt_screen.dart';
import 'add_food_panel.dart';
import 'recipe_card.dart';
import 'shopping_list.dart';

/// What is in the student's kitchen, and what it can make.
class PantryPane extends StatelessWidget {
  const PantryPane({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final matches = PantryMatch.best(
        SampleRecipes.all.where(state.rules.allows), state.pantry);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AddItem(onAdd: (item) => state.addPantryItems([item])),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          TextButton.icon(
            onPressed: () => AddFoodPanel.show(context),
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: const Text('Add from a photo or barcode'),
          ),
          TextButton.icon(
            onPressed: () => ReceiptScreen.open(context),
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: const Text('Scan a receipt'),
          ),
        ]),
        const SizedBox(height: 12),
        const ShoppingList(),
        const SizedBox(height: 24),
        if (state.pantry.isEmpty)
          const EmptyState(
            icon: Icons.kitchen_outlined,
            title: 'Your pantry is empty',
            message: 'Add what you have, and recipes that use it appear here.',
          )
        else ...[
          Text('In your pantry', style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final item in state.pantry)
              InputChip(
                label: Text(item.name),
                deleteButtonTooltipMessage: 'Remove ${item.name}',
                onDeleted: () => state.removePantryItem(item),
              ),
          ]),
          const SizedBox(height: 24),
          Text('What you can make', style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          if (matches.isEmpty)
            Text('No recipe that fits your profile uses these yet.',
                style: BBText.body.copyWith(color: c.muted)),
          ResponsiveGrid(gap: 16, children: [
            for (final m in matches.take(9))
              RecipeCard(
                key: ValueKey(m.recipe.id),
                recipe: m.recipe,
                note: m.missing.isEmpty
                    ? 'You have everything'
                    : 'Missing: ${m.missing.take(3).map(_label).join(', ')}'
                        '${m.missing.length > 3 ? ' and ${m.missing.length - 3} more' : ''}',
                onTap: () => context.read<AppNav>().openRecipe(m.recipe.id),
              ),
          ]),
        ],
      ],
    );
  }

  static String _label(RecipeIngredient item) =>
      catalogFoods[item.foodId]?.label ?? item.text;
}

class _AddItem extends StatelessWidget {
  const _AddItem({required this.onAdd});

  final ValueChanged<PantryItem> onAdd;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<Food>(
      displayStringForOption: (food) => food.label,
      optionsBuilder: (value) {
        final text = value.text.trim().toLowerCase();
        if (text.isEmpty) return const [];
        return catalogFoods.values
            .where((f) => f.packCents > 0 && f.label.contains(text))
            .take(8);
      },
      onSelected: (food) =>
          onAdd(PantryItem(name: food.label, foodId: food.id)),
      fieldViewBuilder: (context, controller, focus, submit) => TextField(
        controller: controller,
        focusNode: focus,
        decoration: const InputDecoration(
          labelText: 'Add an ingredient',
          hintText: 'Black beans',
          prefixIcon: Icon(Icons.add_rounded),
        ),
        onSubmitted: (text) {
          final name = text.trim();
          if (name.isEmpty) return;
          onAdd(PantryItem(name: name, foodId: foodNamed(name)?.id));
          controller.clear();
          focus.requestFocus();
        },
      ),
    );
  }
}
