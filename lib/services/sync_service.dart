import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import '../data/schedule_store.dart';
import 'auth_service.dart';

/// Which copy to keep when this device and the cloud both have a timetable.
enum _Choice { cloud, device }

/// Keeps the timetable on this device and in the Supabase tables in step.
///
/// Rule: the last device to save wins. A "dirty" flag, saved on the device,
/// remembers changes the cloud has not received yet, so they are never
/// overwritten by a download.
class SyncService with WidgetsBindingObserver {
  SyncService._();

  static final SyncService instance = SyncService._();

  static const _pageSize = 1000;
  static const _chunk = 200;
  static const _dirtyKey = 'tempo_sync_dirty';
  static const _userKey = 'tempo_sync_user';

  /// A short message about syncing, shown in Settings.
  final ValueNotifier<String> status = ValueNotifier('Not synced yet');

  ScheduleStore? _store;
  GlobalKey<NavigatorState>? _navigatorKey;
  Timer? _debounce;
  Timer? _retry;

  /// This device has changes the cloud does not have yet.
  bool _dirty = false;

  /// Counts local changes, to notice edits made while a sync is running.
  int _changeCount = 0;

  /// The account this device last synced with.
  String? _lastUser;

  /// The account that has been checked during this run of the app.
  String? _reconciledUser;

  /// True while downloaded data is being written into the store.
  bool _applying = false;

  bool _busy = false;
  DateTime? _lastSyncAt;

  // ---- Starting up ----

  Future<void> start(
    ScheduleStore store,
    GlobalKey<NavigatorState> navigatorKey,
  ) async {
    _store = store;
    _navigatorKey = navigatorKey;

    try {
      final prefs = await SharedPreferences.getInstance();
      _dirty = prefs.getBool(_dirtyKey) ?? false;
      _lastUser = prefs.getString(_userKey);
    } catch (e) {
      debugPrint('Could not read sync flags: $e');
    }

    store.addListener(_onLocalChange);
    WidgetsBinding.instance.addObserver(this);

    final client = supabaseClient;
    if (client == null) {
      status.value = 'Cloud unavailable';
      return;
    }

    client.auth.onAuthStateChange.listen((state) {
      final user = state.session?.user;
      if (user == null) {
        _reconciledUser = null;
        _debounce?.cancel();
        _retry?.cancel();
        status.value = 'Not signed in';
      } else if (_reconciledUser != user.id) {
        reconcile();
      }
    });

    if (client.auth.currentUser != null) reconcile();
  }

  /// Coming back to the app: check the cloud again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (supabaseClient?.auth.currentUser == null) return;
    final last = _lastSyncAt;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 30)) {
      return;
    }
    reconcile(force: true);
  }

  // ---- Local changes ----

  void _onLocalChange() {
    if (_applying) return;
    _changeCount++;
    _dirty = true;
    _saveFlags();
    _scheduleUpload();
  }

  Future<void> _saveFlags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_dirtyKey, _dirty);
      final user = _lastUser;
      if (user != null) await prefs.setString(_userKey, user);
    } catch (e) {
      debugPrint('Could not save sync flags: $e');
    }
  }

  void _scheduleUpload() {
    if (supabaseClient?.auth.currentUser == null) return;
    status.value = 'Waiting to upload...';
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), _uploadIfDirty);
  }

  Future<void> _uploadIfDirty() async {
    final store = _store;
    if (store == null || !_dirty) return;

    await _exclusive(() async {
      final user = supabaseClient?.auth.currentUser;
      // Never upload before the first check with the cloud has finished.
      if (user == null || _reconciledUser != user.id) return;
      try {
        status.value = 'Uploading...';
        await _uploadTracked(store);
        _lastUser = user.id;
        await _saveFlags();
        _markSynced();
      } catch (e) {
        debugPrint('Upload failed: $e');
        status.value = 'Could not upload. Will retry.';
        _retry?.cancel();
        _retry = Timer(const Duration(minutes: 2), _uploadIfDirty);
      }
    });
  }

  // ---- Checking with the cloud ----

  /// Decides what to do when the app opens, when someone signs in, and when
  /// the app is reopened. [force] repeats the check even if it was done.
  Future<void> reconcile({bool force = false}) async {
    final store = _store;
    final client = supabaseClient;
    final user = client?.auth.currentUser;
    if (store == null || client == null || user == null) return;

    await _exclusive(() async {
      if (!force && _reconciledUser == user.id) return;
      try {
        status.value = 'Syncing...';

        if (_lastUser != user.id) {
          // First time this account meets this device.
          final cloudHasData = await _cloudHasData(client);
          final localHasData = store.hasData;

          if (localHasData && cloudHasData) {
            final choice = await _askChoice();
            if (choice == null) {
              status.value = 'Sync paused. Open Settings to choose.';
              return;
            }
            if (choice == _Choice.cloud) {
              await _applyDownload(client, store);
            } else {
              await _uploadTracked(store);
            }
          } else if (localHasData) {
            await _uploadTracked(store);
          } else if (cloudHasData) {
            await _applyDownload(client, store);
          }
        } else if (_dirty) {
          // Changes made here that the cloud has not seen: send them.
          await _uploadTracked(store);
        } else {
          // Nothing waiting here: take whatever the cloud has.
          await _applyDownload(client, store);
        }

        _lastUser = user.id;
        _reconciledUser = user.id;
        await _saveFlags();
        _markSynced();
      } catch (e) {
        debugPrint('Sync failed: $e');
        status.value = 'Could not sync. Will retry.';
        _retry?.cancel();
        _retry = Timer(const Duration(minutes: 2), () => reconcile(force: true));
      }
    });
  }

  Future<bool> _cloudHasData(SupabaseClient client) async {
    for (final table in ['activities', 'date_overrides', 'task_completions']) {
      final rows = await client.from(table).select().limit(1);
      if (rows.isNotEmpty) return true;
    }
    return false;
  }

  Future<_Choice?> _askChoice() async {
    final context = _navigatorKey?.currentContext;
    if (context == null) return null;
    return showDialog<_Choice>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Which timetable should Tempo keep?'),
        content: const Text(
          'This device and your cloud account both have a timetable. Choose the one to keep. The other one will be replaced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(_Choice.device),
            child: const Text('Keep this device'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(_Choice.cloud),
            child: const Text('Use the cloud copy'),
          ),
        ],
      ),
    );
  }

  // ---- Buttons in Settings ----

  /// Uploads right now. Errors are passed on so Settings can show them.
  Future<void> uploadNow(ScheduleStore store) async {
    await _exclusive(() async {
      final user = _signedInClient().auth.currentUser!;
      await _uploadTracked(store);
      _lastUser = user.id;
      _reconciledUser = user.id;
      await _saveFlags();
      _markSynced();
    });
  }

  /// Downloads right now, replacing this device's timetable.
  Future<void> downloadNow(ScheduleStore store) async {
    await _exclusive(() async {
      final client = _signedInClient();
      final user = client.auth.currentUser!;
      await _applyDownload(client, store);
      _lastUser = user.id;
      _reconciledUser = user.id;
      await _saveFlags();
      _markSynced();
    });
  }

  // ---- Doing the work ----

  /// Uploads, and clears the "dirty" flag only if nothing changed meanwhile.
  Future<void> _uploadTracked(ScheduleStore store) async {
    final startCount = _changeCount;
    await upload(store);
    if (_changeCount == startCount) _dirty = false;
    await _saveFlags();
  }

  /// Downloads and replaces the local timetable. Skipped if the person edited
  /// something while the download was running (their edit is kept instead).
  Future<void> _applyDownload(SupabaseClient client, ScheduleStore store) async {
    final startCount = _changeCount;
    final rows = await _fetchRows(client);
    if (_changeCount != startCount) return;

    _applying = true;
    try {
      store.importRows(rows);
    } finally {
      _applying = false;
    }
    _dirty = false;
    await _saveFlags();
  }

  void _markSynced() {
    final now = DateTime.now();
    _lastSyncAt = now;
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final suffix = now.hour < 12 ? 'AM' : 'PM';
    status.value = 'Synced at $hour:$minute $suffix';
  }

  /// Runs one job at a time, so syncs never overlap.
  Future<void> _exclusive(Future<void> Function() job) async {
    while (_busy) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    _busy = true;
    try {
      await job();
    } finally {
      _busy = false;
    }
  }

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

  Future<SyncRows> _fetchRows(SupabaseClient client) async {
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

    return SyncRows(
      activities: activities,
      overrides: overrides,
      completions: completions,
      remindersEnabled: (profile?['reminders_enabled'] as bool?) ?? true,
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