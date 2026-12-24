import 'package:flutter/foundation.dart';

import '../../services/groq_service.dart';
import '../../services/weather_service.dart';
import '../services/supabase_service.dart';
import 'csun_data.dart';
import 'deals_repository.dart';
import 'models.dart';
import 'sample_data.dart';

class BBAppState extends ChangeNotifier {
  BBAppState({
    GroqService? groq,
    WeatherService? weather,
    SupabaseService? supabase,
    DealsRepository? deals,
  })  : _groq = groq ?? GroqService(),
        _weather = weather ?? WeatherService(),
        _supabase = supabase ?? SupabaseService.instance,
        _dealsRepository = deals ?? DealsRepository(supabase: supabase) {
    // Hydrate user-specific state from Supabase if available. Fails-soft.
    _hydrate();
  }

  final GroqService _groq;
  final WeatherService _weather;
  final SupabaseService _supabase;
  final DealsRepository _dealsRepository;

  List<Deal> _deals = SampleData.deals;
  List<Deal> get deals => List.unmodifiable(_deals);

  Future<void> _hydrate() async {
    if (!_supabase.isReady) return;
    try {
      final rows = await _supabase.fetchUserClasses();
      if (rows.isEmpty) return;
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

  // ---- Weather ----
  WeatherData? _weatherData;
  WeatherData? get weather => _weatherData;
  List<String> _weatherSuggestions = const [];
  List<String> get weatherSuggestions => _weatherSuggestions;

  bool _weatherUnavailable = false;
  bool get weatherUnavailable => _weatherUnavailable;

  Future<void> refreshWeather() async {
    final w = await _weather.getCurrentWeather('Northridge');
    if (w != null) {
      _weatherData = w;
      _weatherSuggestions =
          _weather.getFoodSuggestions(w.temperature, w.condition);
    }
    _weatherUnavailable = _weatherData == null;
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
    notifyListeners();
  }

  BudgetTier _budget = BudgetTier.balanced;
  BudgetTier get budget => _budget;
  void setBudget(BudgetTier b) {
    _budget = b;
    notifyListeners();
    refreshAiHint();
  }

  MealGoal _goal = MealGoal.balanced;
  MealGoal get goal => _goal;
  void setGoal(MealGoal g) {
    _goal = g;
    notifyListeners();
    refreshAiHint();
  }

  bool _initialLoad = true;
  bool get initialLoad => _initialLoad;
  Future<void> primeLoad() async {
    _deals = await _dealsRepository.fetchDeals();
    _initialLoad = false;
    notifyListeners();
  }

  // ---- AI hint (Groq, fast) ----
  String _aiHint = 'Loading AI tip…';
  String get aiHint => _aiHint;

  Future<void> refreshAiHint() async {
    final best = bestDealToday;
    if (best == null) return;
    final fallback =
        '${best.store.name} has ${best.name} for \$${best.price.toStringAsFixed(2)} '
        '— grab it before the lunch rush.';
    _aiHint = fallback;
    notifyListeners();
    final hint = await _groq.shortHint(
      prompt:
          'A CSUN student picked goal=${_goal.label} budget=${_budget.label}. '
          "The best on-campus deal right now is '${best.name}' at "
          '${best.store.name} for \$${best.price.toStringAsFixed(2)}. '
          'Give one concrete tip in 1 short sentence. Do not mention any other '
          'item, price or freebie.',
      fallback: fallback,
      maxSentences: 1,
    );
    _aiHint = hint;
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

  void addClass(ClassBlock c) {
    _classes.add(c);
    notifyListeners();
    _supabase.upsertClass({
      'id': c.id,
      'label': c.label,
      'day': c.day,
      'start_hour': c.startHour,
      'end_hour': c.endHour,
      'location': c.location.name,
    });
  }

  void removeClass(String id) {
    _classes.removeWhere((c) => c.id == id);
    notifyListeners();
    _supabase.deleteClass(id);
  }

  void clearClasses() {
    _classes.clear();
    notifyListeners();
  }

  // Matador Money / dining-dollars balance the student wants to budget for
  // the week. Independent from cash budget — many CSUN students get a fixed
  // amount per semester loaded onto their card.
  double _diningBalance = 75.0;
  double get diningBalance => _diningBalance;
  void setDiningBalance(double v) {
    _diningBalance = v < 0 ? 0 : v;
    notifyListeners();
  }

  // What the student prefers when there's a meal gap.
  bool _preferDormCooking = true;
  bool get preferDormCooking => _preferDormCooking;
  void setPreferDormCooking(bool v) {
    _preferDormCooking = v;
    notifyListeners();
  }

  @override
  void dispose() {
    _groq.dispose();
    super.dispose();
  }
}
