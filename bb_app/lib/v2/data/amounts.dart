/// Changes the amounts in a recipe for another number of servings.
library;

/// Words for a measure, with their plural.
const _measures = {
  'block': 'blocks',
  'can': 'cans',
  'clove': 'cloves',
  'cup': 'cups',
  'handful': 'handfuls',
  'large handful': 'large handfuls',
  'ounce': 'ounces',
  'pack': 'packs',
  'pinch': 'pinches',
  'pouch': 'pouches',
  'pound': 'pounds',
  'scoop': 'scoops',
  'slice': 'slices',
  'tablespoon': 'tablespoons',
  'teaspoon': 'teaspoons',
};

const _spoons = {'cup', 'tablespoon', 'teaspoon'};

/// Nobody measures half a pinch.
const _whole = {'pinch', 'handful', 'large handful'};

const _fractions = [
  (0.0, ''),
  (1 / 8, '1/8'),
  (1 / 6, '1/6'),
  (1 / 4, '1/4'),
  (1 / 3, '1/3'),
  (3 / 8, '3/8'),
  (1 / 2, '1/2'),
  (5 / 8, '5/8'),
  (2 / 3, '2/3'),
  (3 / 4, '3/4'),
  (5 / 6, '5/6'),
  (7 / 8, '7/8'),
  (1.0, ''),
];

/// An amount rounded by less than this is not called "about".
const _close = 0.04;

final _amount = RegExp(r'^(?:(\d+) )?(\d+)/(\d+) |^(\d+) ');

/// [text] for [factor] times as much: "1/2 cup oats" becomes "1 1/2 cups oats"
/// when [factor] is 3. Text that does not start with a number stays as it is.
String scaleAmount(String text, double factor) {
  final match = _amount.firstMatch(text);
  if (match == null || factor == 1) return text;
  final written = match[4] != null
      ? double.parse(match[4]!)
      : double.parse(match[1] ?? '0') +
          int.parse(match[2]!) / int.parse(match[3]!);
  final rest = text.substring(match.end);
  final amount = written * factor;

  for (final MapEntry(key: one, value: many) in _measures.entries) {
    for (final word in [many, one]) {
      if (rest.startsWith('$word ')) {
        return _measured(amount, one, rest.substring(word.length + 1));
      }
    }
  }
  // Counted food, such as "2 large eggs, beaten". The noun comes before the
  // first comma or bracket.
  final end = RegExp(r',| \(|$').firstMatch(rest)!.start;
  final noun = _inNumber(rest.substring(0, end), amount > 1);
  return '${_number(amount)} $noun${_each(rest.substring(end), amount > 1)}';
}

String _measured(double amount, String unit, String food) {
  var value = amount;
  var measure = unit;
  if (measure == 'cup' && !_fitsCup(value)) {
    (value, measure) = (value * 16, 'tablespoon');
  }
  if (measure == 'tablespoon' && value < 1 - _close) {
    (value, measure) = (value * 3, 'teaspoon');
  }
  if (measure == 'teaspoon' &&
      (value >= 6 || value >= 3 && _isWhole(value * 2 / 3))) {
    (value, measure) = (value / 3, 'tablespoon');
  }
  if (measure == 'tablespoon' && value >= 4 && _fitsCup(value / 16)) {
    (value, measure) = (value / 16, 'cup');
  }
  if (measure == 'teaspoon' && value < 1 / 8 - 0.01) {
    (value, measure) = (1, 'pinch');
  }
  if (_whole.contains(measure)) value = value.roundToDouble().clamp(1, 99);
  final number = _number(value, spoon: _spoons.contains(measure));
  return '$number ${value > 1 ? _measures[measure] : measure} '
      '${_each(food, value > 1)}';
}

/// Whether a set of measuring cups can measure this.
bool _fitsCup(double cups) =>
    cups >= 1 ||
    const [1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4]
        .any((size) => (size - cups).abs() < size * _close);

bool _isWhole(double value) => (value - value.round()).abs() < _close;

/// The size of one package or fillet, such as "(about 9 ounces)", with "each"
/// when there are several.
String _each(String text, bool several) => several && !text.contains(' each')
    ? text.replaceFirstMapped(
        RegExp(r'\((about [^)]+)\)'), (m) => '(${m[1]} each)')
    : several
        ? text
        : text.replaceFirst(' each', '');

/// [value] as people write it in a recipe, such as "1 1/2". No set of spoons
/// has a sixth.
String _number(double value, {bool spoon = false}) {
  var units = value.floor();
  var (shown, fraction) = _fractions
      .where((f) => !(spoon && f.$2.endsWith('/6')) && f.$1 + units > 0)
      .map((f) => (units + f.$1, f.$2))
      .reduce((a, b) => (a.$1 - value).abs() <= (b.$1 - value).abs() ? a : b);
  if (value >= 10) (shown, fraction) = (value.roundToDouble(), '');
  if (fraction.isEmpty) units = shown.round();
  final text = [if (units > 0) '$units', if (fraction != '') fraction];
  final about = (shown - value).abs() < value * _close ? '' : 'about ';
  return about + text.join(' ');
}

const _irregular = {
  'leaf': 'leaves',
  'mango': 'mangoes',
  'potato': 'potatoes',
  'tomato': 'tomatoes',
};

/// [food] with its last word, the noun, in the singular or plural.
String _inNumber(String food, bool plural) {
  final space = food.lastIndexOf(' ') + 1;
  final noun = food.substring(space);
  final one = _irregular.entries
          .where((e) => e.value == noun)
          .map((e) => e.key)
          .firstOrNull ??
      (noun.endsWith('s') ? noun.substring(0, noun.length - 1) : noun);
  return food.substring(0, space) +
      (plural ? _irregular[one] ?? '${one}s' : one);
}
