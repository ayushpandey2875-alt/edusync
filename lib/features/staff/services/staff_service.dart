import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/staff_model.dart';

/// Talks directly to Supabase for staff and salary data.
class StaffService {
  StaffService._();
  static final StaffService instance = StaffService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Staff>> getAllStaff() async {
    final sessionId = SessionContext.instance.currentSessionId;
    var query = _client.from('staff').select();
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query.order('created_at');
    return (rows as List).map((r) => Staff.fromJson(r)).toList();
  }

  Future<void> addStaff(Staff staff) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final data = staff.toInsertJson();
    if (sessionId != null) data['session_id'] = sessionId;
    await _client.from('staff').insert(data);
  }

  Future<void> updateStaff(String id, Staff staff) async {
    await _client.from('staff').update(staff.toInsertJson()).eq('id', id);
  }

  Future<void> deleteStaff(String id) async {
    await _client.from('staff').delete().eq('id', id);
  }

  Future<List<SalaryPayment>> getSalaryPayments(String staffId) async {
    final rows = await _client
        .from('salary_payments')
        .select()
        .eq('staff_id', staffId)
        .order('payment_date', ascending: false);
    return (rows as List).map((r) => SalaryPayment.fromJson(r)).toList();
  }

  Future<void> addSalaryPayment(SalaryPayment payment) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final data = payment.toInsertJson();
    if (sessionId != null) data['session_id'] = sessionId;
    await _client.from('salary_payments').insert(data);
  }

  Future<void> updateSalaryPayment(String id, SalaryPayment payment) async {
    await _client
        .from('salary_payments')
        .update(payment.toInsertJson())
        .eq('id', id);
  }

  Future<void> deleteSalaryPayment(String id) async {
    await _client.from('salary_payments').delete().eq('id', id);
  }

  /// Total amount paid to this staff member across all payments.
  Future<double> getTotalPaid(String staffId) async {
    final payments = await getSalaryPayments(staffId);
    return payments.fold<double>(0, (sum, p) => sum + p.amountPaid);
  }
}
