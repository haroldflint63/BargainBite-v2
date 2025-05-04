class StoreFoodItemId {
  final dynamic storeId;
  final dynamic foodId;

  StoreFoodItemId(this.storeId, this.foodId);

  factory StoreFoodItemId.fromJson(Map<String, dynamic> json) {
    return StoreFoodItemId(
      json['storeId'],
      json['foodId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'storeId': storeId,
      'foodId': foodId,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoreFoodItemId &&
          runtimeType == other.runtimeType &&
          storeId == other.storeId &&
          foodId == other.foodId;

  @override
  int get hashCode => storeId.hashCode ^ foodId.hashCode;
}
