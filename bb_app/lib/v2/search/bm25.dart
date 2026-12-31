import 'dart:math';

/// Keyword ranking with the BM25 formula. A word counts for more when few
/// documents have it, and for less each time it repeats.
class Bm25<T> {
  Bm25(this._items, String Function(T) toText) {
    for (final item in _items) {
      final words = wordsIn(toText(item));
      final counts = <String, int>{};
      for (final w in words) {
        counts[w] = (counts[w] ?? 0) + 1;
      }
      _counts.add(counts);
      _lengths.add(words.length);
      for (final w in counts.keys) {
        _having[w] = (_having[w] ?? 0) + 1;
      }
    }
  }

  // The usual values from the literature. They were not tuned on our queries.
  static const _saturation = 1.2;
  static const _lengthWeight = 0.75;

  static const _ignored = {
    'a', 'an', 'and', 'any', 'are', 'can', 'do', 'for', 'from', 'give', 'have',
    'i', 'in', 'is', 'it', 'make', 'me', 'my', 'of', 'on', 'or', 'recipe',
    'some', 'something', 'that', 'the', 'to', 'want', 'what', 'with', 'you', //
  };

  final List<T> _items;
  final _counts = <Map<String, int>>[];
  final _lengths = <int>[];
  final _having = <String, int>{};

  /// Lowercase words without plural endings: "Two Berries" is two, berry.
  static List<String> wordsIn(String text) => [
        for (final m in RegExp('[a-z0-9]+').allMatches(text.toLowerCase()))
          if (!_ignored.contains(m[0])) _singular(m[0]!),
      ];

  static final _es = RegExp(r'(o|ch|sh|x|ss)es$');

  /// One form for one and many. It need not be a real word: "smoothie" and
  /// "smoothies" both become "smoothy".
  static String _singular(String w) {
    String without(int letters) => w.substring(0, w.length - letters);
    if (w.length < 4 || w.endsWith('ss')) return w;
    if (w.length > 4 && w.endsWith('ies')) return '${without(3)}y';
    if (w.endsWith('ie')) return '${without(2)}y';
    if (_es.hasMatch(w)) return without(2);
    return w.endsWith('s') ? without(1) : w;
  }

  /// Items that share a word with [query], best first.
  List<T> search(String query) {
    final words = wordsIn(query).toSet();
    final average = _lengths.fold(0, (a, b) => a + b) / max(1, _items.length);
    final scores = <int, double>{};
    for (var i = 0; i < _items.length; i++) {
      var score = 0.0;
      for (final w in words) {
        final count = _counts[i][w];
        if (count == null) continue;
        final having = _having[w]!;
        final rarity = log(1 + (_items.length - having + 0.5) / (having + 0.5));
        score += rarity *
            count *
            (_saturation + 1) /
            (count +
                _saturation *
                    (1 -
                        _lengthWeight +
                        _lengthWeight * _lengths[i] / average));
      }
      if (score > 0) scores[i] = score;
    }
    final order = scores.keys.toList()
      ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
    return [for (final i in order) _items[i]];
  }
}
