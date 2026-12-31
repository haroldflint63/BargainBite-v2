import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_config.dart';

/// Thin wrapper around Supabase for BargainByte.
///
/// Tables and row-level security policies are in `supabase/schema.sql`.
///
/// No method throws. The app works without a server, so each one says in its
/// result whether the server answered.
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  /// One that never connects, so nothing it is given leaves the device.
  factory SupabaseService.offline() => SupabaseService._();

  static const _timeout = Duration(seconds: 6);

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
          .timeout(_timeout);
      return List<Map<String, dynamic>>.from(res as List);
    } catch (e) {
      debugPrint('[supabase] fetchDeals failed: $e');
      return const [];
    }
  }

  // ---- Class schedule ----

  /// The student's classes on the server, or null if it did not answer.
  Future<List<Map<String, dynamic>>?> fetchClasses() async {
    final c = _client;
    final user = currentUserId;
    if (c == null || user == null) return null;
    try {
      return await c
          .from('user_classes')
          .select()
          .eq('user_id', user)
          .timeout(_timeout);
    } catch (e) {
      debugPrint('[supabase] fetchClasses failed: $e');
      return null;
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

  /// Adds or replaces these classes. Sending them twice changes nothing.
  Future<bool> upsertClasses(List<Map<String, dynamic>> classes) async {
    final c = _client;
    final user = currentUserId;
    if (c == null || user == null) return false;
    final rows = [
      for (final row in classes) {...row, 'user_id': user},
    ];
    try {
      await c.from('user_classes').upsert(rows).timeout(_timeout);
      return true;
    } on PostgrestException catch (e) {
      debugPrint('[supabase] upsertClasses failed: ${e.message}');
      // PGRST204: the database has not been migrated and lacks a column.
      if (e.code != 'PGRST204') return false;
    } catch (e) {
      debugPrint('[supabase] upsertClasses failed: $e');
      return false;
    }
    try {
      for (final row in rows) {
        row.removeWhere((column, _) => _newClassColumns.contains(column));
      }
      await c.from('user_classes').upsert(rows).timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('[supabase] upsertClasses failed: $e');
      return false;
    }
  }

  Future<bool> deleteClasses(List<String> ids) async {
    final c = _client;
    final user = currentUserId;
    if (c == null || user == null) return false;
    try {
      await c
          .from('user_classes')
          .delete()
          .eq('user_id', user)
          .inFilter('id', ids)
          .timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('[supabase] deleteClasses failed: $e');
      return false;
    }
  }

  // ---- Account ----

  /// The anonymous account of this browser, or null if it has none.
  String? get currentUserId => _client?.auth.currentUser?.id;

  Future<void>? _signingIn;

  /// Creates an anonymous account if this browser has none, so classes can be
  /// saved without a login page. False when the server did not answer.
  Future<bool> ensureSignedIn() async {
    final c = _client;
    if (c == null) return false;
    if (currentUserId == null) {
      await (_signingIn ??= _signIn(c).whenComplete(() => _signingIn = null));
    }
    return currentUserId != null;
  }

  static Future<void> _signIn(SupabaseClient c) async {
    try {
      await c.auth.signInAnonymously().timeout(_timeout);
    } catch (e) {
      debugPrint('[supabase] sign-in failed: $e');
    }
  }

  /// Deletes the account and every row it owns. True when nothing is left on
  /// the server.
  Future<bool> deleteAccount() async {
    final c = _client;
    final user = currentUserId;
    if (c == null || user == null) return true;
    try {
      try {
        await c.rpc<void>('delete_my_account').timeout(_timeout);
      } on PostgrestException catch (e) {
        // PGRST202: the database has not been migrated and lacks the function.
        // The rows can still go. What is left is an account without data.
        if (e.code != 'PGRST202') rethrow;
        for (final table in ['user_classes', 'meal_logs']) {
          await c.from(table).delete().eq('user_id', user).timeout(_timeout);
        }
      }
      await c.auth.signOut(scope: SignOutScope.local);
      return true;
    } catch (e) {
      debugPrint('[supabase] deleteAccount failed: $e');
      return false;
    }
  }
}
