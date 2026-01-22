/// Enhanced food item model with nutrition, dietary info, and popularity
class FoodItemEnhanced {
  final String name;
  final double price;
  final String category;
  final String? dealType;
  final List<String> dietaryTags; // vegan, vegetarian, gluten-free, etc.
  final Map<String, dynamic>? nutrition; // calories, protein, carbs, fat
  final double popularity; // 0.0 to 1.0
  final bool isTrending;
  final String? imageUrl;
  final String description;
  final List<String> allergens;
  final int prepTime; // minutes
  
  const FoodItemEnhanced({
    required this.name,
    required this.price,
    required this.category,
    this.dealType,
    this.dietaryTags = const [],
    this.nutrition,
    this.popularity = 0.5,
    this.isTrending = false,
    this.imageUrl,
    this.description = '',
    this.allergens = const [],
    this.prepTime = 15,
  });
  
  /// Calculate health score based on nutrition
  String get healthScore {
    if (nutrition == null) return 'Unknown';
    
    final calories = nutrition!['calories'] as int? ?? 0;
    final fat = nutrition!['fat'] as int? ?? 0;
    
    if (calories < 200 && fat < 10) return 'Excellent 💚';
    if (calories < 400 && fat < 20) return 'Good 🟢';
    if (calories < 600 && fat < 30) return 'Fair 🟡';
    return 'Moderate 🟠';
  }
  
  /// Check if item matches dietary preference
  bool matchesDietaryPreference(String preference) {
    return dietaryTags.any((tag) => 
      tag.toLowerCase().contains(preference.toLowerCase()));
  }
  
  /// Get price after discount
  double get discountedPrice {
    if (dealType == null) return price;
    
    if (dealType!.contains('50%')) return price * 0.5;
    if (dealType!.contains('30%')) return price * 0.7;
    if (dealType!.contains('25%')) return price * 0.75;
    if (dealType!.contains('20%')) return price * 0.8;
    if (dealType!.contains('15%')) return price * 0.85;
    
    return price;
  }
  
  /// Get savings amount
  double get savings => price - discountedPrice;
  
  /// Get discount percentage
  String? get discountPercentage {
    if (dealType == null) return null;
    final percent = ((savings / price) * 100).round();
    return '$percent%';
  }
}
