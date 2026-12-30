import 'package:flutter/foundation.dart';

import '../planner/week_planner.dart';
import '../planner/outdoor_advice.dart';
import '../services/conditions_service.dart';
import '../services/forecast_service.dart';
import '../services/supabase_service.dart';
import 'campus_time.dart';
import 'conditions.dart';
import 'csun_data.dart';
import 'deals_repository.dart';
import 'local_store.dart';
import 'models.dart';
import 'sample_data.dart';
import 'shopping.dart';
import 'student_data.dart';
import 'usage.dart';

/// Everything the student has told the app, plus the deals and the forecast.
class BBAppState extends ChangeNotifier {
  BBAppState({
    ForecastService? forecast,
    ConditionsService? conditions,
    LocalStore? store,
    SupabaseService? supabase,
    DealsRepository? deals,
    DateTime Function()? clock,
  })  : _forecasts = forecast ?? ForecastService(),
        _conditionsService = conditions,
        _store = store,
        _supabase = supabase ?? SupabaseService.instance,
        _dealsRepository = deals ?? DealsRepository(supabase: supabase),
        now = clock ?? campusNow {
    _restore();
    _connect();
  }

  final ForecastService _forecasts;

  /// Null in tests, which must not use the network.
  final ConditionsService? _conditionsService;
  bool get usesNetwork => _conditionsService != null;

  /// Null in tests and when the device has no storage.
  final LocalStore? _store;
  final SupabaseService _supabase;
  final DealsRepository _dealsRepository;
  final DateTime Function() now;

  List<Deal> _deals = SampleData.deals;
  List<Deal> get deals => List.unmodifiable(_deals);

  void _restore() {
    final saved = _store?.load() ?? const {};
    _deletePending = saved['delete_account'] == true;
    _goal = MealGoal.values.asNameMap()[saved['goal']] ?? _goal;
    if (saved['dark'] case final bool dark) _darkMode = dark;
    if (saved['text_size'] case final num size when textSizes.contains(size)) {
      _textSize = size.toDouble();
    }
    if (saved['prefer_dorm'] case final bool dorm) _preferDormCooking = dorm;
    if (saved['dining_balance'] case final num balance when balance >= 0) {
      _diningBalance = balance.toDouble();
    }
    if (saved['weekly_budget'] case final num budget when budget >= 0) {
      _weeklyBudget = budget.toDouble();
    }
    if (saved['name'] case final String name) _name = name;
    _home = campusBuildingNamed(saved['home']) ?? _home;
    _rules = FoodRules(
      equipment: _names(saved['equipment'], Equipment.values) ??
          FoodRules.defaultEquipment,
      diet: Diet.values.asNameMap()[saved['diet']] ?? Diet.any,
      avoid: _names(saved['avoid'], Allergen.values) ?? const {},
    );
    usage.restore(saved['usage']);
    _favorites.addAll(_strings(saved['favorites']));
    _recent.addAll(_strings(saved['recent']));
    if (saved['taste'] case final Map<String, dynamic> taste) {
      _taste = {
        for (final MapEntry(:key, :value) in taste.entries)
          if (value is num) key: value.toDouble(),
      };
    }
    if (saved['meals'] case final List<dynamic> rows) {
      _mealLogs.addAll(rows.map(MealLog.fromJson).whereType<MealLog>());
    }
    if (saved['receipts'] case final List<dynamic> rows) {
      _receipts.addAll(
          rows.map(GroceryReceipt.fromJson).whereType<GroceryReceipt>());
    }
    if (saved['keep_days'] case final int days when days > 0) _keepDays = days;
    _forgetOld();
    if (saved['pantry'] case final List<dynamic> rows) {
      _pantry.addAll(rows.map(PantryItem.fromJson).whereType<PantryItem>());
    }
    if (saved['shopping'] case final List<dynamic> rows) {
      _shopping.addAll(rows.map(ShoppingItem.fromJson).whereType());
    }
    if (saved['picks'] case final List<dynamic> rows) {
      _picks.addAll(rows.map(MealPick.fromJson).whereType());
    }
    if (saved['classes'] case final List<dynamic> rows) {
      _exampleSchedule = saved['example_schedule'] == true;
      _classes
        ..clear()
        ..addAll(rows
            .whereType<Map<String, dynamic>>()
            .map(classFromRow)
            .whereType<ClassBlock>());
    }
  }

  static Set<T>? _names<T extends Enum>(Object? saved, List<T> values) =>
      saved is List
          ? {
              for (final name in saved)
                if (values.asNameMap()[name] case final value?) value,
            }
          : null;

  static Iterable<String> _strings(Object? saved) =>
      saved is List ? saved.whereType<String>() : const [];

  /// Everything saved on this device, which is also what "Export" contains.
  Map<String, dynamic> toJson() => {
        'name': _name,
        'home': _home.name,
        'goal': _goal.name,
        'dark': _darkMode,
        'text_size': _textSize,
        'prefer_dorm': _preferDormCooking,
        'dining_balance': _diningBalance,
        'weekly_budget': _weeklyBudget,
        'equipment': [for (final e in _rules.equipment) e.name],
        'diet': _rules.diet.name,
        'avoid': [for (final a in _rules.avoid) a.name],
        'favorites': _favorites.toList(),
        'recent': _recent,
        'taste': _taste,
        'meals': [for (final m in _mealLogs) m.toJson()],
        'receipts': [for (final r in _receipts) r.toJson()],
        'keep_days': _keepDays,
        'pantry': [for (final p in _pantry) p.toJson()],
        'shopping': [for (final s in _shopping) s.toJson()],
        'picks': [for (final p in _picks) p.toJson()],
        'example_schedule': _exampleSchedule,
        'classes': [for (final c in _classes) classToRow(c)],
        'usage': usage.toJson(),
        if (_deletePending) 'delete_account': true,
      };

  /// Read it anywhere, but change it with [count] and the timing methods, so
  /// that the numbers are saved.
  final usage = Usage();

  /// Counts [what] on this device. Screens do not show it, so none is told.
  void count(UsageCount what) {
    usage.add(what);
    _store?.save(toJson());
  }

  void addTime(UsageTime what, Duration time) {
    usage.addTime(what, time);
    _store?.save(toJson());
  }

  void clearUsage() {
    usage.clear();
    _changed();
  }

  /// Tells the screens about a change and saves it on this device.
  void _changed() {
    notifyListeners();
    _store?.save(toJson());
  }

  // ---- The server's copy of the schedule ----

  /// Sends changes that did not reach the server last time. A device without a
  /// schedule of its own reads the server's instead.
  Future<void> _connect() async {
    if (!_supabase.isReady) return;
    if (_deletePending) {
      if (!await _supabase.deleteAccount()) return;
      _deletePending = false;
      _changed();
    }
    if (!_exampleSchedule) return _sendClasses();
    final rows = await _supabase.fetchClasses() ?? const [];
    final saved = rows.map(classFromRow).whereType<ClassBlock>().toList();
    // Keep an edit made while this was loading.
    if (saved.isEmpty || !_exampleSchedule) return;
    _exampleSchedule = false;
    _classes
      ..clear()
      ..addAll(saved);
    _changed();
  }

  bool _sending = false;
  bool _sendAgain = false;

  /// Makes the server's copy match this device. The account belongs to this
  /// browser, so this device always has the newest schedule. A change made
  /// offline goes out with the next change, or when the app next starts.
  Future<void> _sendClasses() async {
    if (!_supabase.isReady) return;
    if (_sending) {
      _sendAgain = true;
      return;
    }
    _sending = true;
    do {
      _sendAgain = false;
      await _matchServer();
    } while (_sendAgain);
    _sending = false;
  }

  Future<void> _matchServer() async {
    List<Map<String, dynamic>> here() =>
        _exampleSchedule ? const [] : [..._classes.map(classToRow)];
    if (here().isEmpty && _supabase.currentUserId == null) return;
    if (!await _supabase.ensureSignedIn()) return;
    final there = await _supabase.fetchClasses();
    if (there == null) return;
    final (:send, :remove) = classChanges(here: here(), there: there);
    if (remove.isNotEmpty) await _supabase.deleteClasses(remove);
    if (send.isNotEmpty) await _supabase.upsertClasses(send);
  }

  /// What it takes to make the rows [there] equal to the rows [here].
  @visibleForTesting
  static ({List<Map<String, dynamic>> send, List<String> remove}) classChanges({
    required List<Map<String, dynamic>> here,
    required List<Map<String, dynamic>> there,
  }) {
    final server = {for (final row in there) row['id'] as String: row};
    // A database that has not been migrated lacks some of the columns.
    bool same(Map<String, dynamic> row, Map<String, dynamic>? other) =>
        other != null &&
        row.entries
            .every((e) => !other.containsKey(e.key) || other[e.key] == e.value);
    return (
      send: [
        for (final row in here)
          if (!same(row, server.remove(row['id']))) row,
      ],
      remove: server.keys.toList(),
    );
  }

  @visibleForTesting
  static ClassBlock? classFromRow(Map<String, dynamic> r) {
    final id = r['id'] as String?;
    final label = r['label'] as String?;
    if (id == null || label == null || r['location'] is! String) return null;
    int? number(String field) => (r[field] as num?)?.toInt();
    final start = number('start_minute') ?? (number('start_hour') ?? 9) * 60;
    final end = number('end_minute') ?? (number('end_hour') ?? 10) * 60;
    final day = number('day') ?? 0;
    if (day < 0 || day > 6 || start < 0 || end <= start) return null;
    return ClassBlock(
      id: id,
      courseId: r['course_id'] as String?,
      label: label,
      title: r['title'] as String? ?? '',
      day: day,
      start: start,
      end: end,
      location: campusBuildingNamed(r['location']) ?? CampusBuilding.usu,
      room: r['room'] as String? ?? '',
      online: r['online'] == true,
      firstDay: DateTime.tryParse('${r['starts_on']}'),
      lastDay: DateTime.tryParse('${r['ends_on']}'),
      reminderMinutes: number('reminder_minutes'),
    );
  }

  @visibleForTesting
  static Map<String, dynamic> classToRow(ClassBlock c) => {
        'id': c.id,
        'label': c.label,
        'day': c.day,
        'start_hour': c.startHour,
        'end_hour': c.endHour,
        'location': c.location.name,
        'course_id': c.courseId,
        'title': c.title,
        'start_minute': c.start,
        'end_minute': c.end,
        'room': c.room,
        'online': c.online,
        'starts_on': _date(c.firstDay),
        'ends_on': _date(c.lastDay),
        'reminder_minutes': c.reminderMinutes,
      };

  static String? _date(DateTime? day) =>
      day?.toIso8601String().substring(0, 10);

  // ---- Weather ----
  Forecast? _forecast;

  /// Today's forecast. Null until it is read, and again after midnight.
  Forecast? get forecast => sameDay(_forecastAt, now()) ? _forecast : null;

  static const _weatherAge = Duration(minutes: 10);
  DateTime? _weatherAskedAt;

  /// Called every minute while a page is open. Times such as "starts in 20
  /// minutes" stay right, and older weather and alerts are read again.
  void minutePassed() {
    notifyListeners();
    final asked = _weatherAskedAt;
    if (asked != null && now().difference(asked) >= _weatherAge) {
      refreshForecast();
    }
  }

  Future<void> refreshForecast() async {
    _weatherAskedAt = now();
    final watch = Stopwatch()..start();
    final forecast = await _forecasts.today();
    if (forecast != null) {
      _forecast = forecast;
      _forecastAt = now();
    }
    notifyListeners();
    final service = _conditionsService;
    if (service == null) return;
    _conditions = await service.load();
    addTime(UsageTime.campusData, watch.elapsed);
    notifyListeners();
  }

  DateTime? _forecastAt;

  /// When [forecast] was fetched.
  DateTime? get forecastAt => _forecastAt;

  CampusConditions _conditions = const CampusConditions();
  CampusConditions get conditions => _conditions;

  /// Official alerts that are not over. Some have not started yet. Null when
  /// they could not be read.
  List<WeatherAlert>? get alerts {
    final time = now();
    return _conditions.alerts?.value.where((a) => !a.isOver(time)).toList();
  }

  /// Whether a walk at [hour] today is comfortable.
  OutdoorAdvice outdoorAt(int hour) {
    final today = now();
    return OutdoorAdvice.at(DateTime(today.year, today.month, today.day, hour),
        forecast, _conditions);
  }

  /// Whether [venue] is open now. CSUN's own status wins over our estimates,
  /// and [confirmed] says which one this is.
  ({bool open, bool confirmed}) openNow(CsunVenue venue) {
    final status = _conditions.dining?.value[venue.name]?.open;
    return status == null
        ? (open: venue.isOpenAt(now().hour), confirmed: false)
        : (open: status, confirmed: true);
  }

  // ---- Search ----
  String _query = '';
  String get query => _query;
  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  // ---- Profile ----
  String _name = '';
  String get name => _name;
  void setName(String name) {
    _name = name.trim();
    _changed();
  }

  /// Where the student usually starts from.
  CampusBuilding _home = CampusBuilding.oviatt;
  CampusBuilding get home => _home;
  void setHome(CampusBuilding building) {
    _home = building;
    _changed();
  }

  FoodRules _rules = const FoodRules();
  FoodRules get rules => _rules;
  void setRules({
    Set<Equipment>? equipment,
    Diet? diet,
    Set<Allergen>? avoid,
  }) {
    _rules = FoodRules(
      equipment: equipment ?? _rules.equipment,
      diet: diet ?? _rules.diet,
      avoid: avoid ?? _rules.avoid,
    );
    _changed();
  }

  /// How much larger than normal the text is.
  static const textSizes = [1.0, 1.25, 1.5, 2.0];
  double _textSize = 1;
  double get textSize => _textSize;
  void setTextSize(double size) {
    if (!textSizes.contains(size)) return;
    _textSize = size;
    notifyListeners();
  }

  bool _darkMode = false;
  bool get darkMode => _darkMode;
  void toggleDarkMode() {
    _darkMode = !_darkMode;
    _changed();
  }

  /// What the student wants to spend on food in a week.
  double _weeklyBudget = 60;
  double get weeklyBudget => _weeklyBudget;
  void setWeeklyBudget(double dollars) {
    _weeklyBudget = dollars < 0 ? 0 : dollars;
    _changed();
  }

  MealGoal _goal = MealGoal.balanced;
  MealGoal get goal => _goal;
  void setGoal(MealGoal g) {
    _goal = g;
    _changed();
  }

  // ---- Favorites and history ----
  static const _maxRecent = 12;
  final Set<String> _favorites = {};
  final List<String> _recent = [];

  Set<String> get favorites => Set.unmodifiable(_favorites);

  /// Recipe ids, most recently opened first.
  List<String> get recent => List.unmodifiable(_recent);

  void toggleFavorite(String recipeId) {
    if (!_favorites.remove(recipeId)) {
      _favorites.add(recipeId);
      usage.add(UsageCount.saves);
    }
    _changed();
  }

  void markViewed(String recipeId) {
    usage.stop(UsageTime.recipeFound);
    _recent
      ..remove(recipeId)
      ..insert(0, recipeId);
    if (_recent.length > _maxRecent) _recent.removeLast();
    _changed();
  }

  // ---- Meals eaten ----
  final List<MealLog> _mealLogs = [];

  /// Newest first.
  List<MealLog> get mealLogs => List.unmodifiable(_mealLogs);

  void logMeal(MealLog meal) {
    _mealLogs
      ..add(meal)
      ..sort((a, b) => b.at.compareTo(a.at));
    _changed();
  }

  void removeMealLog(String id) {
    _mealLogs.removeWhere((m) => m.id == id);
    _changed();
  }

  /// How many days meals and receipts are kept, or null for no limit.
  int? _keepDays;
  int? get keepDays => _keepDays;

  bool _isOlder(DateTime at, int? days) =>
      days != null && at.isBefore(now().subtract(Duration(days: days)));

  /// How many meals and receipts [setKeepDays] would delete at once.
  int olderThan(int? days) =>
      _mealLogs.where((m) => _isOlder(m.at, days)).length +
      _receipts.where((r) => _isOlder(r.at, days)).length;

  void setKeepDays(int? days) {
    _keepDays = days;
    _forgetOld();
    _changed();
  }

  void _forgetOld() {
    _mealLogs.removeWhere((m) => _isOlder(m.at, _keepDays));
    _receipts.removeWhere((r) => _isOlder(r.at, _keepDays));
  }

  Iterable<MealLog> get mealsThisWeek {
    final monday = mondayOf(now());
    final next = DateTime(monday.year, monday.month, monday.day + 7);
    return _mealLogs
        .where((m) => !m.at.isBefore(monday) && m.at.isBefore(next));
  }

  /// Savings on meals this week that have a usual price.
  double get savedThisWeek =>
      mealsThisWeek.fold(0, (cents, m) => cents + m.savedCents) / 100;

  double get spentThisWeek =>
      mealsThisWeek.fold(0, (cents, m) => cents + m.cents) / 100;

  /// The weekly budget minus meals logged this week. Negative when over.
  double get budgetLeft => _weeklyBudget - spentThisWeek;

  // ---- Grocery receipts ----
  final List<GroceryReceipt> _receipts = [];

  /// Newest first.
  List<GroceryReceipt> get receipts => List.unmodifiable(_receipts);

  void addReceipt(GroceryReceipt receipt) {
    _receipts
      ..add(receipt)
      ..sort((a, b) => b.at.compareTo(a.at));
    _changed();
  }

  void removeReceipt(String id) {
    _receipts.removeWhere((r) => r.id == id);
    _changed();
  }

  // ---- Feedback on suggestions ----
  Map<String, double> _taste = const {};

  /// How far the student's feedback moved each ranking weight.
  Map<String, double> get taste => _taste;
  void setTaste(Map<String, double> taste) {
    _taste = Map.unmodifiable(taste);
    _changed();
  }

  // ---- Pantry ----
  final List<PantryItem> _pantry = [];
  List<PantryItem> get pantry => List.unmodifiable(_pantry);

  /// Ids of the ingredients in the pantry that recipes know.
  Set<String> get pantryFoods => {
        for (final item in _pantry)
          if (item.foodId case final id?) id,
      };

  void addPantryItems(Iterable<PantryItem> items) {
    for (final item in items) {
      _pantry
        ..removeWhere((p) => p.name.toLowerCase() == item.name.toLowerCase())
        ..add(item);
    }
    _changed();
  }

  void removePantryItem(PantryItem item) {
    _pantry.remove(item);
    _changed();
  }

  // ---- Grocery list ----
  final List<ShoppingItem> _shopping = [];
  List<ShoppingItem> get shopping => List.unmodifiable(_shopping);

  /// Adds [items]. More of a food already on the list raises its amount.
  void addToShopping(Iterable<ShoppingItem> items) {
    for (final item in items) {
      final at = _shopping.indexWhere((s) => !s.bought && s.sameAs(item));
      if (at < 0) {
        _shopping.add(item);
      } else {
        _shopping[at] =
            _shopping[at].copyWith(grams: _shopping[at].grams + item.grams);
      }
    }
    _changed();
  }

  void setBought(ShoppingItem item, bool bought) {
    _shopping[_shopping.indexOf(item)] = item.copyWith(bought: bought);
    _changed();
  }

  void removeFromShopping(ShoppingItem item) {
    _shopping.remove(item);
    _changed();
  }

  /// Moves what was bought from the list to the pantry.
  void putAwayShopping() {
    final bought = _shopping.where((s) => s.bought).toList();
    _shopping.removeWhere((s) => s.bought);
    addPantryItems([
      for (final item in bought)
        PantryItem(name: item.name, foodId: item.foodId, source: 'list'),
    ]);
  }

  // ---- Deals ----
  Future<void> primeLoad() async {
    // Show the built-in deals at once, then swap in newer ones if they arrive.
    _deals = await _dealsRepository.fetchDeals();
    notifyListeners();
  }

  /// Deals for the current goal that match the Deals search box.
  List<Deal> get visibleDeals {
    final q = _query.trim().toLowerCase();
    return _rankedDeals
        .where((d) =>
            d.name.toLowerCase().contains(q) ||
            d.store.name.toLowerCase().contains(q))
        .toList();
  }

  List<Deal> get _rankedDeals {
    final list = [..._deals];
    switch (_goal) {
      case MealGoal.highProtein:
        list.sort((a, b) => b.proteinPerDollar.compareTo(a.proteinPerDollar));
      case MealGoal.cheapest:
        list.sort((a, b) => a.price.compareTo(b.price));
      case MealGoal.balanced:
        list.sort((a, b) => b.caloriesPerDollar.compareTo(a.caloriesPerDollar));
    }
    return list;
  }

  // ---- Class schedule ----

  /// True while the schedule is the example that new students see.
  bool _exampleSchedule = true;
  bool get exampleSchedule => _exampleSchedule;

  final List<ClassBlock> _classes = [...SampleData.schedule];
  List<ClassBlock> get classes => List.unmodifiable(_classes);

  /// Every meeting of the course that [block] belongs to, in week order.
  List<ClassBlock> courseOf(ClassBlock block) =>
      _classes.where((c) => c.courseId == block.courseId).toList()
        ..sort((a, b) => (a.day * 1440 + a.start) - (b.day * 1440 + b.start));

  /// The class that overlaps these whole hours, if any.
  ClassBlock? classDuring(int day, int startHour, int endHour) =>
      clash(day, startHour * 60, endHour * 60);

  /// The class that overlaps these times, ignoring [exceptCourse].
  ClassBlock? clash(int day, int start, int end, {String? exceptCourse}) =>
      _classes
          .where(
              (c) => c.courseId != exceptCourse && c.overlaps(day, start, end))
          .firstOrNull;

  // ---- Meals the student chose for the plan ----
  final List<MealPick> _picks = [];
  List<MealPick> get picks => List.unmodifiable(_picks);

  /// Puts a recipe in the plan every week, in place of one chosen before.
  void pickMeal(MealPick pick) {
    _picks
      ..removeWhere((p) => p.day == pick.day && p.meal == pick.meal)
      ..add(pick);
    usage.add(UsageCount.plannedMeals);
    _changed();
  }

  void removePick(int day, String meal) {
    _picks.removeWhere((p) => p.day == day && p.meal == meal);
    _changed();
  }

  WeekPlan get weekPlan => _planner.plan();

  /// The meals this week that [recipe] suits and leaves time for.
  List<({int day, String meal, int minute, MealSlot? now})> slotsFor(
          Recipe recipe) =>
      _planner.slotsFor(recipe);

  WeekPlanner get _planner {
    final monday = mondayOf(now());
    return WeekPlanner(
      classes: [
        for (final c in _classes)
          if (c.meetsInWeekOf(monday)) c,
      ],
      goal: _goal,
      preferDorm: _preferDormCooking,
      rules: _rules,
      picks: _picks,
    );
  }

  /// The next class from now, looking up to a week ahead.
  ({ClassBlock block, DateTime start})? get nextClass {
    final time = now();
    for (var offset = 0; offset <= 7; offset++) {
      final date = DateTime(time.year, time.month, time.day + offset);
      final monday = mondayOf(date);
      final today = _classes
          .where((c) => c.day == date.weekday - 1 && c.meetsInWeekOf(monday))
          .toList()
        ..sort((a, b) => a.start - b.start);
      for (final c in today) {
        final start = DateTime(
            date.year, date.month, date.day, c.start ~/ 60, c.start % 60);
        if (start.isAfter(time)) return (block: c, start: start);
      }
    }
    return null;
  }

  void addClass(ClassBlock c) => _replaceClasses(add: [c]);

  /// Adds a course, or replaces the meetings it had before.
  void saveCourse(List<ClassBlock> blocks) {
    if (blocks.isEmpty) return;
    _replaceClasses(
      remove:
          _classes.where((c) => c.courseId == blocks.first.courseId).toList(),
      add: blocks,
    );
  }

  void addClasses(List<ClassBlock> blocks) => _replaceClasses(add: blocks);

  void removeCourse(String courseId) => _replaceClasses(
      remove: _classes.where((c) => c.courseId == courseId).toList());

  void removeClasses(List<ClassBlock> blocks) =>
      _replaceClasses(remove: blocks);

  void clearClasses() => _replaceClasses(remove: [..._classes]);

  /// The schedule before the last change, for Undo.
  List<ClassBlock>? _beforeLastChange;
  bool _wasExample = true;
  bool get canUndoClasses => _beforeLastChange != null;

  void undoClasses() {
    final before = _beforeLastChange;
    if (before == null) return;
    _replaceClasses(
      remove: _classes.where((c) => !before.contains(c)).toList(),
      add: before.where((c) => !_classes.contains(c)).toList(),
      example: _wasExample,
    );
    _beforeLastChange = null;
    notifyListeners();
  }

  void _replaceClasses({
    List<ClassBlock> remove = const [],
    List<ClassBlock> add = const [],
    bool example = false,
  }) {
    _beforeLastChange = [..._classes];
    _wasExample = _exampleSchedule;
    _exampleSchedule = example;
    _classes
      ..removeWhere(remove.contains)
      ..addAll(add);
    _changed();
    _sendClasses();
  }

  // ---- Dining dollars ----

  /// What the student has loaded for this week, separate from [weeklyBudget].
  double _diningBalance = 75;
  double get diningBalance => _diningBalance;
  void setDiningBalance(double v) {
    _diningBalance = v < 0 ? 0 : v;
    _changed();
  }

  /// Whether to plan home cooking when there is time for it.
  bool _preferDormCooking = true;
  bool get preferDormCooking => _preferDormCooking;
  void setPreferDormCooking(bool v) {
    _preferDormCooking = v;
    _changed();
  }

  /// The student deleted everything while the server could not be reached.
  bool _deletePending = false;

  /// Deletes everything about the student from this device and the server. If
  /// the server does not answer this is false, and the app asks it again when
  /// it next starts.
  Future<bool> deleteEverything() async {
    _deletePending = !await _supabase.deleteAccount();
    await _store?.clear();
    if (_deletePending) await _store?.save({'delete_account': true});
    _name = '';
    _home = CampusBuilding.oviatt;
    _rules = const FoodRules();
    _goal = MealGoal.balanced;
    _weeklyBudget = 60;
    _diningBalance = 75;
    _preferDormCooking = true;
    _favorites.clear();
    _recent.clear();
    _taste = const {};
    _mealLogs.clear();
    _receipts.clear();
    _keepDays = null;
    _pantry.clear();
    _shopping.clear();
    _picks.clear();
    _classes
      ..clear()
      ..addAll(SampleData.schedule);
    _exampleSchedule = true;
    _beforeLastChange = null;
    usage.clear();
    notifyListeners();
    return !_deletePending;
  }
}
