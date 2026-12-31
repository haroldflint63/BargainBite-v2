import '../data/money.dart';

/// A kind of number that an answer may only copy from a tool.
enum Unit {
  grams('grams', r'(\d+(?:\.\d+)?)\s?(?:g|grams?)\b'),
  calories('calories', r'(\d[\d,]*)\s?(?:k?cal|calories)\b'),
  degrees('_f', r'(\d+)\s?(?:°\s?F?|degrees|F\b)'),
  percent('_percent', r'(\d+(?:\.\d+)?)\s?(?:%|percent)'),
  minutes('minutes', r'(\d+)[- ]?(?:minutes?|mins?)\b');

  const Unit(this._field, this._pattern);

  /// How the names of tool fields with this unit end.
  final String _field;
  final String _pattern;

  Iterable<({double value, String text})> within(String text) sync* {
    for (final m in RegExp(_pattern).allMatches(text)) {
      yield (
        value: double.parse(m[1]!.replaceAll(',', '')),
        text: m[0]!.trim(),
      );
    }
  }
}

/// Everything the tools returned and the student said, in a form that an
/// answer can be checked against.
class Facts {
  /// Amounts that are not the price of one named thing, in cents.
  final Set<int> _amounts = {};

  /// Prices in cents by the lower-case name of the meal, recipe or grocery.
  final Map<String, Set<int>> prices = {};

  final Map<Unit, Set<double>> _numbers = {for (final u in Unit.values) u: {}};
  final _text = StringBuffer();

  /// Whether the alert service answered. False when nobody asked.
  bool alertsKnown = false;
  bool satelliteKnown = false;

  /// Everything as lower-case text.
  String get text => _text.toString();

  bool isGeneralAmount(int cents) => _amounts.contains(cents);
  bool hasAmount(int cents) =>
      _amounts.contains(cents) || prices.values.any((p) => p.contains(cents));

  /// Half a unit apart is rounding.
  bool hasNumber(Unit unit, double value) =>
      _numbers[unit]!.any((known) => (known - value).abs() <= 0.5);

  void addText(String text) {
    _amounts.addAll(amountsIn(text));
    for (final unit in Unit.values) {
      _numbers[unit]!.addAll(unit.within(text).map((n) => n.value));
    }
    _text.writeln(text.toLowerCase());
  }

  static const _nameFields = ['name', 'eat_at', 'cook_in_dorm'];

  /// Adds what a tool returned. [owner] names the thing the fields describe.
  void addTool(Object? data, {String? owner}) {
    switch (data) {
      case final Map<String, dynamic> map:
        if (map.containsKey('alerts')) alertsKnown = map['alerts'] is List;
        if (map['satellite_sunlight'] is Map) satelliteKnown = true;
        final name =
            _nameFields.map((f) => map[f]).whereType<String>().firstOrNull ??
                owner;
        for (final MapEntry(:key, :value) in map.entries) {
          if (value is num) {
            _addNumber(key, value, name);
          } else {
            // A recipe keeps its cost one level below its name.
            addTool(value, owner: key == 'per_serving' ? name : null);
          }
        }
      case final List<dynamic> list:
        for (final item in list) {
          addTool(item);
        }
      case final String text:
        addText(text);
    }
  }

  void _addNumber(String field, num value, String? name) {
    if (field.endsWith('_usd')) {
      final cents = (value * 100).round();
      final known = name == null
          ? _amounts
          : prices.putIfAbsent(name.toLowerCase(), () => {});
      known.add(cents);
      return;
    }
    for (final unit in Unit.values) {
      if (field.endsWith(unit._field)) {
        _numbers[unit]!.add(value.toDouble());
      }
    }
  }
}
