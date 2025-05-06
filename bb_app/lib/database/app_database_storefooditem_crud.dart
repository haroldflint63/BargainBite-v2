import 'package:postgres/postgres.dart';
import '../models/model_storefooditem.dart';
import '../models/model_storefooditemid.dart';

class AppDatabaseStoreFoodItemCrud {
  final PostgreSQLConnection connection;

  AppDatabaseStoreFoodItemCrud(this.connection);

  Future<void> insertStoreFoodItem(StoreFoodItem storeFoodItem) async {
    await connection.query('''
      INSERT INTO public.store_food_items (store_id, food_id, price, quantity, available)
      VALUES (@storeId, @foodId, @price, @quantity, @available)
    ''', substitutionValues: {
      'storeId': storeFoodItem.id.storeId,
      'foodId': storeFoodItem.id.foodId,
      'price': storeFoodItem.price,
      'quantity': storeFoodItem.quantity,
      'available': storeFoodItem.available,
    });
  }

  Future<void> updateStoreFoodItem(StoreFoodItem storeFoodItem) async {
    await connection.query('''
      UPDATE public.store_food_items
      SET price = @price,
          quantity = @quantity,
          available = @available
      WHERE store_id = @storeId AND food_id = @foodId
    ''', substitutionValues: {
      'price': storeFoodItem.price,
      'quantity': storeFoodItem.quantity,
      'available': storeFoodItem.available,
      'storeId': storeFoodItem.id.storeId,
      'foodId': storeFoodItem.id.foodId,
    });
  }

  Future<void> deleteStoreFoodItem(StoreFoodItemId id) async {
    await connection.query(
      'DELETE FROM public.store_food_items WHERE store_id = @storeId AND food_id = @foodId',
      substitutionValues: {
        'storeId': id.storeId,
        'foodId': id.foodId,
      },
    );
  }

  Future<StoreFoodItem?> getStoreFoodItemById(StoreFoodItemId id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT store_id, food_id, price, quantity, available FROM public.store_food_items WHERE store_id = @storeId AND food_id = @foodId',
      substitutionValues: {
        'storeId': id.storeId,
        'foodId': id.foodId,
      },
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': {'storeId': row[0], 'foodId': row[1]},
      'price': row[2],
      'quantity': row[3],
      'available': row[4],
    };
    // Note: store and food objects are not fully loaded here, only ids
    return StoreFoodItem.fromJson(json);
  }

  Future<List<StoreFoodItem>> getAllStoreFoodItems() async {
    try {
      List<List<dynamic>> results = await connection.query('''
      SELECT sfi.store_id, sfi.food_id, sfi.price, sfi.quantity, sfi.available,
             fs.store_id, fs.name, fs.location,
             fi.food_id, fi.name, fi.calories, fi.protein, fi.fat, fi.carbohydrates
      FROM public.store_food_items sfi
      JOIN public.food_stores fs ON sfi.store_id = fs.store_id
      JOIN public.food_items fi ON sfi.food_id = fi.food_id
        ''');

      return results.map((row) {
        final priceValue = row[2];
        double? priceDouble;
        if (priceValue is String) {
          priceDouble = double.tryParse(priceValue);
        } else if (priceValue is num) {
          priceDouble = priceValue.toDouble();
        } else {
          priceDouble = null;
        }
        final json = <String, dynamic>{
          'id': {'storeId': row[0], 'foodId': row[1]},
          'price': priceDouble,
          'quantity': row[3],
          'available': row[4],
          'store': {
            'id': row[5],
            'name': row[6],
            'location': row[7],
          },
          'food': {
            'id': row[8],
            'name': row[9],
            'calories': row[10],
            'protein': row[11],
            'fat': row[12],
            'carbohydrates': row[13],
          },
        };
        return StoreFoodItem.fromJson(json);
      }).toList();
    } catch (e) {
      print("ERROR in getAllStoreFoodItems query: $e");
      rethrow;
    }
  }
}
