import 'package:flutter/foundation.dart';

import '../services/supabase_service.dart';
import 'models.dart';
import 'sample_data.dart';

/// Single source of truth for deals.
///
/// Behaviour:
///   * If Supabase is configured AND has rows in `deals`, those rows win.
///   * If Supabase is configured but the `deals` table is empty, we
///     opportunistically seed it from `SampleData.deals` so a fresh project
///     comes up with realistic data on first run.
///   * If Supabase is NOT configured (no URL/key), we serve sample data so
///     the app keeps working offline / in dev.
///
/// Errors are caught and the fallback list is returned — repositories should
/// never throw at the call site of a UI build.
class DealsRepository {
  DealsRepository({SupabaseService? supabase})
      : _supabase = supabase ?? SupabaseService.instance;

  final SupabaseService _supabase;

  bool _seedAttempted = false;

  Future<List<Deal>> fetchDeals() async {
    if (!_supabase.isReady) {
      return SampleData.deals;
    }

    try {
      final rows = await _supabase.fetchDeals();
      if (rows.isEmpty) {
        await _maybeSeed();
        return SampleData.deals;
      }
      return rows.map(_dealFromRow).whereType<Deal>().toList();
    } catch (e, st) {
      debugPrint('[DealsRepository] fetch failed: $e\n$st');
      return SampleData.deals;
    }
  }

  Future<void> _maybeSeed() async {
    if (_seedAttempted) return;
    _seedAttempted = true;
    for (final d in SampleData.deals) {
      await _supabase.upsertDeal({
        'id': d.id,
        'name': d.name,
        'store_id': d.store.id,
        'price': d.price,
        'calories': d.calories,
        'protein': d.proteinGrams,
        'emoji': d.emoji,
        'image_url': d.imageUrl,
        'savings_pct': d.savingsPct,
        'ai_reasoning': d.aiReasoning,
      });
    }
    debugPrint('[DealsRepository] seeded ${SampleData.deals.length} deals');
  }

  /// Maps a raw Supabase row to a `Deal`. Returns null if required fields
  /// are missing or the referenced store is unknown locally.
  Deal? _dealFromRow(Map<String, dynamic> row) {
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

    return Deal(
      id: id,
      name: name,
      emoji: row['emoji'] as String? ?? '🍽️',
      store: store,
      price: toDouble(row['price']) ?? 0,
      regularPrice: null,
      servings: 1,
      calories: toInt(row['calories'], 400),
      proteinGrams: toInt(row['protein'], 12),
      badges: const [],
      imageUrl: row['image_url'] as String?,
      aiReasoning: row['ai_reasoning'] as String? ??
          'Pulled from the live deals feed.',
    );
  }
}
