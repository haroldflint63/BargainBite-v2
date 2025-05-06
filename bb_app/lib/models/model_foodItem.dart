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
    try {
      DateTime? createdAt;
      if (json['createdAt'] != null) {
        if (json['createdAt'] is DateTime) {
          createdAt = json['createdAt'] as DateTime;
        } else if (json['createdAt'] is String) {
          createdAt = DateTime.tryParse(json['createdAt']);
        } else if (json['createdAt'] is int) {
          // Handle timestamp in milliseconds since epoch
          createdAt = DateTime.fromMillisecondsSinceEpoch(json['createdAt']);
        } else {
          // Log unexpected type
          print(
              "DEBUG: Unexpected createdAt type: \${json['createdAt'].runtimeType}");
        }
      }
      // Validate required 'name' field
      if (json['name'] == null ||
          json['name'] is! String ||
          (json['name'] as String).isEmpty) {
        throw FormatException(
            "Invalid or missing 'name' field in FoodItem JSON: \${json['name']}");
      }

      int? parseInt(dynamic value) {
        if (value == null) return null;
        if (value is int) return value;
        if (value is String) return int.tryParse(value);
        if (value is double) return value.toInt();
        return null;
      }

      double? parseDouble(dynamic value) {
        if (value == null) return null;
        if (value is double) return value;
        if (value is int) return value.toDouble();
        if (value is String) return double.tryParse(value);
        return null;
      }

      bool? parseBool(dynamic value) {
        if (value == null) return null;
        if (value is bool) return value;
        if (value is String) {
          if (value.toLowerCase() == 'true') return true;
          if (value.toLowerCase() == 'false') return false;
        }
        return null;
      }

      return FoodItem(
        id: parseInt(json['id']),
        name: json['name'] as String,
        description: json['description'] as String?,
        createdAt: createdAt,
        calories: parseInt(json['calories']),
        carbohydrates: parseInt(json['carbohydrates']),
        fat: parseInt(json['fat']),
        isVegan: parseBool(json['isVegan']),
        protein: parseDouble(json['protein']),
        ingredientsList: json['ingredientsList'] as String?,
        nutrition: json['nutrition'] as String?,
      );
    } catch (e, stacktrace) {
      print('ERROR: Failed to parse FoodItem from json: \$e');
      print('JSON data: \$json');
      print(stacktrace);
      rethrow;
    }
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
