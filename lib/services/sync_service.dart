import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import '../data/schedule_store.dart';
import 'auth_service.dart';

/// Copies the timetable between this device and the Supabase tables.
class SyncService {
  SyncService._();

  static final SyncService instance = SyncService._();

  static const _pageSize = 1000;
  static const _chunk = 200;

  SupabaseClient _signedInClient() {
    final client = supabaseClient;
    if (client == null || client.auth.currentUser == null) {
      throw StateError('Sign in first.');
    }
    return client;
  }

  /// Makes the cloud copy match this device exactly.
  Future<void> upload(ScheduleStore store) async {
    final client = _signedInClient();
    final userId = client.auth.currentUser!.id;
    final rows = store.exportRows(userId);

    await client.from('profiles').upsert({
      'user_id': userId,
      'reminders_enabled': rows.remindersEnabled,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });

    await _replace(client, 'activities', rows.activities, ['id']);
    await _replace(
      client,
      'date_overrides',
      rows.overrides,
      ['on_date', 'activity_id'],
    );
    await _replace(
      client,
      'task_completions',
      rows.completions,
      ['on_date', 'activity_id'],
    );
  }

  /// Replaces this device's timetable with the cloud copy.
  Future<void> download(ScheduleStore store) async {
    final client = _signedInClient();

    final activities = await _fetchAll(client, 'activities', ['id']);
    final overrides =
        await _fetchAll(client, 'date_overrides', ['on_date', 'activity_id']);
    final completions = await _fetchAll(
      client,
      'task_completions',
      ['on_date', 'activity_id'],
    );
    final profile = await client
        .from('profiles')
        .select('reminders_enabled')
        .maybeSingle();

    store.importRows(
      SyncRows(
        activities: activities,
        overrides: overrides,
        completions: completions,
        remindersEnabled: (profile?['reminders_enabled'] as bool?) ?? true,
      ),
    );
  }

  /// Writes [rows] to [table], then removes cloud rows that are not in [rows].
  Future<void> _replace(
    SupabaseClient client,
    String table,
    List<Map<String, dynamic>> rows,
    List<String> keyColumns,
  ) async {
    // 1. Write everything this device has, in small batches.
    for (var i = 0; i < rows.length; i += _chunk) {
      final end = i + _chunk > rows.length ? rows.length : i + _chunk;
      await client.from(table).upsert(
            rows.sublist(i, end),
            onConflict: ['user_id', ...keyColumns].join(','),
          );
    }

    // 2. Remove cloud rows that this device no longer has.
    String keyOf(Map<String, dynamic> row) =>
        keyColumns.map((c) => '${row[c]}').join('|');
    final local = {for (final r in rows) keyOf(r)};
    final cloud = await _fetchAll(client, table, keyColumns);

    for (final row in cloud) {
      if (local.contains(keyOf(row))) continue;
      var query = client.from(table).delete();
      for (final c in keyColumns) {
        query = query.eq(c, row[c]);
      }
      await query;
    }
  }

  /// Reads every row of a table, one page at a time.
  Future<List<Map<String, dynamic>>> _fetchAll(
    SupabaseClient client,
    String table,
    List<String> orderBy,
  ) async {
    final all = <Map<String, dynamic>>[];
    var from = 0;
    while (true) {
      var query = client.from(table).select().order(orderBy.first);
      if (orderBy.length > 1) {
        query = query.order(orderBy[1]);
      }
      final page = await query.range(from, from + _pageSize - 1);
      all.addAll(page);
      if (page.length < _pageSize) break;
      from += _pageSize;
    }
    return all;
  }
}