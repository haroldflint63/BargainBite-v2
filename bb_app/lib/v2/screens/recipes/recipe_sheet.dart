import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../data/recipe_catalog.g.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/video_frame.dart';
import 'cook_screen.dart';
import 'log_meal_panel.dart';
import 'recipe_card.dart';
import 'recipe_image.dart';

/// The full recipe: facts first, then ingredients, steps and the sources.
class RecipeSheet extends StatelessWidget {
  const RecipeSheet({super.key, required this.recipe});

  final Recipe recipe;

  static Future<void> show(BuildContext context, Recipe recipe) {
    context.read<BBAppState>().markViewed(recipe.id);
    return Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecipeSheet(recipe: recipe),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final conflict = context.watch<BBAppState>().rules.conflict(recipe);
    final wide = MediaQuery.sizeOf(context).width >= BBBreakpoints.wide;
    final ingredients = _Ingredients(recipe);
    final method = _Method(recipe);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        title: Text('Recipe', style: BBText.h3.copyWith(color: c.ink)),
        actions: [FavoriteButton(recipe), const SizedBox(width: 12)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              _header(c, wide),
              const SizedBox(height: 16),
              if (conflict != null) _conflictNote(c, conflict),
              _facts(c),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, children: [
                if (recipe.method.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () => CookScreen.open(context, recipe),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start cooking'),
                  ),
                if (recipe.estimatedCost != null)
                  OutlinedButton.icon(
                    onPressed: () => LogMealPanel.show(context, recipe: recipe),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('I made this'),
                  ),
              ]),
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
              const SizedBox(height: 24),
              if (recipe.videoId != null) RecipeVideo(recipe),
              _details(c),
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
          const SizedBox(height: 12),
          _Link('Photo of a similar dish: $credit', recipe.photoPage),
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
    final cost = recipe.estimatedCost;
    final facts = [
      (
        'Cost per serving',
        cost == null ? 'Not listed' : 'About \$${cost.toStringAsFixed(2)}'
      ),
      ('Time', recipeTime(recipe)),
      ('Calories', _amount(recipe.calories, '')),
      ('Protein', _amount(recipe.proteinGrams, ' g')),
      ('Servings', _amount(recipe.servings, '')),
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

  static String _amount(int? value, String unit) =>
      value == null ? 'Not listed' : '$value$unit';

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
                '${_money(food.packCents * item.grams! / food.packGrams)} of a '
                '${_money(food.packCents.toDouble())} package',
              ),
          _para(
              c,
              'Estimates for the whole recipe, not store prices. '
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
        if (recipe.sourceUrl != null)
          _Link('Open the original on ${recipe.sourceName}', recipe.sourceUrl),
        if (recipe.updated case final date?) _para(c, 'Last updated $date.'),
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

  static String _money(double cents) => '\$${(cents / 100).toStringAsFixed(2)}';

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
  const _Ingredients(this.recipe);

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final pantry = context.watch<BBAppState>().pantry;
    bool have(RecipeIngredient item) =>
        pantry.any((p) => p.foodId != null && p.foodId == item.foodId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(c, 'Ingredients'),
        for (final item in recipe.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                have(item) ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 18,
                color: have(item) ? c.good : c.muted,
                semanticLabel: have(item) ? 'In your pantry' : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.optional ? '${item.text} (optional)' : item.text,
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

/// The YouTube player where the page can embed it, and a link everywhere.
class RecipeVideo extends StatefulWidget {
  const RecipeVideo(this.recipe, {super.key});

  final Recipe recipe;

  @override
  State<RecipeVideo> createState() => _RecipeVideoState();
}

class _RecipeVideoState extends State<RecipeVideo> {
  /// YouTube loads only when asked for.
  bool _playing = false;

  void _play() {
    if (canEmbedVideo) {
      setState(() => _playing = true);
    } else {
      launchUrl(Uri.parse(widget.recipe.videoUrl!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final recipe = widget.recipe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(c, 'Related video'),
        ClipRRect(
          borderRadius: BorderRadius.circular(BBTokens.r16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _playing
                ? videoFrame(recipe.videoId!, '${recipe.name} video')
                : _poster(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'By ${recipe.videoCreator ?? 'its YouTube creator'}. The video shows '
          'a similar dish, so follow the amounts and steps written here.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
        _Link('Open on YouTube', recipe.videoUrl),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _poster() => Material(
        color: BBTokens.matadorBlack,
        child: Semantics(
          button: true,
          label: 'Play video',
          child: InkWell(
            onTap: _play,
            child: Stack(fit: StackFit.expand, children: [
              Image.network(
                widget.recipe.videoThumbnailUrl!,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
              const Center(
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.play_arrow_rounded,
                      size: 36, color: Colors.black),
                ),
              ),
            ]),
          ),
        ),
      );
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
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.url);

  final String label;
  final String? url;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: url == null ? null : () => launchUrl(Uri.parse(url!)),
        icon: const Icon(Icons.open_in_new_rounded, size: 16),
        label: Flexible(child: Text(label)),
      );
}
