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
    _hydrate();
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

  bool _edited = false;

  void _restore() {
    final saved = _store?.load() ?? const {};
    _goal = MealGoal.values.asNameMap()[saved['goal']] ?? _goal;
    if (saved['dark'] case final bool dark) _darkMode = dark;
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
        'pantry': [for (final p in _pantry) p.toJson()],
        'shopping': [for (final s in _shopping) s.toJson()],
        'picks': [for (final p in _picks) p.toJson()],
        'example_schedule': _exampleSchedule,
        'classes': [for (final c in _classes) classToRow(c)],
      };

  /// Tells the screens about a change and saves it on this device.
  void _changed() {
    _edited = true;
    notifyListeners();
    _store?.save(toJson());
  }

  Future<void> _hydrate() async {
    if (!_supabase.isReady) return;
    try {
      await _supabase.ensureSignedIn();
      final rows = await _supabase.fetchUserClasses();
      // Keep an edit made while this was loading.
      if (rows.isEmpty || _edited) return;
      _exampleSchedule = false;
      _classes
        ..clear()
        ..addAll(rows.map(classFromRow).whereType<ClassBlock>());
      notifyListeners();
    } catch (e) {
      debugPrint('[BBAppState] hydrate failed: $e');
    }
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
  Forecast? get forecast => _forecast;

  Future<void> refreshForecast() async {
    final forecast = await _forecasts.today();
    if (forecast != null) {
      _forecast = forecast;
      _forecastAt = now();
    }
    notifyListeners();
    final service = _conditionsService;
    if (service == null) return;
    _conditions = await service.load();
    notifyListeners();
  }

  DateTime? _forecastAt;

  /// When [forecast] was fetched.
  DateTime? get forecastAt => _forecastAt;

  CampusConditions _conditions = const CampusConditions();
  CampusConditions get conditions => _conditions;

  /// Whether a walk at [hour] today is comfortable.
  OutdoorAdvice outdoorAt(int hour) =>
      OutdoorAdvice.at(hour, _forecast, _conditions);

  /// Whether [venue] is open now. CSUN's own status wins over planned hours,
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
    if (!_favorites.remove(recipeId)) _favorites.add(recipeId);
    _changed();
  }

  void markViewed(String recipeId) {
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
  bool _initialLoad = true;
  bool get initialLoad => _initialLoad;
  Future<void> primeLoad() async {
    // Show the built-in deals at once, then swap in newer ones if they arrive.
    _initialLoad = false;
    notifyListeners();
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

  Deal? get bestDealToday {
    final list = _rankedDeals;
    if (list.isEmpty) return null;
    return list.firstWhere(
      (d) => d.badges.contains(DealBadge.bestValue),
      orElse: () => list.first,
    );
  }

  /// Everything except [bestDealToday], which Home features separately.
  Iterable<Deal> get otherDeals {
    final best = bestDealToday;
    return _rankedDeals.where((d) => d.id != best?.id);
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

  void removeClass(String id) =>
      _replaceClasses(remove: _classes.where((c) => c.id == id).toList());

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
    final wasExample = _wasExample;
    _replaceClasses(
      remove: _classes.where((c) => !before.contains(c)).toList(),
      add: before.where((c) => !_classes.contains(c)).toList(),
    );
    _exampleSchedule = wasExample;
    _beforeLastChange = null;
    _changed();
  }

  void _replaceClasses({
    List<ClassBlock> remove = const [],
    List<ClassBlock> add = const [],
  }) {
    _beforeLastChange = [..._classes];
    _wasExample = _exampleSchedule;
    _exampleSchedule = false;
    _classes
      ..removeWhere(remove.contains)
      ..addAll(add);
    _changed();
    final kept = {for (final c in add) c.id};
    for (final c in remove) {
      if (!kept.contains(c.id)) _supabase.deleteClass(c.id);
    }
    for (final c in add) {
      _supabase.upsertClass(classToRow(c));
    }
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

  /// Deletes everything about the student from this device and the server.
  Future<bool> deleteEverything() async {
    final removed = await _supabase.deleteMyData();
    await _store?.clear();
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
    _pantry.clear();
    _shopping.clear();
    _picks.clear();
    _classes
      ..clear()
      ..addAll(SampleData.schedule);
    _exampleSchedule = true;
    _beforeLastChange = null;
    notifyListeners();
    return removed;
  }
}
