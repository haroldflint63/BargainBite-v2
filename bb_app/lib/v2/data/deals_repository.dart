import 'package:flutter/foundation.dart';

import '../services/supabase_service.dart';
import 'models.dart';
import 'sample_data.dart';

/// Reads the example deals from the database. Without a database, or when it
/// does not answer or is empty, the same list comes from the app itself.
///
/// The app never writes deals. `supabase/schema.sql` fills the table.
class DealsRepository {
  DealsRepository({SupabaseService? supabase})
      : _supabase = supabase ?? SupabaseService.instance;

  final SupabaseService _supabase;

  Future<List<Deal>> fetchDeals() async {
    if (!_supabase.isReady) {
      return SampleData.deals;
    }

    try {
      final rows = await _supabase.fetchDeals();
      final deals = rows.map(dealFromRow).whereType<Deal>().toList();
      return deals.isEmpty ? SampleData.deals : deals;
    } catch (e, st) {
      debugPrint('[DealsRepository] fetch failed: $e\n$st');
      return SampleData.deals;
    }
  }

  /// Maps a raw Supabase row to a `Deal`. Returns null if required fields
  /// are missing or invalid, or the referenced store is unknown locally.
  @visibleForTesting
  static Deal? dealFromRow(Map<String, dynamic> row) {
    final id = row['id'] as String?;
    final name = row['name'] as String?;
    final storeId = row['store_id'] as String?;
    if (id == null || name == null || storeId == null) return null;

    Store? store;
    try {
      store = SampleData.store(storeId);
    } catch (_) {
      return null;
    }

    double? toDouble(Object? v) =>
        v == null ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
    int toInt(Object? v, [int def = 0]) =>
        v == null ? def : (v is num ? v.toInt() : int.tryParse('$v') ?? def);

    final price = toDouble(row['price']);
    if (price == null || price <= 0) return null;
    final badgeNames = (row['badges'] as List?) ?? const [];

    return Deal(
      id: id,
      name: name,
      emoji: row['emoji'] as String? ?? '🍽️',
      store: store,
      price: price,
      regularPrice: toDouble(row['regular_price']),
      servings: 1,
      calories: toInt(row['calories'], 400),
      proteinGrams: toInt(row['protein'], 12),
      badges: [
        for (final b in DealBadge.values)
          if (badgeNames.contains(b.name)) b,
      ],
      imageUrl: row['image_url'] as String?,
      aiReasoning:
          row['ai_reasoning'] as String? ?? 'Pulled from the live deals feed.',
    );
  }
}
