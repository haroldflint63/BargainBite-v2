import '../data/recipe.dart';
import '../data/recipe_catalog.g.dart';
import '../data/student_data.dart';
import 'bm25.dart';

/// A search request, split into what is wanted and what is ruled out.
///
/// Search by meaning hardly notices words such as "without": the recipes
/// closest to "no peanuts" are all made with peanuts. So code reads those
/// words, and they work like a filter.
class SearchRequest {
  factory SearchRequest(String text) => _Reader(text).read();

  SearchRequest._(this.wanted, Iterable<_Thing> ruledOut)
      : _equipment = {for (final t in ruledOut) ...t.equipment},
        _allergens = {for (final t in ruledOut) ...t.allergens},
        _foods = {
          for (final f in ruledOut.expand((t) => t.foods))
            Bm25.wordsIn(f).join(' '): f,
        },
        _diet = ruledOut.map((t) => t.diet).fold(
            Diet.any, (a, b) => a.index > b.index ? a : b), // the strictest
        _noHeat = ruledOut.any((t) => t.heat);

  /// The request without the part that rules something out. Empty when nothing
  /// else was asked for.
  final String wanted;

  /// What to compare the recipes with. Without anything [wanted], these are the
  /// only appliances the student has, so "only a kettle" puts kettle recipes
  /// first.
  String get ranking =>
      wanted.isEmpty ? _onlyHas.map((e) => e.label).join(' ') : wanted;

  final Set<Equipment> _equipment;
  final Set<Allergen> _allergens;

  /// As typed, by their words, so that "mushrooms" and "mushroom" are one.
  final Map<String, String> _foods;
  final Diet _diet;
  final bool _noHeat;

  late final _rules = FoodRules(
    equipment: {...Equipment.values}.difference(_equipment),
    diet: _diet,
    avoid: _allergens,
  );

  /// Empty when the request does not say "only".
  Set<Equipment> get _onlyHas =>
      _rules.equipment.length < _equipment.length ? _rules.equipment : const {};

  late final _foodWords = [for (final f in _foods.keys) f.split(' ')];

  /// Whether every word of [wanted] is in the name, summary, tags or
  /// ingredients. Beginnings of words count, because students are still typing.
  bool matches(Recipe r) {
    final text = '${r.name} ${r.summary ?? ''} ${r.tags.join(' ')} '
            '${r.ingredients.join(' ')}'
        .toLowerCase();
    final words = Bm25.wordsIn(text).toSet();
    return wanted.split(RegExp(r'\s+')).every((typed) =>
        text.contains(typed) || words.containsAll(Bm25.wordsIn(typed)));
  }

  /// Like every filter, this turns away a recipe with unknown facts.
  bool allows(Recipe r) {
    if ((_equipment.isNotEmpty || _allergens.isNotEmpty || _diet != Diet.any) &&
        !_rules.allows(r)) {
      return false;
    }
    if (_noHeat && (r.heated ?? true)) return false;
    return _foodWords.isEmpty ||
        !r.items.any((item) {
          final label = catalogFoods[item.foodId]?.label ?? '';
          final words = Bm25.wordsIn('${item.text} $label').toSet();
          return _foodWords.any(words.containsAll);
        });
  }

  /// Tells the student what is left out, or null when nothing is.
  String? get note {
    final parts = [
      if (_rules.equipment.isEmpty)
        'need an appliance'
      else if (_onlyHas.isNotEmpty)
        'need more than ${_list(_onlyHas.map(_named), 'and')}'
      else if (_equipment.isNotEmpty)
        'need ${_list(_equipment.map(_named), 'or')}',
      if (_noHeat) 'are heated',
      if (_diet != Diet.any) 'are not ${_diet.label.toLowerCase()}',
      if (_allergens.isNotEmpty || _foods.isNotEmpty)
        'list ${_list([
              for (final a in _allergens) a.label.toLowerCase(),
              ..._foods.values,
            ], 'or')}',
    ];
    if (parts.isEmpty) return null;
    return [
      'Leaves out recipes that ${_list(parts, 'or')}.',
      if (_allergens.isNotEmpty)
        'Only the listed ingredients are checked, so read the labels if you '
            'have an allergy.',
    ].join(' ');
  }

  static String _named(Equipment e) {
    final name = e.label.toLowerCase();
    return '${'aeiou'.contains(name[0]) ? 'an' : 'a'} $name';
  }

  static String _list(Iterable<String> items, String word) => items.length < 2
      ? items.join()
      : '${items.take(items.length - 1).join(', ')} $word ${items.last}';
}

/// Something that a request can rule out.
class _Thing {
  const _Thing({
    this.equipment = const {},
    this.allergens = const {},
    this.foods = const {},
    this.diet = Diet.any,
    this.heat = false,
    this.canBeOwned = false,
  });

  final Set<Equipment> equipment;
  final Set<Allergen> allergens;

  /// Compared with the words of each ingredient.
  final Set<String> foods;
  final Diet diet;
  final bool heat;

  /// Whether a student can say "I only have" about it.
  final bool canBeOwned;
}

const _milk = _Thing(allergens: {Allergen.milk});
const _wheat = _Thing(allergens: {Allergen.wheat});
const _vegetarian = _Thing(diet: Diet.vegetarian);

const _appliances = {
  'fridge': Equipment.fridge,
  'mini fridge': Equipment.fridge,
  'refrigerator': Equipment.fridge,
  'microwave': Equipment.microwave,
  'kettle': Equipment.kettle,
  'electric kettle': Equipment.kettle,
  'blender': Equipment.blender,
  'rice cooker': Equipment.riceCooker,
  'air fryer': Equipment.airFryer,
  'stove': Equipment.stovetop,
  'stovetop': Equipment.stovetop,
  'hot plate': Equipment.stovetop,
  'oven': Equipment.oven,
  'toaster oven': Equipment.oven,
};

/// No recipe needs these. "Only a toaster" still says what is missing.
const _otherAppliances = {
  'toaster', 'waffle iron', 'waffle maker', 'slow cooker', 'crockpot', //
  'instant pot', 'pressure cooker', 'food processor', 'sandwich maker',
};

/// What can follow "no". Every other food in the recipes counts as well.
final _things = <String, _Thing>{
  for (final MapEntry(key: name, value: e) in _appliances.entries)
    name: _Thing(equipment: {e}, canBeOwned: true),
  for (final name in _otherAppliances) name: const _Thing(canBeOwned: true),
  for (final (thing, names) in const [
    (_Thing(equipment: {Equipment.oven}), ['bake', 'baking']),
    (_Thing(equipment: {Equipment.stovetop, Equipment.oven}), ['kitchen']),
    (_Thing(equipment: {...Equipment.values}), ['appliance', 'equipment']),
    (_Thing(heat: true), ['cook', 'cooking', 'heat', 'heating']),
    (_milk, ['milk', 'dairy', 'lactose', 'cheese']),
    (_wheat, ['wheat', 'gluten', 'flour']),
    (_Thing(allergens: {Allergen.egg}), ['egg']),
    (_Thing(allergens: {Allergen.soy}), ['soy']),
    (_Thing(allergens: {Allergen.sesame}), ['sesame']),
    (_Thing(allergens: {Allergen.peanuts}), ['peanut', 'peanut butter']),
    (
      _Thing(allergens: {Allergen.treenuts}),
      ['tree nut', 'cashew', 'pecan', 'pistachio', 'hazelnut'],
    ),
    (_Thing(allergens: {Allergen.peanuts, Allergen.treenuts}), ['nut']),
    (_Thing(allergens: {Allergen.fish}), ['fish']),
    (
      _Thing(allergens: {Allergen.shellfish}),
      ['shellfish', 'shrimp', 'crab', 'lobster'],
    ),
    (_Thing(allergens: {Allergen.fish, Allergen.shellfish}), ['seafood']),
    (_Thing(allergens: {...Allergen.values}), ['allergen']),
    (_vegetarian, ['meat']),
    (_Thing(foods: {'beef', 'pork', 'lamb'}), ['red meat']),
    (_Thing(foods: {'pork', 'bacon', 'ham'}), ['pork']),
    (_Thing(foods: {'bacon'}), ['bacon']),
    (_Thing(foods: {'ham'}), ['ham']),
    (_Thing(foods: {'chicken', 'turkey'}), ['poultry']),
    (_Thing(foods: {'blueberries', 'strawberries'}), ['berry']),
    (_Thing(foods: {'sugar', 'honey', 'syrup'}), ['sugar']),
    (_Thing(foods: {'mayonnaise'}), ['mayo']),
    (
      _Thing(foods: {'hot sauce', 'sriracha', 'chili powder', 'kimchi'}),
      ['spicy', 'spicy food'],
    ),
  ])
    for (final name in names) name: thing,
};

/// These rule something out without a "no" in front.
const _alone = <String, _Thing>{
  'vegan': _Thing(diet: Diet.vegan),
  'plant based': _Thing(diet: Diet.vegan),
  'vegetarian': _vegetarian,
  'meatless': _vegetarian,
  'eggless': _Thing(allergens: {Allergen.egg}),
  'flourless': _wheat,
  'celiac': _wheat,
  'coeliac': _wheat,
  'non dairy': _milk,
};

final _no = [
  'no', 'without', 'not', 'nothing', 'nothing with', 'neither', //
  'avoid', 'avoiding', 'skip', 'minus', 'except', 'hate', 'dislike', 'lack',
  'free of', 'free from', 'other than', 'instead of', 'anything but',
  'allergic to', 'allergy to', 'intolerant to', 'ran out of',
  'refuse to eat',
  for (final not in const [
    "don't", 'dont', 'do not', "doesn't", 'doesnt', 'does not', //
    "can't", 'cant', 'cannot', "won't", 'wont',
  ])
    for (final verb in const [
      '', ' have', ' own', ' use', ' need', ' require', ' contain', ' eat', //
      ' like', ' want', ' feel like',
    ])
      '$not$verb',
];

const _only = ['only', 'just', 'all i have is'];

/// Words between "without" and the thing, as in "without using an oven".
const _between = {
  'a', 'an', 'any', 'the', 'my', 'access', 'to', 'using', 'use', 'of', 'with',
  'having', 'have', 'has', 'own', 'needing', 'added', 'extra', 'more', 'too', //
};

/// Words that only lead to the ruled out part, as in "that has no eggs".
const _leading = {
  'i', "i'm", 'im', 'am', "i've", 'ive', 'we', "we're", 'have', 'has', 'got',
  'that', 'which', 'is', 'are', 'do', 'does', 'can', 'use', 'using', 'uses',
  'need', 'needs', 'made', 'contains', 'but', 'and', 'so', 'with', 'my', 'a',
  'an', 'the', 'in', 'severe', ',', //
};

/// Belongs to the food before it: "no tomato sauce", "no dairy products".
const _partOfFood = {
  'sauce', 'chips', 'powder', 'juice', 'oil', 'butter', 'milk', 'seeds', //
  'product', 'products',
};

/// "Dairy-free", "nut allergy"
const _ruledOutAfter = {
  'free', 'allergy', 'allergies', 'allergic', 'intolerant', 'intolerance', //
};

const _closing = {
  'needed', 'required', 'necessary', 'please', 'diet', 'disease', //
};

/// A request with only these words wants any recipe.
const _anyRecipe = {
  'recipe', 'food', 'meal', 'dish', 'idea', 'dorm', 'anything', 'everything',
  'all', 'show', 'find', 'eat', 'cook', 'cooking', //
};

/// Words in the names of foods that are not a food by themselves.
const _describing = {
  'all', 'baby', 'baked', 'baking', 'black', 'boneless', 'breast', 'brown',
  'canned', 'cooked', 'diced', 'dried', 'english', 'fat', 'fillet', 'firm',
  'flake', 'fresh', 'frozen', 'grain', 'grated', 'greek', 'green', 'ground',
  'hot', 'instant', 'jarred', 'lean', 'long', 'low', 'mixed', 'nonfat',
  'paste', 'pink', 'plain', 'pouch', 'powder', 'protein', 'purpose', 'red',
  'refried', 'ripe', 'roasted', 'rolled', 'russet', 'semisweet', 'shelled',
  'shredded', 'sliced', 'sweet', 'thin', 'unsweetened', 'vegetable',
  'vegetarian', 'water', 'white', 'whole', 'yellow', '2', '90', //
};

final _foodLabels = [
  for (final f in catalogFoods.values) Bm25.wordsIn(f.label).toSet()
];

/// Goes through a request word by word.
///
/// Every method that takes a position returns the position to go on from, or
/// null when it found nothing there.
class _Reader {
  _Reader(String text)
      : _text = text.trim().toLowerCase(),
        _words = [
          for (final m in RegExp(r"[a-z0-9]+(?:'[a-z]+)?|[,/&+]").allMatches(
              text
                  .toLowerCase()
                  .replaceAll('’', "'")
                  .replaceAll('w/o', 'without')))
            m[0]!
        ];

  final String _text;
  final List<String> _words;
  final _kept = <String>[];
  final _ruledOut = <_Thing>[];

  /// The appliances after "only", or null without that word.
  Set<Equipment>? _onlyHas;

  SearchRequest read() {
    for (var i = 0; i < _words.length;) {
      final next = _owned(i) ?? _without(i) ?? _oneWord(i);
      if (next == null) {
        _kept.add(_words[i++]);
        continue;
      }
      while (_kept.isNotEmpty && _leading.contains(_kept.last)) {
        _kept.removeLast();
      }
      i = _skip(next, _closing);
    }
    if (_onlyHas case final has?) {
      has.addAll(_takeAppliances());
      _ruledOut.add(_Thing(equipment: {...Equipment.values}.difference(has)));
    }
    if (_ruledOut.isEmpty) return SearchRequest._(_text, const []);
    final wanted =
        _kept.skipWhile(_leading.contains).where((w) => w != ',').join(' ');
    final any = Bm25.wordsIn(wanted).every(_anyRecipe.contains);
    return SearchRequest._(any ? '' : wanted, _ruledOut);
  }

  String? _word(int i) => i < _words.length ? _words[i] : null;

  /// "Not vegan" and "not just a microwave" rule nothing out.
  bool get _negated => const {'non', 'not'}.contains(_kept.lastOrNull);

  int _skip(int i, Set<String> words) {
    while (words.contains(_word(i))) {
      i++;
    }
    return i;
  }

  int? _phrase(int i, Iterable<String> phrases) {
    int? end;
    for (final phrase in phrases) {
      final length = phrase.split(' ').length;
      if (_words.skip(i).take(length).join(' ') == phrase) {
        end = i + length > (end ?? 0) ? i + length : end;
      }
    }
    return end;
  }

  /// "no oven", "without milk, eggs or nuts"
  int? _without(int i) {
    final start = _phrase(i, _no);
    if (start == null) return null;
    final found = _listAt(start, afterNo: _words[i] == 'no');
    if (found == null) return null;
    _ruledOut.addAll(found.$1);
    return found.$2;
  }

  /// "dairy-free", "vegan"
  int? _oneWord(int i) {
    final end = _phrase(i, _alone.keys);
    if (end != null && !_negated) {
      _ruledOut.add(_alone[_words.sublist(i, end).join(' ')]!);
      return end;
    }
    final found = _thingAt(i);
    if (found == null || !_ruledOutAfter.contains(_word(found.$2))) return null;
    _ruledOut.add(found.$1);
    return found.$2 + 1;
  }

  /// "only a microwave", "microwave only"
  int? _owned(int i) {
    if (_negated) return null;
    final start = _phrase(i, _only);
    final found = _listAt(start ?? i);
    if (found == null) return null;
    final (things, end) = found;
    if (start == null && _word(end) != 'only') return null;
    final owned = things.where((t) => t.canBeOwned);
    if (owned.isEmpty) return null;
    (_onlyHas ??= {}).addAll(owned.expand((t) => t.equipment));
    return start == null ? end + 1 : end;
  }

  /// In "kettle only, fridge" the student has both. This takes appliances out
  /// of the words that were kept.
  Set<Equipment> _takeAppliances() {
    final found = <Equipment>{};
    for (var i = 0; i < _kept.length;) {
      final here = _thingAt(i, _kept);
      if (here == null || !here.$1.canBeOwned) {
        i++;
        continue;
      }
      found.addAll(here.$1.equipment);
      _kept.removeRange(i, here.$2);
    }
    return found;
  }

  /// One thing, or several as in "milk, eggs or nuts".
  (List<_Thing>, int)? _listAt(int i, {bool afterNo = false}) {
    final first = _thingAt(_skip(i, _between));
    if (first == null) return null;
    final things = [first.$1];
    final afterComma = <_Thing>[];
    var end = _skip(first.$2, _partOfFood);
    var j = end;
    while (true) {
      final comma = _word(j) == ',';
      if (comma) j++;
      final word = _word(j);
      final joined = const {'or', 'and', 'nor', '/', '&', '+'}.contains(word);
      if (joined) j++;
      if (!comma && !joined) break;
      // "No stove and a microwave" has a microwave.
      if (afterNo && word == 'and' && {'a', 'an', 'my'}.contains(_word(j))) {
        break;
      }
      final next = _thingAt(_skip(j, {..._between, 'no', 'without'}));
      if (next == null) break;
      afterComma.add(next.$1);
      j = _skip(next.$2, _partOfFood);
      // "No oven, rice" asks for rice, but "no milk, eggs" names two allergens.
      final allergens = j == _words.length &&
          [...things, ...afterComma].every((t) => t.allergens.isNotEmpty);
      if (joined || allergens) {
        things.addAll(afterComma);
        afterComma.clear();
        end = j;
      }
    }
    return (things, end);
  }

  /// The longest known thing here, and the position after it.
  (_Thing, int)? _thingAt(int i, [List<String>? from]) {
    final all = from ?? _words;
    for (final length in const [3, 2, 1]) {
      if (i + length > all.length) continue;
      final typed = all.sublist(i, i + length);
      final words = [for (final w in typed) ...Bm25.wordsIn(w)];
      if (words.length < length) continue;
      if (_things[words.join(' ')] case final thing?) {
        return (thing, i + length);
      }
      if (length == 1 && _describing.contains(words.first)) continue;
      if (_foodLabels.any((label) => label.containsAll(words))) {
        return (_Thing(foods: {typed.join(' ')}), i + length);
      }
    }
    return null;
  }
}
