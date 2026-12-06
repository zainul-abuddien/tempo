import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

/// The Supabase connection, or null if it could not start
/// (for example, if the connection failed when the app opened).
SupabaseClient? get supabaseClient {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}