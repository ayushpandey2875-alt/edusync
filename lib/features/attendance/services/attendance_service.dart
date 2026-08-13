import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/attendance_model.dart';

class AttendanceService {
  AttendanceService._();
  static final AttendanceService instance = AttendanceService._();

  final SupabaseClient _client = Supabase.instance.client;

  /// Returns all attendance records for a given class and date
  /// (empty if nothing has been marked yet), scoped to the current
  /// session.
  Future<List<AttendanceRecord>> getForClassAndDate({
    required String className,
    required DateTime date,
  }) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final dateStr = date.toIso8601String().split('T').first;
    var query = _client
        .from('attendance')
        .select()
        .eq('class_name', className)
        .eq('attendance_date', dateStr);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query;
    return (rows as List).map((r) => AttendanceRecord.fromJson(r)).toList();
  }

  /// Saves (inserts or updates) attendance for a whole class in one go.
  /// Uses upsert on (student_id, attendance_date) so re-marking a day
  /// overwrites the previous status instead of creating duplicates.
  Future<void> saveAttendance(List<AttendanceRecord> records) async {
    if (records.isEmpty) return;
    final sessionId = SessionContext.instance.currentSessionId;
    final rows = records.map((r) {
      final json = r.toInsertJson();
      if (sessionId != null) json['session_id'] = sessionId;
      return json;
    }).toList();

    await _client
        .from('attendance')
        .upsert(rows, onConflict: 'student_id,attendance_date');
  }

  /// Attendance summary (present count / total) for a class over a
  /// date range — used for monthly percentage reports.
  Future<Map<String, int>> getMonthSummary({
    required String className,
    required DateTime monthStart,
    required DateTime monthEnd,
  }) async {
    final sessionId = SessionContext.instance.currentSessionId;
    var query = _client
        .from('attendance')
        .select('status')
        .eq('class_name', className)
        .gte('attendance_date', monthStart.toIso8601String().split('T').first)
        .lte('attendance_date', monthEnd.toIso8601String().split('T').first);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query;

    final list = rows as List;
    final present = list.where((r) => r['status'] == 'present').length;
    return {'present': present, 'total': list.length};
  }

  /// All attendance records for one student across a given month —
  /// used for the Monthly Attendance History page.
  Future<List<AttendanceRecord>> getForStudentAndMonth({
    required String studentId,
    required DateTime month,
  }) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 0);

    var query = _client
        .from('attendance')
        .select()
        .eq('student_id', studentId)
        .gte('attendance_date', monthStart.toIso8601String().split('T').first)
        .lte('attendance_date', monthEnd.toIso8601String().split('T').first);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query.order('attendance_date');
    return (rows as List).map((r) => AttendanceRecord.fromJson(r)).toList();
  }

  /// Updates the status of a single day's record for one student —
  /// (student_id, attendance_date) is the unique key.
  Future<void> updateStatus({
    required String studentId,
    required DateTime date,
    required AttendanceStatus newStatus,
  }) async {
    final dateStr = date.toIso8601String().split('T').first;
    await _client
        .from('attendance')
        .update({'status': newStatus.name})
        .eq('student_id', studentId)
        .eq('attendance_date', dateStr);
  }

  /// Deletes a single day's attendance record for one student.
  Future<void> deleteRecord({
    required String studentId,
    required DateTime date,
  }) async {
    final dateStr = date.toIso8601String().split('T').first;
    await _client
        .from('attendance')
        .delete()
        .eq('student_id', studentId)
        .eq('attendance_date', dateStr);
  }
}
