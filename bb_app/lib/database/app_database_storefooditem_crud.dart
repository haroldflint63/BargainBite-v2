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
    List<List<dynamic>> results = await connection.query(
      'SELECT store_id, food_id, price, quantity, available FROM public.store_food_items',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'id': {'storeId': row[0], 'foodId': row[1]},
        'price': row[2],
        'quantity': row[3],
        'available': row[4],
      };
      return StoreFoodItem.fromJson(json);
    }).toList();
  }
}
