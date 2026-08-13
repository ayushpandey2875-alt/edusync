import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/attender_model.dart';

class AttenderService {
  AttenderService._();
  static final AttenderService instance = AttenderService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Attender>> getAllAttenders() async {
    final sessionId = SessionContext.instance.currentSessionId;
    var query = _client.from('attenders').select();
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query.order('created_at');
    return (rows as List).map((r) => Attender.fromJson(r)).toList();
  }

  Future<void> addAttender(Attender attender) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final data = attender.toInsertJson();
    if (sessionId != null) data['session_id'] = sessionId;
    await _client.from('attenders').insert(data);
  }

  Future<void> updateAttender(String id, Attender attender) async {
    await _client
        .from('attenders')
        .update(attender.toInsertJson())
        .eq('id', id);
  }

  Future<void> deleteAttender(String id) async {
    await _client.from('attenders').delete().eq('id', id);
  }
}
