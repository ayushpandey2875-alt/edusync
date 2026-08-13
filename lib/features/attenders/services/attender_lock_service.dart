import 'package:supabase_flutter/supabase_flutter.dart';

/// Fetches and checks the Attenders module password from app_settings.
class AttenderLockService {
  AttenderLockService._();
  static final AttenderLockService instance = AttenderLockService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<bool> checkPassword(String entered) async {
    final row = await _client
        .from('app_settings')
        .select('value')
        .eq('key', 'attenders_password')
        .maybeSingle();

    if (row == null) return false;
    return row['value'] as String == entered;
  }
}
