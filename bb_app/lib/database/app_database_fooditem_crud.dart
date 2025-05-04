import 'package:postgres/postgres.dart';
import '../models/model_foodItem.dart';

class AppDatabaseFoodItemCrud {
  final PostgreSQLConnection connection;

  AppDatabaseFoodItemCrud(this.connection);

  Future<void> insertFoodItem(FoodItem foodItem) async {
    await connection.query('''
      INSERT INTO public.food_items (name, description, created_at, calories, carbohydrates, fat, is_vegan, protein, ingredients_list, nutrition)
      VALUES (@name, @description, @createdAt, @calories, @carbohydrates, @fat, @isVegan, @protein, @ingredientsList, @nutrition)
    ''', substitutionValues: {
      'name': foodItem.name,
      'description': foodItem.description,
      'createdAt': foodItem.createdAt?.toIso8601String(),
      'calories': foodItem.calories,
      'carbohydrates': foodItem.carbohydrates,
      'fat': foodItem.fat,
      'isVegan': foodItem.isVegan,
      'protein': foodItem.protein,
      'ingredientsList': foodItem.ingredientsList,
      'nutrition': foodItem.nutrition,
    });
  }

  Future<void> updateFoodItem(FoodItem foodItem) async {
    if (foodItem.id == null) {
      throw ArgumentError('FoodItem id is required for update');
    }
    await connection.query('''
      UPDATE public.food_items
      SET name = @name,
          description = @description,
          created_at = @createdAt,
          calories = @calories,
          carbohydrates = @carbohydrates,
          fat = @fat,
          is_vegan = @isVegan,
          protein = @protein,
          ingredients_list = @ingredientsList,
          nutrition = @nutrition
      WHERE food_id = @id
    ''', substitutionValues: {
      'name': foodItem.name,
      'description': foodItem.description,
      'createdAt': foodItem.createdAt?.toIso8601String(),
      'calories': foodItem.calories,
      'carbohydrates': foodItem.carbohydrates,
      'fat': foodItem.fat,
      'isVegan': foodItem.isVegan,
      'protein': foodItem.protein,
      'ingredientsList': foodItem.ingredientsList,
      'nutrition': foodItem.nutrition,
      'id': foodItem.id,
    });
  }

  Future<void> deleteFoodItem(int id) async {
    await connection.query('DELETE FROM public.food_items WHERE food_id = @id',
        substitutionValues: {'id': id});
  }

  Future<FoodItem?> getFoodItemById(int id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT food_id, name, description, created_at, calories, carbohydrates, fat, is_vegan, protein, ingredients_list, nutrition FROM public.food_items WHERE food_id = @id',
      substitutionValues: {'id': id},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': row[0],
      'name': row[1],
      'description': row[2],
      'createdAt': row[3]?.toString(),
      'calories': row[4],
      'carbohydrates': row[5],
      'fat': row[6],
      'isVegan': row[7],
      'protein': row[8],
      'ingredientsList': row[9],
      'nutrition': row[10],
    };
    return FoodItem.fromJson(json);
  }

  Future<List<FoodItem>> getAllFoodItems() async {
    List<List<dynamic>> results = await connection.query(
      'SELECT food_id, name, description, created_at, calories, carbohydrates, fat, is_vegan, protein, ingredients_list, nutrition FROM public.food_items',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'id': row[0],
        'name': row[1],
        'description': row[2],
        'createdAt': row[3]?.toString(),
        'calories': row[4],
        'carbohydrates': row[5],
        'fat': row[6],
        'isVegan': row[7],
        'protein': row[8],
        'ingredientsList': row[9],
        'nutrition': row[10],
      };
      return FoodItem.fromJson(json);
    }).toList();
  }
}
