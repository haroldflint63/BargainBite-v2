import 'package:bb_app/v2/data/amounts.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:flutter_test/flutter_test.dart';

/// The amount at the start of [text], in teaspoons for spoons and cups.
(double, String) _read(String text) {
  final match =
      RegExp(r'^(?:about )?(?:(\d+)(?= |$))? ?(?:(\d+)/(\d+))? ?(\w+)')
          .firstMatch(text)!;
  final amount = double.parse(match[1] ?? '0') +
      (match[2] == null ? 0 : int.parse(match[2]!) / int.parse(match[3]!));
  return switch (match[4]!) {
    'cup' || 'cups' => (amount * 48, 'teaspoon'),
    'tablespoon' || 'tablespoons' => (amount * 3, 'teaspoon'),
    'teaspoon' || 'teaspoons' => (amount, 'teaspoon'),
    'pinch' || 'pinches' || 'handful' || 'handfuls' => (amount, 'pinch'),
    _ => (amount, 'other'),
  };
}

void main() {
  test('amounts are written the way recipes write them', () {
    for (final (text, factor, expected) in [
      ('1/2 cup rolled oats', 3.0, '1 1/2 cups rolled oats'),
      ('2 large eggs, beaten', 0.5, '1 large egg, beaten'),
      ('1 romaine leaf', 2.0, '2 romaine leaves'),
      ('2 medium russet potatoes, diced', 0.5, '1 medium russet potato, diced'),
      ('1 mango, peeled and cubed', 2.0, '2 mangoes, peeled and cubed'),
      ('1/4 cup honey', 0.5, '2 tablespoons honey'),
      ('3/4 cup water', 0.5, '6 tablespoons water'),
      ('1 tablespoon soy sauce', 0.5, '1 1/2 teaspoons soy sauce'),
      ('2 teaspoons honey', 2.0, '4 teaspoons honey'),
      ('2 teaspoons honey', 3.0, '2 tablespoons honey'),
      ('2 tablespoons olive oil', 2.0, '1/4 cup olive oil'),
      ('1/4 teaspoon salt', 0.25, '1 pinch salt'),
      ('1 pinch salt', 0.5, '1 pinch salt'),
      ('1/3 block firm tofu', 0.5, '1/6 block firm tofu'),
      ('1/4 avocado, sliced', 0.25, 'about 1/8 avocado, sliced'),
      (
        '1 pouch rice (about 9 ounces)',
        2.0,
        '2 pouches rice (about 9 ounces each)'
      ),
      (
        '2 salmon fillets, about 5 ounces each',
        0.5,
        '1 salmon fillet, about 5 ounces'
      ),
      ('Salt, to taste', 4.0, 'Salt, to taste'),
      ('1/2 cup rolled oats', 1.0, '1/2 cup rolled oats'),
    ]) {
      expect(scaleAmount(text, factor), expected, reason: '$text × $factor');
    }
  });

  test('every ingredient keeps its proportion at every serving size', () {
    for (final recipe in SampleRecipes.all) {
      for (var servings = 1; servings <= 12; servings++) {
        final factor = servings / recipe.servings!;
        for (final item in recipe.items) {
          final text = scaleAmount(item.text, factor);
          expect(text, isNot(contains('  ')), reason: item.text);
          if (!item.text.startsWith(RegExp(r'\d'))) {
            expect(text, item.text);
            continue;
          }
          final (before, unit) = _read(item.text);
          final (after, newUnit) = _read(text);
          if (unit == 'pinch' || newUnit == 'pinch') continue;
          expect(newUnit, unit, reason: text);
          final off = (after - before * factor).abs() / (before * factor);
          expect(off < 0.041 || text.startsWith('about '), isTrue,
              reason: '${item.text} × $factor is not $text');
          // The worst case is a sixth of a teaspoon, written as "about 1/8".
          if (before * factor > 1 / 8) {
            expect(off, lessThan(0.26), reason: '$text for ${item.text}');
          }
        }
      }
    }
  });
}
