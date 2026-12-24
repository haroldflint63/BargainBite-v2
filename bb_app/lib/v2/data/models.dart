import 'package:flutter/material.dart';

import '../widgets/bb_widgets.dart';
import 'csun_data.dart';

enum DealBadge { bestValue, highProtein, cheapestNearby, bulkDeal }

extension DealBadgeUI on DealBadge {
  AIBadge build() {
    switch (this) {
      case DealBadge.bestValue:
        return AIBadge.bestValue();
      case DealBadge.highProtein:
        return AIBadge.highProtein();
      case DealBadge.cheapestNearby:
        return AIBadge.cheapestNearby();
      case DealBadge.bulkDeal:
        return AIBadge.bulkDeal();
    }
  }
}

class Store {
  const Store({
    required this.id,
    required this.name,
    required this.emoji,
    required this.distanceMiles,
    required this.brandColor,
    required this.lat,
    required this.lng,
  });
  final String id;
  final String name;
  final String emoji;
  final double distanceMiles;
  final Color brandColor;
  final double lat;
  final double lng;
}

class Deal {
  const Deal({
    required this.id,
    required this.name,
    required this.emoji,
    required this.store,
    required this.price,
    required this.servings,
    required this.calories,
    required this.proteinGrams,
    required this.badges,
    this.imageUrl,
    this.regularPrice,
    this.bulkSavings,
    this.aiReasoning =
        'Selected because the price-per-protein is well below the campus median, and the store is a short walk from the USU.',
    this.alternatives = const [],
    this.storeBrandSwap,
  });

  final String id;
  final String name;
  final String emoji;
  final String? imageUrl;
  final Store store;
  final double price;
  final double? regularPrice;
  final int servings;
  final int calories;
  final int proteinGrams;
  final List<DealBadge> badges;
  final double? bulkSavings;
  final String aiReasoning;
  final List<String> alternatives;
  final String? storeBrandSwap;

  double get pricePerServing => price / servings;
  double get caloriesPerDollar => calories / price;
  double get proteinPerDollar => proteinGrams / price;
  double? get savingsPct => regularPrice == null
      ? null
      : ((regularPrice! - price) / regularPrice!) * 100;
}

class Meal {
  const Meal({
    required this.name,
    required this.emoji,
    required this.deals,
    required this.prepMinutes,
  });
  final String name;
  final String emoji;
  final List<Deal> deals;
  final int prepMinutes;

  double get cost => deals.fold(0, (s, d) => s + d.pricePerServing);
  int get protein =>
      deals.fold(0, (s, d) => s + (d.proteinGrams ~/ d.servings));
  int get calories => deals.fold(0, (s, d) => s + (d.calories ~/ d.servings));
}

enum BudgetTier { lean, balanced, comfort }

extension BudgetTierExt on BudgetTier {
  double get amount {
    switch (this) {
      case BudgetTier.lean:
        return 20;
      case BudgetTier.balanced:
        return 40;
      case BudgetTier.comfort:
        return 60;
    }
  }

  String get label => '\$${amount.toStringAsFixed(0)}';

  String get subtitle {
    switch (this) {
      case BudgetTier.lean:
        return 'Bare-bones — staples only';
      case BudgetTier.balanced:
        return 'Most CSUN students pick this';
      case BudgetTier.comfort:
        return 'Variety + treats';
    }
  }
}

enum MealGoal { highProtein, cheapest, balanced }

extension MealGoalExt on MealGoal {
  String get label {
    switch (this) {
      case MealGoal.highProtein:
        return 'High protein';
      case MealGoal.cheapest:
        return 'Cheapest';
      case MealGoal.balanced:
        return 'Balanced';
    }
  }

  IconData get icon {
    switch (this) {
      case MealGoal.highProtein:
        return Icons.fitness_center_rounded;
      case MealGoal.cheapest:
        return Icons.savings_rounded;
      case MealGoal.balanced:
        return Icons.balance_rounded;
    }
  }
}

enum Transport { walk, bus, car }

extension TransportExt on Transport {
  String get label {
    switch (this) {
      case Transport.walk:
        return 'Walk';
      case Transport.bus:
        return 'Bus';
      case Transport.car:
        return 'Car';
    }
  }

  IconData get icon {
    switch (this) {
      case Transport.walk:
        return Icons.directions_walk_rounded;
      case Transport.bus:
        return Icons.directions_bus_rounded;
      case Transport.car:
        return Icons.directions_car_rounded;
    }
  }

  double maxRadiusMiles() {
    switch (this) {
      case Transport.walk:
        return 1.2;
      case Transport.bus:
        return 4;
      case Transport.car:
        return 8;
    }
  }
}

class WeeklyPlan {
  const WeeklyPlan({
    required this.budget,
    required this.meals,
  });
  final double budget;
  final List<Meal> meals;

  double get totalCost => meals.fold(0, (s, m) => s + m.cost);
  double get savingsVsBudget => budget - totalCost;
  int get totalProtein => meals.fold(0, (s, m) => s + m.protein);
  int get totalCalories => meals.fold(0, (s, m) => s + m.calories);
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.minutes,
    required this.estimatedCost,
    required this.calories,
    required this.proteinGrams,
    required this.tags,
    required this.ingredients,
    required this.steps,
    required this.gear,
    required this.dormFriendly,
    this.tip,
    this.dealId,
    this.videoUrl,
    this.videoCreator,
  });

  final String id;
  final String name;
  final String imageUrl;
  final int minutes;
  final double estimatedCost;
  final int calories;
  final int proteinGrams;
  final List<String> tags;
  final List<String> ingredients;
  final List<String> steps;
  final List<String> gear; // e.g. ['microwave', 'bowl', 'fork']
  final bool dormFriendly; // true = no stove / oven required
  final String? tip;
  final String? dealId;
  final String? videoUrl; // YouTube watch URL
  final String? videoCreator; // channel name shown under play button

  /// TheMealDB has no cost, time or nutrition data, so those are estimated.
  bool get isEstimated => id.startsWith('mdb_');

  String? get videoThumbnailUrl {
    final url = videoUrl;
    if (url == null) return null;
    final id = _youtubeId(url);
    if (id == null) return null;
    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  static String? _youtubeId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (uri.queryParameters['v'] != null) return uri.queryParameters['v'];
    final shortsIdx = uri.pathSegments.indexOf('shorts');
    if (shortsIdx != -1 && shortsIdx + 1 < uri.pathSegments.length) {
      return uri.pathSegments[shortsIdx + 1];
    }
    return null;
  }
}

// ---------- CSUN class schedule ----------

/// One class block on the user's weekly schedule.
class ClassBlock {
  const ClassBlock({
    required this.id,
    required this.label,
    required this.day, // 0 = Mon, 6 = Sun
    required this.startHour, // 24h, e.g. 9
    required this.endHour,
    required this.location,
  });

  final String id;
  final String label;
  final int day;
  final int startHour;
  final int endHour;
  final CampusBuilding location;

  int get durationHours => endHour - startHour;
}
