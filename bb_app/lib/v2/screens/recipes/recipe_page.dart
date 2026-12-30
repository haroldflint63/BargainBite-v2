import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/amounts.dart';
import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../data/recipe_catalog.g.dart';
import '../../data/recipe_search.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../ask/ask_recipe_panel.dart';
import 'add_to_plan_panel.dart';
import 'log_meal_panel.dart';
import 'recipe_card.dart';
import 'recipe_image.dart';
import 'recipe_video.dart';
import 'shopping_list.dart';

/// The full recipe: facts first, then ingredients, steps and the sources.
class RecipePage extends StatefulWidget {
  const RecipePage(this.recipe, {super.key});

  final Recipe recipe;

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  static const _maxServings = 12;

  Recipe get recipe => widget.recipe;

  late int _servings = recipe.servings ?? 1;

  /// How many times the written recipe this is.
  double get _factor =>
      recipe.servings == null ? 1 : _servings / recipe.servings!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BBAppState>().markViewed(recipe.id);
    });
  }

  Future<void> _copyLink() async {
    final messenger = ScaffoldMessenger.of(context);
    final link = Uri.base.resolve('${AppNav.recipeAddress(recipe.id)}');
    await Clipboard.setData(ClipboardData(text: '$link'));
    messenger.showSnackBar(const SnackBar(content: Text('Link copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final rules = context.watch<BBAppState>().rules;
    final conflict = rules.conflict(recipe);
    final related = relatedRecipes(recipe, rules);
    final wide = MediaQuery.sizeOf(context).width >= BBBreakpoints.wide;
    final ingredients = _Ingredients(
      recipe,
      factor: _factor,
      servings: _servings,
      onServings: recipe.servings == null
          ? null
          : (n) => setState(() => _servings = n.clamp(1, _maxServings)),
    );
    final method = _Method(recipe);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Recipe'),
        actions: [
          IconButton(
            tooltip: 'Copy a link to this recipe',
            icon: const Icon(Icons.link_rounded),
            onPressed: _copyLink,
          ),
          const SizedBox(width: 4),
          FavoriteButton(recipe),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              _header(c, wide),
              const SizedBox(height: 16),
              if (conflict != null) _conflictNote(c, conflict),
              _facts(c),
              const SizedBox(height: 16),
              _actions(),
              const SizedBox(height: 28),
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 2, child: ingredients),
                  const SizedBox(width: 32),
                  Expanded(flex: 3, child: method),
                ])
              else ...[
                ingredients,
                const SizedBox(height: 28),
                method,
              ],
              const SizedBox(height: 28),
              if (recipe.videoId != null) ...[
                _heading(c, 'Related video'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: RecipeVideo(recipe),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _details(c),
              if (related.isNotEmpty) ...[
                const SizedBox(height: 28),
                _heading(c, 'Similar recipes'),
                RecipeGrid(related, minColumnWidth: 220),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BBColors c, bool wide) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(BBTokens.r20),
      child: AspectRatio(aspectRatio: 16 / 9, child: RecipeImage(recipe)),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(recipe.name, style: BBText.h1.copyWith(color: c.ink)),
        ),
        if (recipe.summary case final summary?) ...[
          const SizedBox(height: 8),
          Text(summary, style: BBText.body.copyWith(color: c.muted)),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          EquipmentBadge(recipe),
          if (recipe.vegan ?? false)
            const AIBadge(label: 'Vegan', icon: Icons.eco_outlined)
          else if (recipe.vegetarian ?? false)
            const AIBadge(label: 'Vegetarian', icon: Icons.eco_outlined),
          if ((recipe.proteinGrams ?? 0) >= Recipe.highProteinGrams)
            AIBadge.highProtein(),
        ]),
        if (recipe.photoCredit case final credit?) ...[
          const SizedBox(height: 8),
          _Link('Photo of a similar dish: $credit', recipe.photoPage,
              quiet: true),
        ],
      ],
    );
    return wide
        ? Row(children: [
            Expanded(child: photo),
            const SizedBox(width: 24),
            Expanded(child: words),
          ])
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [photo, const SizedBox(height: 16), words],
          );
  }

  Widget _conflictNote(BBColors c, String conflict) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GlassCard(
          borderColor: c.warn,
          child: Row(children: [
            Icon(Icons.info_outline_rounded, color: c.warn),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$conflict. This recipe does not match your profile, so '
                'BargainByte will not plan it for you.',
                style: BBText.body.copyWith(color: c.ink),
              ),
            ),
          ]),
        ),
      );

  Widget _facts(BBColors c) {
    String minutes(int? n) => n == null ? 'Not listed' : '$n min';
    final cost = recipe.estimatedCost;
    final wait = recipe.passiveMinutes ?? 0;
    final facts = [
      ('Per serving', cost == null ? 'Not listed' : 'About ${_dollars(cost)}'),
      if (cost != null && _servings > 1)
        ('For $_servings servings', 'About ${_dollars(cost * _servings)}'),
      ('Preparation', minutes(recipe.prepMinutes)),
      if (recipe.cookMinutes != 0) ('Cooking', minutes(recipe.cookMinutes)),
      if (wait > 0) ('Waiting', wait >= 60 ? '${wait ~/ 60} h' : '$wait min'),
      ('Difficulty', recipe.difficulty?.label ?? 'Not listed'),
      ('Calories', '${recipe.calories ?? 'Not listed'}'),
      (
        'Protein',
        recipe.proteinGrams == null ? 'Not listed' : '${recipe.proteinGrams} g'
      ),
    ];
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final (label, value) in facts)
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          radius: BBTokens.r12,
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: BBText.caption.copyWith(color: c.muted)),
                Text(value, style: BBText.bodyStrong.copyWith(color: c.ink)),
              ],
            ),
          ),
        ),
    ]);
  }

  Widget _actions() => Wrap(spacing: 10, runSpacing: 10, children: [
        if (recipe.method.isNotEmpty)
          FilledButton.icon(
            onPressed: () =>
                context.read<AppNav>().cook(recipe.id, servings: _servings),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start cooking'),
          ),
        if (recipe.verification == RecipeVerification.calculated)
          OutlinedButton.icon(
            onPressed: () => AddToPlanPanel.show(context, recipe),
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: const Text('Add to meal plan'),
          ),
        OutlinedButton.icon(
          onPressed: () =>
              addMissingToShopping(context, recipe, factor: _factor),
          icon: const Icon(Icons.shopping_basket_outlined, size: 20),
          label: const Text('Add to grocery list'),
        ),
        if (recipe.estimatedCost != null)
          OutlinedButton.icon(
            onPressed: () => LogMealPanel.show(context, recipe: recipe),
            icon: const Icon(Icons.check_rounded, size: 20),
            label: const Text('I made this'),
          ),
        TextButton.icon(
          onPressed: () => AskRecipePanel.show(context, recipe),
          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
          label: const Text('Ask about this recipe'),
        ),
      ]);

  Widget _details(BBColors c) {
    final allergens = recipe.allergens;
    final external = recipe.verification == RecipeVerification.external;
    return Column(children: [
      _Section(
        title: 'Allergens and diet',
        initiallyOpen: true,
        children: [
          _para(
              c,
              allergens == null
                  ? 'This recipe lists no allergen information. Check every '
                      'ingredient label.'
                  : allergens.isEmpty
                      ? 'None of the nine major allergens are in the listed '
                          'ingredients.'
                      : 'Contains: ${allergens.map((a) => a.label.toLowerCase()).join(', ')}.'),
          _para(
              c,
              'Brands differ, and food can pick up traces where it is made or '
              'cooked. Read the labels if you have an allergy.'),
        ],
      ),
      if (recipe.calories != null)
        _Section(title: 'Nutrition per serving', children: [
          for (final (label, value) in [
            ('Calories', '${recipe.calories}'),
            ('Protein', '${recipe.proteinGrams} g'),
            ('Carbohydrate', '${recipe.carbGrams} g'),
            ('Fat', '${recipe.fatGrams} g'),
            ('Fiber', '${recipe.fiberGrams} g'),
            ('Sodium', '${recipe.sodiumMg} mg'),
          ])
            _line(c, label, value),
          _para(
              c,
              'Estimated from the listed weights and USDA FoodData Central. '
              'Optional ingredients are not counted.'),
        ]),
      if (recipe.estimatedCost != null)
        _Section(title: 'What it costs', children: [
          for (final item in recipe.items)
            if (catalogFoods[item.foodId] case final food?
                when !item.optional && food.packCents > 0)
              _line(
                c,
                food.label,
                '${_money(food.packCents * item.grams! * _factor / food.packGrams)}'
                ' of a ${_money(food.packCents.toDouble())} package',
              ),
          _para(
              c,
              'Estimates for $_servings '
              '${_servings == 1 ? 'serving' : 'servings'}, not store prices. '
              '${_priceSource()} Buying full packages costs more on the first '
              'shop.'),
        ]),
      _Section(title: 'Storage and food safety', children: [
        if (recipe.needsColdStorage ?? false)
          _para(
              c,
              'Some ingredients must stay refrigerated at 40°F or below. '
              'Without a fridge, buy them on the day you cook.'),
        _para(
            c,
            'Refrigerate leftovers within 2 hours, or 1 hour when it is above '
            '90°F. Eat them within 3 to 4 days.'),
        const _Link('Advice from FoodSafety.gov',
            'https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts'),
      ]),
      _Section(title: 'About this recipe', children: [
        _para(
            c,
            external
                ? 'From ${recipe.sourceName}, shown as published. It lists no '
                    'cost, nutrition or time, so BargainByte does not guess '
                    'them.'
                : 'Written for BargainByte. Costs and nutrition are worked out '
                    'from the ingredients. Times are estimates, and the recipe '
                    'has not had a formal kitchen test.'),
        if (recipe.difficulty != null)
          _para(
              c,
              'Easy means no stovetop or oven. With one of those, up to five '
              'steps is medium, and more takes practice.'),
        if (recipe.sourceUrl != null)
          _Link('Open the original on ${recipe.sourceName}', recipe.sourceUrl),
        if (recipe.updated case final date?) _para(c, 'Last checked $date.'),
        _para(
            c,
            'Housing rules on appliances vary. Check your license agreement '
            'before you bring one.'),
      ]),
    ]);
  }

  String _priceSource() {
    final months = [
      for (final item in recipe.items)
        if (catalogFoods[item.foodId]?.priceMonth case final month?) month,
    ]..sort();
    return months.isEmpty
        ? 'Package prices are our own estimates.'
        : 'Some prices are national averages from the Bureau of Labor '
            'Statistics (latest ${months.last}). The rest are our own '
            'estimates.';
  }

  static String _dollars(double amount) => '\$${amount.toStringAsFixed(2)}';
  static String _money(double cents) => _dollars(cents / 100);

  static Widget _para(BBColors c, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: BBText.body.copyWith(color: c.muted)),
      );

  static Widget _line(BBColors c, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(
              child: Text(label, style: BBText.body.copyWith(color: c.ink))),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: BBText.body.copyWith(color: c.muted)),
          ),
        ]),
      );
}

class _Ingredients extends StatelessWidget {
  const _Ingredients(
    this.recipe, {
    required this.factor,
    required this.servings,
    required this.onServings,
  });

  final Recipe recipe;
  final double factor;
  final int servings;

  /// Null when the recipe does not say how many it serves.
  final ValueChanged<int>? onServings;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final pantry = context.watch<BBAppState>().pantryFoods;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(c, 'Ingredients'),
        if (onServings case final change?)
          Row(children: [
            IconButton.outlined(
              tooltip: 'One serving less',
              icon: const Icon(Icons.remove_rounded, size: 20),
              onPressed: servings > 1 ? () => change(servings - 1) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                    '$servings ${servings == 1 ? 'serving' : 'servings'}',
                    style: BBText.bodyStrong.copyWith(color: c.ink)),
              ),
            ),
            IconButton.outlined(
              tooltip: 'One serving more',
              icon: const Icon(Icons.add_rounded, size: 20),
              onPressed: servings < _RecipePageState._maxServings
                  ? () => change(servings + 1)
                  : null,
            ),
          ]),
        if (factor != 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'The steps, times and pan sizes are for ${recipe.servings} '
              '${recipe.servings == 1 ? 'serving' : 'servings'}. More food '
              'takes longer to heat.',
              style: BBText.caption.copyWith(color: c.muted),
            ),
          ),
        const SizedBox(height: 8),
        for (final item in recipe.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                pantry.contains(item.foodId)
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 18,
                color: pantry.contains(item.foodId) ? c.good : c.muted,
                semanticLabel:
                    pantry.contains(item.foodId) ? 'In your pantry' : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${scaleAmount(item.text, factor)}'
                  '${item.optional ? ' (optional)' : ''}',
                  style: BBText.body.copyWith(color: c.ink),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 20),
        _heading(c, 'Equipment'),
        Text(
          recipe.category == EquipmentCategory.unknown
              ? 'Not listed. Read the steps before you start.'
              : [
                  if (recipe.equipmentLabels.isEmpty)
                    'No appliances'
                  else
                    recipe.equipmentLabels.join(', '),
                  if (recipe.optionalEquipment.isNotEmpty)
                    'Optional: ${recipe.optionalEquipment.map((e) => e.label.toLowerCase()).join(', ')}',
                  'Basic utensils: a bowl, a knife and a fork or spoon',
                ].join('\n'),
          style: BBText.body.copyWith(color: c.ink),
        ),
      ],
    );
  }
}

Widget _heading(BBColors c, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        header: true,
        child: Text(text, style: BBText.h2.copyWith(color: c.ink)),
      ),
    );

class _Method extends StatelessWidget {
  const _Method(this.recipe);

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(c, 'Steps'),
        if (recipe.method.isEmpty)
          Text('This source has no written steps.',
              style: BBText.body.copyWith(color: c.muted)),
        for (final (i, step) in recipe.method.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 28,
                child:
                    Text('${i + 1}', style: BBText.h3.copyWith(color: c.link)),
              ),
              Expanded(
                child:
                    Text(step.text, style: BBText.body.copyWith(color: c.ink)),
              ),
            ]),
          ),
        for (final (label, text) in [
          ('Tip', recipe.tip),
          ('Swap', recipe.swap),
        ])
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$label: ', style: BBText.bodyStrong),
                  TextSpan(text: text),
                ]),
                style: BBText.body.copyWith(color: c.muted),
              ),
            ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    this.initiallyOpen = false,
  });

  final String title;
  final List<Widget> children;
  final bool initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          initiallyExpanded: initiallyOpen,
          shape: const Border(),
          iconColor: c.muted,
          collapsedIconColor: c.muted,
          title: Text(title, style: BBText.h3.copyWith(color: c.ink)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedAlignment: Alignment.centerLeft,
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.url, {this.quiet = false});

  final String label;
  final String? url;

  /// For credits, which should not compete with the page.
  final bool quiet;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: quiet ? BBColors.of(context).muted : null,
          textStyle: quiet ? BBText.caption : null,
        ),
        onPressed: url == null ? null : () => launchUrl(Uri.parse(url!)),
        icon: Icon(Icons.open_in_new_rounded, size: quiet ? 14 : 16),
        label: Text(label),
      );
}
