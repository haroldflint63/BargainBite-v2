import 'model_foodstore.dart';
import 'model_food_item.dart';
import 'model_storefooditemid.dart';

class StoreFoodItem {
  final StoreFoodItemId id;
  final FoodStore store;
  final FoodItem food;
  double? price;
  int? quantity;
  bool? available;

  StoreFoodItem({
    required this.id,
    required this.store,
    required this.food,
    this.price,
    this.quantity,
    this.available,
  });

  // Convenience constructor to create StoreFoodItem from store and food with other fields
  StoreFoodItem.create({
    required this.store,
    required this.food,
    this.price,
    this.quantity,
    this.available,
  }) : id = StoreFoodItemId(store.id, food.id);

  factory StoreFoodItem.fromJson(Map<String, dynamic> json) {
    return StoreFoodItem(
      id: StoreFoodItemId.fromJson(json['id']),
      store: FoodStore.fromJson(json['store']),
      food: FoodItem.fromJson(json['food']),
      price: (json['price'] as num?)?.toDouble(),
      quantity: json['quantity'] as int?,
      available: json['available'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.toJson(),
      'store': store.toJson(),
      'food': food.toJson(),
      'price': price,
      'quantity': quantity,
      'available': available,
    };
  }
}
