import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/attender_submission_model.dart';

class AttenderSubmissionService {
  AttenderSubmissionService._();
  static final AttenderSubmissionService instance =
      AttenderSubmissionService._();

  final SupabaseClient _client = Supabase.instance.client;

  /// All submissions made by one attender, most recent first.
  Future<List<AttenderSubmission>> getSubmissionsForAttender(
    String attenderId,
  ) async {
    final rows = await _client
        .from('attender_submissions')
        .select()
        .eq('attender_id', attenderId)
        .order('submission_date', ascending: false);
    return (rows as List).map((r) => AttenderSubmission.fromJson(r)).toList();
  }

  Future<void> addSubmission(AttenderSubmission submission) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final data = submission.toInsertJson();
    if (sessionId != null) data['session_id'] = sessionId;
    await _client.from('attender_submissions').insert(data);
  }

  Future<void> updateSubmission(
    String id,
    AttenderSubmission submission,
  ) async {
    await _client
        .from('attender_submissions')
        .update(submission.toInsertJson())
        .eq('id', id);
  }

  Future<void> deleteSubmission(String id) async {
    await _client.from('attender_submissions').delete().eq('id', id);
  }
}
