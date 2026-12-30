import 'recipe.dart';
import 'recipe_catalog.g.dart';

/// Words that say how a food is packed or prepared, not what it is.
const _descriptions = {
  'all', 'baby', 'boneless', 'canned', 'cooked', 'diced', 'dried', 'fat', //
  'firm', 'flake', 'fresh', 'frozen', 'grain', 'grated', 'ground', 'in',
  'instant', 'jarred', 'juice', 'lean', 'long', 'low', 'microwave', 'nonfat',
  'pink', 'plain', 'pouch', 'purpose', 'red', 'ripe', 'roasted', 'rolled',
  'russet', 'semisweet', 'shelled', 'shredded', 'sliced', 'thin',
  'unsweetened', 'vegetarian', 'water', 'wheat', 'whole', 'yellow',
};

/// Words that may follow the name of a food, as in "eggs 12 ct".
const _endings = {
  'bag', 'box', 'bunch', 'can', 'cheese', 'count', 'ct', 'dozen', 'ea', //
  'each', 'g', 'gal', 'gallon', 'half', 'jar', 'kg', 'large', 'lb', 'lg',
  'medium', 'ml', 'organic', 'oz', 'pack', 'pk', 'small', 'xl',
};

/// These are not dairy, so "milk" and "butter" would be the wrong match.
final _plantBased = RegExp(
    r'\b(almond|cashew|oat|rice|nut|hemp|vegan|plant)\w* (milk|butter)\b');

List<String> _words(String text) => [
      for (final m in RegExp('[a-z]+').allMatches(text.toLowerCase()))
        _singular(m[0]!),
    ];

String _singular(String word) => word.endsWith('oes')
    ? word.substring(0, word.length - 2)
    : word.length > 3 && word.endsWith('s') && !word.endsWith('ss')
        ? word.substring(0, word.length - 1)
        : word;

final _known = [
  for (final food in catalogFoods.values)
    if (food.packCents > 0) (food: food, words: _words(food.label).toSet()),
];

/// The labels of all ingredients named in the sentences of [text].
Set<String> foodsIn(String text) {
  final words = _words(text);
  return {
    for (var length = 1; length <= 3; length++)
      for (var start = 0; start + length <= words.length; start++)
        if (foodNamed(words.sublist(start, start + length).join(' '))
            case final food?)
          food.label,
  };
}

/// The ingredient that [text] names, such as "Bush's Black Beans 15 oz", or
/// null when nothing fits well.
Food? foodNamed(String text) {
  final words = _words(text);
  while (words.isNotEmpty && _endings.contains(words.last)) {
    words.removeLast();
  }
  if (words.isEmpty) return null;
  Food? best;
  var bestScore = 0;
  for (final (:food, words: label) in _known) {
    // "Lemon juice" needs both words. "Peaches in juice" needs only one.
    final needed = label.contains('in') || label.length > 2
        ? label.difference(_descriptions)
        : label.where((w) => w == 'juice' || !_descriptions.contains(w));
    // The last word says what a food is: "egg noodles" are not eggs.
    if (needed.isEmpty ||
        !needed.contains(words.last) ||
        !needed.every(words.contains)) {
      continue;
    }
    if (needed.length == 1 && _plantBased.hasMatch(text.toLowerCase())) {
      continue;
    }
    final score = needed.length * 10 + label.where(words.contains).length;
    if (score > bestScore) {
      best = food;
      bestScore = score;
    }
  }
  return best;
}
