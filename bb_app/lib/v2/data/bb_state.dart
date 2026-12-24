import 'package:flutter/foundation.dart';

import '../planner/week_planner.dart';
import '../services/forecast_service.dart';
import '../services/supabase_service.dart';
import 'csun_data.dart';
import 'deals_repository.dart';
import 'local_store.dart';
import 'models.dart';
import 'sample_data.dart';

class BBAppState extends ChangeNotifier {
  BBAppState({
    ForecastService? forecast,
    LocalStore? store,
    SupabaseService? supabase,
    DealsRepository? deals,
  })  : _forecasts = forecast ?? ForecastService(),
        _store = store,
        _supabase = supabase ?? SupabaseService.instance,
        _dealsRepository = deals ?? DealsRepository(supabase: supabase) {
    _restore();
    // Hydrate user-specific state from Supabase if available. Fails-soft.
    _hydrate();
  }

  final ForecastService _forecasts;

  /// Null in tests and when the device has no storage.
  final LocalStore? _store;
  final SupabaseService _supabase;
  final DealsRepository _dealsRepository;

  List<Deal> _deals = SampleData.deals;
  List<Deal> get deals => List.unmodifiable(_deals);

  bool _edited = false;

  void _restore() {
    final saved = _store?.load() ?? const {};
    _goal = MealGoal.values.asNameMap()[saved['goal']] ?? _goal;
    _budget = BudgetTier.values.asNameMap()[saved['budget']] ?? _budget;
    if (saved['dark'] case final bool dark) _darkMode = dark;
    if (saved['prefer_dorm'] case final bool dorm) _preferDormCooking = dorm;
    if (saved['dining_balance'] case final num balance when balance >= 0) {
      _diningBalance = balance.toDouble();
    }
    if (saved['classes'] case final List<dynamic> rows) {
      _classes
        ..clear()
        ..addAll(rows
            .whereType<Map<String, dynamic>>()
            .map(_classFromRow)
            .whereType<ClassBlock>());
    }
  }

  /// Tells the screens about a change and saves it on this device.
  void _changed() {
    _edited = true;
    notifyListeners();
    _store?.save({
      'goal': _goal.name,
      'budget': _budget.name,
      'dark': _darkMode,
      'prefer_dorm': _preferDormCooking,
      'dining_balance': _diningBalance,
      'classes': [for (final c in _classes) _classToRow(c)],
    });
  }

  Future<void> _hydrate() async {
    if (!_supabase.isReady) return;
    try {
      await _supabase.ensureSignedIn();
      final rows = await _supabase.fetchUserClasses();
      // Keep an edit made while this was loading.
      if (rows.isEmpty || _edited) return;
      _classes
        ..clear()
        ..addAll(rows.map(_classFromRow).whereType<ClassBlock>());
      notifyListeners();
    } catch (e) {
      debugPrint('[BBAppState] hydrate failed: $e');
    }
  }

  ClassBlock? _classFromRow(Map<String, dynamic> r) {
    final id = r['id'] as String?;
    final label = r['label'] as String?;
    final loc = r['location'] as String?;
    if (id == null || label == null || loc == null) return null;
    final building = CampusBuilding.values.firstWhere(
      (b) => b.name == loc,
      orElse: () => CampusBuilding.usu,
    );
    return ClassBlock(
      id: id,
      label: label,
      day: (r['day'] as num?)?.toInt() ?? 0,
      startHour: (r['start_hour'] as num?)?.toInt() ?? 9,
      endHour: (r['end_hour'] as num?)?.toInt() ?? 10,
      location: building,
    );
  }

  static Map<String, dynamic> _classToRow(ClassBlock c) => {
        'id': c.id,
        'label': c.label,
        'day': c.day,
        'start_hour': c.startHour,
        'end_hour': c.endHour,
        'location': c.location.name,
      };

  // ---- Weather ----
  Forecast? _forecast;
  Forecast? get forecast => _forecast;

  Future<void> refreshForecast() async {
    _forecast = await _forecasts.today() ?? _forecast;
    notifyListeners();
  }

  // ---- Search ----
  String _query = '';
  String get query => _query;
  void setQuery(String q) {
    _query = q;
    notifyListeners();
  }

  bool _darkMode = false;
  bool get darkMode => _darkMode;
  void toggleDarkMode() {
    _darkMode = !_darkMode;
    _changed();
  }

  BudgetTier _budget = BudgetTier.balanced;
  BudgetTier get budget => _budget;
  void setBudget(BudgetTier b) {
    _budget = b;
    _changed();
  }

  MealGoal _goal = MealGoal.balanced;
  MealGoal get goal => _goal;
  void setGoal(MealGoal g) {
    _goal = g;
    _changed();
  }

  bool _initialLoad = true;
  bool get initialLoad => _initialLoad;
  Future<void> primeLoad() async {
    // Show the built-in deals at once, then swap in newer ones if they arrive.
    _initialLoad = false;
    notifyListeners();
    _deals = await _dealsRepository.fetchDeals();
    notifyListeners();
  }

  // ---- Computed views ----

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

  WeeklyPlan buildPlan() =>
      WeeklyPlan(budget: _budget.amount, meals: SampleData.sampleMeals());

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

  double get estimatedDailyCost {
    final plan = buildPlan();
    return plan.totalCost; // 4 sample meals = a typical campus day
  }

  // ---- CSUN class schedule + dining dollars ----

  // Default to a believable example schedule so first-time users see
  // something useful instead of a blank week.
  final List<ClassBlock> _classes = [
    const ClassBlock(
        id: 'c1',
        label: 'COMP 110',
        day: 0,
        startHour: 9,
        endHour: 11,
        location: CampusBuilding.jacarandaHall),
    const ClassBlock(
        id: 'c2',
        label: 'MATH 150',
        day: 0,
        startHour: 13,
        endHour: 14,
        location: CampusBuilding.sierraCenter),
    const ClassBlock(
        id: 'c3',
        label: 'PHIL 230',
        day: 1,
        startHour: 10,
        endHour: 12,
        location: CampusBuilding.manzanitaHall),
    const ClassBlock(
        id: 'c4',
        label: 'COMP 110 LAB',
        day: 2,
        startHour: 9,
        endHour: 12,
        location: CampusBuilding.jacarandaHall),
    const ClassBlock(
        id: 'c5',
        label: 'MATH 150',
        day: 3,
        startHour: 13,
        endHour: 14,
        location: CampusBuilding.sierraCenter),
    const ClassBlock(
        id: 'c6',
        label: 'ENGL 115',
        day: 4,
        startHour: 11,
        endHour: 12,
        location: CampusBuilding.oviatt),
  ];
  List<ClassBlock> get classes => List.unmodifiable(_classes);

  /// The class that overlaps these hours, if any.
  ClassBlock? classDuring(int day, int startHour, int endHour) => _classes
      .where(
          (c) => c.day == day && startHour < c.endHour && endHour > c.startHour)
      .firstOrNull;

  WeekPlan get weekPlan => WeekPlanner(
        classes: classes,
        goal: _goal,
        preferDorm: _preferDormCooking,
      ).plan();

  void addClass(ClassBlock c) {
    _classes.add(c);
    _changed();
    _supabase.upsertClass(_classToRow(c));
  }

  void removeClass(String id) {
    _classes.removeWhere((c) => c.id == id);
    _changed();
    _supabase.deleteClass(id);
  }

  void clearClasses() {
    _classes.clear();
    _changed();
  }

  // Matador Money / dining-dollars balance the student wants to budget for
  // the week. Independent from cash budget — many CSUN students get a fixed
  // amount per semester loaded onto their card.
  double _diningBalance = 75.0;
  double get diningBalance => _diningBalance;
  void setDiningBalance(double v) {
    _diningBalance = v < 0 ? 0 : v;
    _changed();
  }

  // What the student prefers when there's a meal gap.
  bool _preferDormCooking = true;
  bool get preferDormCooking => _preferDormCooking;
  void setPreferDormCooking(bool v) {
    _preferDormCooking = v;
    _changed();
  }
}
