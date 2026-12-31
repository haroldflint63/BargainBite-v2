/// Things that happen a number of times. The names are saved, so keep them.
enum UsageCount {
  searches('Recipe searches'),
  emptySearches('Searches that found nothing'),
  equipmentFilters('Equipment filters used'),
  saves('Recipes saved'),
  plannedMeals('Meals added to the plan'),
  videos('Cooking videos started'),
  groceryPlans('Grocery plans made'),
  liked('Suggestions liked'),
  disliked('Suggestions disliked'),
  answers('Assistant answers'),
  correctedAnswers('Answers sent back by a check'),
  fallbackAnswers('Answers written without the model');

  const UsageCount(this.label);

  final String label;
}

/// Things that take time. The names are saved, so keep them.
enum UsageTime {
  firstScreen('Opening BargainByte'),
  campusData('Loading weather and campus data'),
  recipeSearch('Searching recipes by meaning'),
  answer('Getting an assistant answer'),
  recipeFound('From a search or filter to opening a recipe');

  const UsageTime(this.label);

  final String label;
}

/// Counts how the app is used, for the student and for testing.
///
/// This is not analytics: the numbers are kept with the student's other data
/// on the device, nothing sends them, and deleting that data clears them. They
/// never include what was typed, searched or eaten.
class Usage {
  Usage();

  /// How many times are kept for each [UsageTime].
  static const _kept = 20;

  /// Longer than this, the student was doing something else.
  static const _longest = Duration(minutes: 10);

  final _counts = <UsageCount, int>{};
  final _times = <UsageTime, List<int>>{};
  final _running = <UsageTime, Stopwatch>{};

  bool get isEmpty => _counts.isEmpty && _times.isEmpty;

  int of(UsageCount what) => _counts[what] ?? 0;

  /// The middle one of the last times, and how many there are.
  ({int medianMs, int times})? timeOf(UsageTime what) {
    final sorted = [...?_times[what]]..sort();
    return sorted.isEmpty
        ? null
        : (medianMs: sorted[sorted.length ~/ 2], times: sorted.length);
  }

  void add(UsageCount what) => _counts[what] = of(what) + 1;

  void addTime(UsageTime what, Duration time) {
    if (time > _longest) return;
    final times = _times[what] ??= [];
    times.add(time.inMilliseconds);
    if (times.length > _kept) times.removeAt(0);
  }

  /// Starts timing [what], unless it already is.
  void start(UsageTime what) => _running[what] ??= Stopwatch()..start();

  /// Saves the time since [start]. Does nothing if there was none.
  void stop(UsageTime what) {
    final watch = _running.remove(what);
    if (watch != null) addTime(what, watch.elapsed);
  }

  void cancel(UsageTime what) => _running.remove(what);

  void clear() {
    _counts.clear();
    _times.clear();
    _running.clear();
  }

  Map<String, dynamic> toJson() => {
        for (final MapEntry(:key, :value) in _counts.entries) key.name: value,
        for (final MapEntry(:key, :value) in _times.entries)
          '${key.name}_ms': value,
      };

  void restore(Object? saved) {
    if (saved is! Map) return;
    for (final what in UsageCount.values) {
      if (saved[what.name] case final int count) _counts[what] = count;
    }
    for (final what in UsageTime.values) {
      if (saved['${what.name}_ms'] case final List<dynamic> times) {
        _times[what] = [...times.whereType<int>()];
      }
    }
  }
}
