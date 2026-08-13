import 'package:supabase_flutter/supabase_flutter.dart';

/// Checks the Staff module password from app_settings.
class StaffLockService {
  StaffLockService._();
  static final StaffLockService instance = StaffLockService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<bool> checkPassword(String entered) async {
    final row = await _client
        .from('app_settings')
        .select('value')
        .eq('key', 'staff_password')
        .maybeSingle();

    if (row == null) return false;
    return row['value'] as String == entered;
  }
}
