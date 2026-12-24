import 'model_food_item.dart';
import 'model_foodstore.dart';

class PriceSubmission {
  int? id;
  FoodItem? food;
  FoodStore? store;
  double? submittedPrice;
  String? comment;
  DateTime? submittedAt;
  String? status;
  int? reviewedBy;
  DateTime? reviewedAt;
  String? reviewComment;
  String? submittedBy;

  PriceSubmission({
    this.id,
    this.food,
    this.store,
    this.submittedPrice,
    this.comment,
    this.submittedAt,
    this.status,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewComment,
    this.submittedBy,
  });

  factory PriceSubmission.fromJson(Map<String, dynamic> json) {
    return PriceSubmission(
      id: json['id'] as int?,
      food: json['food'] != null ? FoodItem.fromJson(json['food']) : null,
      store: json['store'] != null ? FoodStore.fromJson(json['store']) : null,
      submittedPrice: (json['submittedPrice'] as num?)?.toDouble(),
      comment: json['comment'] as String?,
      submittedAt: json['submittedAt'] != null
          ? DateTime.parse(json['submittedAt'])
          : null,
      status: json['status'] as String?,
      reviewedBy: json['reviewedBy'] as int?,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.parse(json['reviewedAt'])
          : null,
      reviewComment: json['reviewComment'] as String?,
      submittedBy: json['submittedBy'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'food': food?.toJson(),
      'store': store?.toJson(),
      'submittedPrice': submittedPrice,
      'comment': comment,
      'submittedAt': submittedAt?.toIso8601String(),
      'status': status,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt?.toIso8601String(),
      'reviewComment': reviewComment,
      'submittedBy': submittedBy,
    };
  }
}
