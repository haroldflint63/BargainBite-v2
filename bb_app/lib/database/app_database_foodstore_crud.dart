import 'package:postgres/postgres.dart';
import '../models/model_foodstore.dart';

class AppDatabaseFoodStoreCrud {
  final PostgreSQLConnection connection;

  AppDatabaseFoodStoreCrud(this.connection);

  Future<void> insertFoodStore(FoodStore foodStore) async {
    await connection.query('''
      INSERT INTO public.food_stores (name, location, opening, closing, days_open, days_closed)
      VALUES (@name, @location, @opening, @closing, @daysOpen, @daysClosed)
    ''', substitutionValues: {
      'name': foodStore.name,
      'location': foodStore.location,
      'opening': foodStore.opening,
      'closing': foodStore.closing,
      'daysOpen': foodStore.daysOpen,
      'daysClosed': foodStore.daysClosed,
    });
  }

  Future<int?> getFoodStoreIdByName(String name) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT store_id FROM public.food_stores WHERE name = @name LIMIT 1',
      substitutionValues: {'name': name},
    );
    if (results.isEmpty) return null;
    return results.first[0] as int?;
  }

  Future<void> updateFoodStore(FoodStore foodStore) async {
    if (foodStore.id == null) {
      throw ArgumentError('FoodStore id is required for update');
    }
    await connection.query('''
      UPDATE public.food_stores
      SET name = @name,
          location = @location,
          opening = @opening,
          closing = @closing,
          days_open = @daysOpen,
          days_closed = @daysClosed
      WHERE store_id = @id
    ''', substitutionValues: {
      'name': foodStore.name,
      'location': foodStore.location,
      'opening': foodStore.opening,
      'closing': foodStore.closing,
      'daysOpen': foodStore.daysOpen,
      'daysClosed': foodStore.daysClosed,
      'id': foodStore.id,
    });
  }

  Future<void> deleteFoodStore(int id) async {
    await connection.query(
        'DELETE FROM public.food_stores WHERE store_id = @id',
        substitutionValues: {'id': id});
  }

  Future<FoodStore?> getFoodStoreById(int id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT store_id, name, location, opening, closing, days_open, days_closed FROM public.food_stores WHERE store_id = @id',
      substitutionValues: {'id': id},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': row[0],
      'name': row[1],
      'location': row[2],
      'opening': row[3]?.toString(),
      'closing': row[4]?.toString(),
      'daysOpen': List<String>.from(row[5] ?? []),
      'daysClosed': List<String>.from(row[6] ?? []),
    };
    return FoodStore.fromJson(json);
  }

  Future<List<FoodStore>> getAllFoodStores() async {
    List<List<dynamic>> results = await connection.query(
      'SELECT store_id, name, location, opening, closing, days_open, days_closed FROM public.food_stores',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'id': row[0],
        'name': row[1],
        'location': row[2],
        'opening': row[3]?.toString(),
        'closing': row[4]?.toString(),
        'daysOpen': List<String>.from(row[5] ?? []),
        'daysClosed': List<String>.from(row[6] ?? []),
      };
      return FoodStore.fromJson(json);
    }).toList();
  }
}
