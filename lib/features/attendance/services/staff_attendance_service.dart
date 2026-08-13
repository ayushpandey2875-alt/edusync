import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/staff_attendance_model.dart';

class StaffAttendanceService {
  StaffAttendanceService._();
  static final StaffAttendanceService instance = StaffAttendanceService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<StaffAttendanceRecord>> getForDate(DateTime date) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final dateStr = date.toIso8601String().split('T').first;
    var query = _client
        .from('staff_attendance')
        .select()
        .eq('attendance_date', dateStr);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query;
    return (rows as List)
        .map((r) => StaffAttendanceRecord.fromJson(r))
        .toList();
  }

  Future<void> saveAttendance(List<StaffAttendanceRecord> records) async {
    if (records.isEmpty) return;
    final sessionId = SessionContext.instance.currentSessionId;
    final rows = records.map((r) {
      final json = r.toInsertJson();
      if (sessionId != null) json['session_id'] = sessionId;
      return json;
    }).toList();

    await _client
        .from('staff_attendance')
        .upsert(rows, onConflict: 'staff_id,attendance_date');
  }

  /// All attendance records for one staff member across a given
  /// month — used for the Monthly Attendance History page.
  Future<List<StaffAttendanceRecord>> getForStaffAndMonth({
    required String staffId,
    required DateTime month,
  }) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 0);

    var query = _client
        .from('staff_attendance')
        .select()
        .eq('staff_id', staffId)
        .gte('attendance_date', monthStart.toIso8601String().split('T').first)
        .lte('attendance_date', monthEnd.toIso8601String().split('T').first);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query.order('attendance_date');
    return (rows as List)
        .map((r) => StaffAttendanceRecord.fromJson(r))
        .toList();
  }

  /// Updates the status of a single day's record for one staff
  /// member — (staff_id, attendance_date) is the unique key.
  Future<void> updateStatus({
    required String staffId,
    required DateTime date,
    required StaffAttendanceStatus newStatus,
  }) async {
    final dateStr = date.toIso8601String().split('T').first;
    await _client
        .from('staff_attendance')
        .update({'status': newStatus.name})
        .eq('staff_id', staffId)
        .eq('attendance_date', dateStr);
  }

  /// Deletes a single day's attendance record for one staff member.
  Future<void> deleteRecord({
    required String staffId,
    required DateTime date,
  }) async {
    final dateStr = date.toIso8601String().split('T').first;
    await _client
        .from('staff_attendance')
        .delete()
        .eq('staff_id', staffId)
        .eq('attendance_date', dateStr);
  }
}
