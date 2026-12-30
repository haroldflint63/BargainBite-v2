import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_config.dart';

/// Thin wrapper around Supabase for BargainByte.
///
/// Tables and row-level security policies are in `supabase/schema.sql`.
///
/// All methods fail soft: if Supabase is not configured, they return empty
/// or no-op so the rest of the app keeps working with local sample data.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  /// One that never connects, so nothing it is given leaves the device.
  factory SupabaseService.offline() => SupabaseService._();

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
          .limit(limit)
          .timeout(const Duration(seconds: 6));
      return List<Map<String, dynamic>>.from(res as List);
    } catch (e) {
      debugPrint('[supabase] fetchDeals failed: $e');
      return const [];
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

  /// Columns that `supabase/migrations` added after the first release.
  static const _newClassColumns = {
    'course_id',
    'title',
    'start_minute',
    'end_minute',
    'room',
    'online',
    'starts_on',
    'ends_on',
    'reminder_minutes',
  };

  Future<bool> upsertClass(Map<String, dynamic> classRow) async {
    final c = _client;
    if (c == null || c.auth.currentUser == null) return false;
    final row = {...classRow, 'user_id': c.auth.currentUser!.id};
    try {
      await c.from('user_classes').upsert(row);
      return true;
    } on PostgrestException catch (e) {
      debugPrint('[supabase] upsertClass failed: ${e.message}');
      // PGRST204: the database has not been migrated and lacks a column.
      if (e.code != 'PGRST204') return false;
    } catch (e) {
      debugPrint('[supabase] upsertClass failed: $e');
      return false;
    }
    try {
      row.removeWhere((column, _) => _newClassColumns.contains(column));
      await c.from('user_classes').upsert(row);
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

  /// Deletes this student's rows. True when there is nothing left on the server.
  Future<bool> deleteMyData() async {
    final c = _client;
    final user = c?.auth.currentUser;
    if (c == null || user == null) return true;
    try {
      await c.from('user_classes').delete().eq('user_id', user.id);
      await c.from('meal_logs').delete().eq('user_id', user.id);
      return true;
    } catch (e) {
      debugPrint('[supabase] deleteMyData failed: $e');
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

  Future<void>? _signIn;

  /// Signs in anonymously, once, so per-user tables work without a login page.
  /// Nothing on screen waits for this, because the network may be down.
  Future<void> ensureSignedIn() =>
      _signIn ??= currentUserId == null ? signInAnon() : Future.value();

  Future<String?> signInAnon() async {
    final c = _client;
    if (c == null) return null;
    try {
      final res =
          await c.auth.signInAnonymously().timeout(const Duration(seconds: 4));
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
