import 'package:flutter/foundation.dart';

import '../../services/groq_service.dart';
import '../../services/weather_service.dart';
import 'models.dart';
import 'sample_data.dart';

class BBAppState extends ChangeNotifier {
  BBAppState({GroqService? groq, WeatherService? weather})
      : _groq = groq ?? GroqService(),
        _weather = weather ?? WeatherService();

  final GroqService _groq;
  final WeatherService _weather;

  // ---- Weather ----
  WeatherData? _weatherData;
  WeatherData? get weather => _weatherData;
  List<String> _weatherSuggestions = const [];
  List<String> get weatherSuggestions => _weatherSuggestions;

  Future<void> refreshWeather() async {
    final w = await _weather.getCurrentWeather('Northridge');
    if (w != null) {
      _weatherData = w;
      _weatherSuggestions = _weather.getFoodSuggestions(w.temperature, w.condition);
      notifyListeners();
    }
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
    await Future.delayed(const Duration(milliseconds: 500));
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
          'Give one concrete tip in 1 short sentence.',
      fallback: fallback,
      maxSentences: 1,
    );
    _aiHint = hint;
    notifyListeners();
  }

  // ---- Computed views ----

  List<Deal> get visibleDeals {
    final q = _query.trim().toLowerCase();
    var list = SampleData.deals.where((d) {
      if (q.isEmpty) return true;
      return d.name.toLowerCase().contains(q) ||
          d.store.name.toLowerCase().contains(q);
    }).toList();
    switch (_goal) {
      case MealGoal.highProtein:
        list.sort((a, b) => b.proteinPerDollar.compareTo(a.proteinPerDollar));
      case MealGoal.cheapest:
        list.sort((a, b) => a.price.compareTo(b.price));
      case MealGoal.balanced:
        list.sort(
            (a, b) => b.caloriesPerDollar.compareTo(a.caloriesPerDollar));
    }
    return list;
  }

  WeeklyPlan buildPlan() =>
      WeeklyPlan(budget: _budget.amount, meals: SampleData.sampleMeals());

  Deal? get bestDealToday {
    final list = visibleDeals;
    if (list.isEmpty) return null;
    return list.firstWhere(
      (d) => d.badges.contains(DealBadge.bestValue),
      orElse: () => list.first,
    );
  }

  double get estimatedDailyCost {
    final plan = buildPlan();
    return plan.totalCost; // 4 sample meals = a typical campus day
  }

  @override
  void dispose() {
    _groq.dispose();
    super.dispose();
  }
}
