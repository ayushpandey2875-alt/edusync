import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/session_model.dart';

class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<AcademicSession>> getAllSessions() async {
    final rows = await _client
        .from('academic_sessions')
        .select()
        .order('start_date', ascending: false);
    return (rows as List).map((r) => AcademicSession.fromJson(r)).toList();
  }

  Future<AcademicSession> getActiveSession() async {
    final row = await _client
        .from('academic_sessions')
        .select()
        .eq('is_active', true)
        .single();
    return AcademicSession.fromJson(row);
  }

  /// Creates a new academic session (e.g. '2040-41').
  Future<void> createSession({
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _client.from('academic_sessions').insert({
      'label': label,
      'start_date': startDate.toIso8601String().split('T').first,
      'end_date': endDate.toIso8601String().split('T').first,
      'is_active': false,
    });
  }

  Future<void> updateSession({
    required String id,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await _client
        .from('academic_sessions')
        .update({
          'label': label,
          'start_date': startDate.toIso8601String().split('T').first,
          'end_date': endDate.toIso8601String().split('T').first,
        })
        .eq('id', id);
  }

  Future<void> deleteSession(String id) async {
    await _client.from('academic_sessions').delete().eq('id', id);
  }

  /// Marks [sessionId] as the active session and deactivates all others.
  Future<void> setActiveSession(String sessionId) async {
    await _client
        .from('academic_sessions')
        .update({'is_active': false})
        .neq('id', sessionId);
    await _client
        .from('academic_sessions')
        .update({'is_active': true})
        .eq('id', sessionId);
  }
}
