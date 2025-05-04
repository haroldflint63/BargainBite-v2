class FoodItem {
  int? id;
  String name;
  String? description;
  DateTime? createdAt;
  int? calories;
  int? carbohydrates;
  int? fat;
  bool? isVegan;
  double? protein;
  String? ingredientsList;
  String? nutrition;

  FoodItem({
    this.id,
    required this.name,
    this.description,
    this.createdAt,
    this.calories,
    this.carbohydrates,
    this.fat,
    this.isVegan,
    this.protein,
    this.ingredientsList,
    this.nutrition,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'] as int?,
      name: json['name'] as String,
      description: json['description'] as String?,
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      calories: json['calories'] as int?,
      carbohydrates: json['carbohydrates'] as int?,
      fat: json['fat'] as int?,
      isVegan: json['isVegan'] as bool?,
      protein: (json['protein'] as num?)?.toDouble(),
      ingredientsList: json['ingredientsList'] as String?,
      nutrition: json['nutrition'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'createdAt': createdAt?.toIso8601String(),
      'calories': calories,
      'carbohydrates': carbohydrates,
      'fat': fat,
      'isVegan': isVegan,
      'protein': protein,
      'ingredientsList': ingredientsList,
      'nutrition': nutrition,
    };
  }
}
