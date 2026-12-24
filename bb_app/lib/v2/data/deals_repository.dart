import 'package:flutter/foundation.dart';

import '../services/supabase_service.dart';
import 'models.dart';
import 'sample_data.dart';

/// Single source of truth for deals.
///
/// Behaviour:
///   * If Supabase is configured AND has rows in `deals`, those rows win.
///   * If the table is empty or unreachable, sample data is served. Clients never
///     write deals: `supabase/schema.sql` creates and seeds the table.
///   * If Supabase is NOT configured (no URL/key), we serve sample data so
///     the app keeps working offline / in dev.
///
/// Errors are caught and the fallback list is returned — repositories should
/// never throw at the call site of a UI build.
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
