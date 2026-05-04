import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_config.dart';

/// Thin wrapper around Supabase for BargainBite.
///
/// Tables expected (create in Supabase SQL editor):
///   create table if not exists deals (
///     id text primary key,
///     name text not null,
///     store_id text,
///     price numeric,
///     calories int,
///     protein int,
///     emoji text,
///     image_url text,
///     savings_pct numeric,
///     ai_reasoning text,
///     created_at timestamptz default now()
///   );
///
///   create table if not exists user_classes (
///     id text primary key,
///     user_id uuid references auth.users(id) on delete cascade,
///     label text not null,
///     day int not null,
///     start_hour int not null,
///     end_hour int not null,
///     location text not null
///   );
///
///   create table if not exists meal_logs (
///     id bigserial primary key,
///     user_id uuid references auth.users(id) on delete cascade,
///     venue_id text,
///     deal_id text,
///     spent numeric,
///     dining_dollars boolean,
///     logged_at timestamptz default now()
///   );
///
/// All methods fail soft: if Supabase is not configured, they return empty
/// or no-op so the rest of the app keeps working with local sample data.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  bool _ready = false;

  /// Call once from `main()` before `runApp`.
  static Future<void> init() async {
    if (!AppConfig.hasSupabase) {
      debugPrint('[supabase] not configured — skipping init');
      return;
    }
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
        debug: false,
      );
      instance._ready = true;
      debugPrint('[supabase] initialized');
    } catch (e) {
      debugPrint('[supabase] init failed: $e');
    }
  }

  bool get isReady => _ready;

  SupabaseClient? get _client => _ready ? Supabase.instance.client : null;

  // ---- Deals ----

  Future<List<Map<String, dynamic>>> fetchDeals({int limit = 50}) async {
    final c = _client;
    if (c == null) return const [];
    try {
      final res = await c
          .from('deals')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(res as List);
    } catch (e) {
      debugPrint('[supabase] fetchDeals failed: $e');
      return const [];
    }
  }

  Future<bool> upsertDeal(Map<String, dynamic> deal) async {
    final c = _client;
    if (c == null) return false;
    try {
      await c.from('deals').upsert(deal);
      return true;
    } catch (e) {
      debugPrint('[supabase] upsertDeal failed: $e');
      return false;
    }
  }

  // ---- User classes (CSUN schedule) ----

  Future<List<Map<String, dynamic>>> fetchUserClasses() async {
    final c = _client;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      final res = await c
          .from('user_classes')
          .select()
          .eq('user_id', c.auth.currentUser!.id);
      return List<Map<String, dynamic>>.from(res as List);
    } catch (e) {
      debugPrint('[supabase] fetchUserClasses failed: $e');
      return const [];
    }
  }

  Future<bool> upsertClass(Map<String, dynamic> classRow) async {
    final c = _client;
    if (c == null || c.auth.currentUser == null) return false;
    try {
      classRow['user_id'] = c.auth.currentUser!.id;
      await c.from('user_classes').upsert(classRow);
      return true;
    } catch (e) {
      debugPrint('[supabase] upsertClass failed: $e');
      return false;
    }
  }

  Future<bool> deleteClass(String id) async {
    final c = _client;
    if (c == null) return false;
    try {
      await c.from('user_classes').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('[supabase] deleteClass failed: $e');
      return false;
    }
  }

  // ---- Meal logs (Matador-dollar tracker) ----

  Future<bool> logMeal({
    required String? venueId,
    required String? dealId,
    required double spent,
    required bool diningDollars,
  }) async {
    final c = _client;
    if (c == null || c.auth.currentUser == null) return false;
    try {
      await c.from('meal_logs').insert({
        'user_id': c.auth.currentUser!.id,
        'venue_id': venueId,
        'deal_id': dealId,
        'spent': spent,
        'dining_dollars': diningDollars,
      });
      return true;
    } catch (e) {
      debugPrint('[supabase] logMeal failed: $e');
      return false;
    }
  }

  // ---- Auth helpers ----

  Future<String?> signInAnon() async {
    final c = _client;
    if (c == null) return null;
    try {
      final res = await c.auth.signInAnonymously();
      return res.user?.id;
    } catch (e) {
      debugPrint('[supabase] signInAnon failed: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    await _client?.auth.signOut();
  }

  String? get currentUserId => _client?.auth.currentUser?.id;
}
