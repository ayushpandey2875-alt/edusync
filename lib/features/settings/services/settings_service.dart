import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and updates key-value entries in app_settings — used for
/// module passwords and other admin-configurable values.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<String?> getValue(String key) async {
    final row = await _client
        .from('app_settings')
        .select('value')
        .eq('key', key)
        .maybeSingle();
    return row?['value'] as String?;
  }

  /// Creates the setting if it doesn't exist yet, otherwise updates it.
  Future<void> setValue(String key, String value) async {
    await _client.from('app_settings').upsert({'key': key, 'value': value});
  }
}
