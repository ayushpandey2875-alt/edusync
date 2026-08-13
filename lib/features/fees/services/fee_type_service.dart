import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/fee_type_model.dart';

class FeeTypeService {
  FeeTypeService._();
  static final FeeTypeService instance = FeeTypeService._();

  final SupabaseClient _client = Supabase.instance.client;

  List<FeeTypeMaster>? _cache;

  /// Fee types rarely change, so they're cached for the app session
  /// after the first fetch — avoids re-querying on every screen.
  Future<List<FeeTypeMaster>> getAll() async {
    if (_cache != null) return _cache!;

    final rows = await _client
        .from('fee_type_master')
        .select()
        .order('display_order');
    _cache = (rows as List).map((r) => FeeTypeMaster.fromJson(r)).toList();
    return _cache!;
  }
}
