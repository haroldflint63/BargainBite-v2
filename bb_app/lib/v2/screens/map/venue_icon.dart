import 'package:flutter/material.dart';

IconData venueIcon(String kind) => switch (kind.toLowerCase()) {
      final k when k.contains('coffee') => Icons.local_cafe_outlined,
      final k when k.contains('burger') => Icons.lunch_dining_outlined,
      final k when k.contains('japanese') => Icons.set_meal_outlined,
      final k when k.contains('pizza') => Icons.local_pizza_outlined,
      final k when k.contains('asian') || k.contains('bowl') =>
        Icons.rice_bowl_outlined,
      final k when k.contains('market') => Icons.storefront_outlined,
      _ => Icons.restaurant_outlined,
    };
