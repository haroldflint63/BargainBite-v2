import 'package:postgres/postgres.dart';
import '../models/model_pricesubmission.dart';

class AppDatabasePriceSubmissionCrud {
  final PostgreSQLConnection connection;

  AppDatabasePriceSubmissionCrud(this.connection);

  Future<void> insertPriceSubmission(PriceSubmission priceSubmission) async {
    await connection.query('''
      INSERT INTO public.price_submissions (food_id, store_id, submitted_price, comment, submitted_at, status, reviewed_by, reviewed_at, review_comment, submitted_by)
      VALUES (@foodId, @storeId, @submittedPrice, @comment, @submittedAt, @status, @reviewedBy, @reviewedAt, @reviewComment, @submittedBy)
    ''', substitutionValues: {
      'foodId': priceSubmission.food?.id,
      'storeId': priceSubmission.store?.id,
      'submittedPrice': priceSubmission.submittedPrice,
      'comment': priceSubmission.comment,
      'submittedAt': priceSubmission.submittedAt?.toIso8601String(),
      'status': priceSubmission.status,
      'reviewedBy': priceSubmission.reviewedBy,
      'reviewedAt': priceSubmission.reviewedAt?.toIso8601String(),
      'reviewComment': priceSubmission.reviewComment,
      'submittedBy': priceSubmission.submittedBy,
    });
  }

  Future<void> updatePriceSubmission(PriceSubmission priceSubmission) async {
    if (priceSubmission.id == null) {
      throw ArgumentError('PriceSubmission id is required for update');
    }
    await connection.query('''
      UPDATE public.price_submissions
      SET food_id = @foodId,
          store_id = @storeId,
          submitted_price = @submittedPrice,
          comment = @comment,
          submitted_at = @submittedAt,
          status = @status,
          reviewed_by = @reviewedBy,
          reviewed_at = @reviewedAt,
          review_comment = @reviewComment,
          submitted_by = @submittedBy
      WHERE submission_id = @id
    ''', substitutionValues: {
      'foodId': priceSubmission.food?.id,
      'storeId': priceSubmission.store?.id,
      'submittedPrice': priceSubmission.submittedPrice,
      'comment': priceSubmission.comment,
      'submittedAt': priceSubmission.submittedAt?.toIso8601String(),
      'status': priceSubmission.status,
      'reviewedBy': priceSubmission.reviewedBy,
      'reviewedAt': priceSubmission.reviewedAt?.toIso8601String(),
      'reviewComment': priceSubmission.reviewComment,
      'submittedBy': priceSubmission.submittedBy,
      'id': priceSubmission.id,
    });
  }

  Future<void> deletePriceSubmission(int id) async {
    await connection.query(
      'DELETE FROM public.price_submissions WHERE submission_id = @id',
      substitutionValues: {'id': id},
    );
  }

  Future<PriceSubmission?> getPriceSubmissionById(int id) async {
    List<List<dynamic>> results = await connection.query(
      'SELECT submission_id, food_id, store_id, submitted_price, comment, submitted_at, status, reviewed_by, reviewed_at, review_comment, submitted_by FROM public.price_submissions WHERE submission_id = @id',
      substitutionValues: {'id': id},
    );
    if (results.isEmpty) return null;
    final row = results.first;
    final json = <String, dynamic>{
      'id': row[0],
      'food': {'id': row[1]},
      'store': {'id': row[2]},
      'submittedPrice': row[3],
      'comment': row[4],
      'submittedAt': row[5]?.toString(),
      'status': row[6],
      'reviewedBy': row[7],
      'reviewedAt': row[8]?.toString(),
      'reviewComment': row[9],
      'submittedBy': row[10],
    };
    return PriceSubmission.fromJson(json);
  }

  Future<List<PriceSubmission>> getAllPriceSubmissions() async {
    List<List<dynamic>> results = await connection.query(
      'SELECT submission_id, food_id, store_id, submitted_price, comment, submitted_at, status, reviewed_by, reviewed_at, review_comment, submitted_by FROM public.price_submissions',
    );
    return results.map((row) {
      final json = <String, dynamic>{
        'id': row[0],
        'food': {'id': row[1]},
        'store': {'id': row[2]},
        'submittedPrice': row[3],
        'comment': row[4],
        'submittedAt': row[5]?.toString(),
        'status': row[6],
        'reviewedBy': row[7],
        'reviewedAt': row[8]?.toString(),
        'reviewComment': row[9],
        'submittedBy': row[10],
      };
      return PriceSubmission.fromJson(json);
    }).toList();
  }
}
