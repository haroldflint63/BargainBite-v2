import 'package:flutter/material.dart';

import '../widgets/bb_widgets.dart';
import 'csun_data.dart';

export 'recipe.dart';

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
    required this.venueId,
    required this.name,
    required this.emoji,
    required this.brandColor,
    required this.lat,
    required this.lng,
  });
  final String id;

  /// The matching [CsunVenue].
  final String venueId;
  final String name;
  final String emoji;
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
    required this.aiReasoning,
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

// ---------- CSUN class schedule ----------

/// One meeting of a class. A class that meets three days a week is three blocks
/// with the same [courseId].
class ClassBlock {
  const ClassBlock({
    required this.id,
    required this.label,
    required this.day,
    int startHour = 0,
    int endHour = 0,
    int? start,
    int? end,
    required this.location,
    String? courseId,
    this.title = '',
    this.room = '',
    this.online = false,
    this.firstDay,
    this.lastDay,
    this.reminderMinutes,
  })  : start = start ?? startHour * 60,
        end = end ?? endHour * 60,
        courseId = courseId ?? id;

  final String id;
  final String courseId;

  /// Course number, such as "COMP 110".
  final String label;

  /// Course name, such as "Introduction to Algorithms". Empty when not given.
  final String title;

  /// 0 = Monday, 6 = Sunday.
  final int day;

  /// Minutes after midnight.
  final int start;
  final int end;

  final CampusBuilding location;
  final String room;
  final bool online;

  /// First and last day of the semester. Null means every week.
  final DateTime? firstDay;
  final DateTime? lastDay;

  /// How long before class to remind the student. Null means no reminder.
  final int? reminderMinutes;

  /// Whole hours that cover the class.
  int get startHour => start ~/ 60;
  int get endHour => (end + 59) ~/ 60;

  String get timeLabel => '${formatMinute(start)} to ${formatMinute(end)}';

  String get placeLabel => online
      ? 'Online'
      : room.isEmpty
          ? location.label
          : '${location.label}, room $room';

  bool overlaps(int day, int start, int end) =>
      this.day == day && start < this.end && end > this.start;

  /// Whether the class meets in the seven days that start on [monday].
  bool meetsInWeekOf(DateTime monday) {
    final date = DateTime(monday.year, monday.month, monday.day + day);
    return (firstDay == null || !date.isBefore(firstDay!)) &&
        (lastDay == null || !date.isAfter(lastDay!));
  }
}
