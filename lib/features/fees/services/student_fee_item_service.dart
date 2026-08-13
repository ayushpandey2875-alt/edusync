import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../../students/data/student_model.dart';
import '../data/fee_item_model.dart';
import 'fee_type_service.dart';
import 'package:flutter/foundation.dart';

class StudentFeeItemService {
  StudentFeeItemService._();
  static final StudentFeeItemService instance = StudentFeeItemService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<StudentFeeItem>> getOrCreateItemsForStudent(
    Student student,
  ) async {
    final sessionId = SessionContext.instance.currentSessionId;

    var query = _client
        .from('student_fee_items')
        .select()
        .eq('student_id', student.id);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final existingRows = await query;
    final existing = (existingRows as List)
        .map((r) => StudentFeeItem.fromJson(r))
        .toList();

    final feeTypes = await FeeTypeService.instance.getAll();
    final existingCodes = existing.map((e) => e.feeType).toSet();
    final missingTypes = feeTypes.where((t) => !existingCodes.contains(t.code));

    if (missingTypes.isNotEmpty) {
      // Insert one row at a time (not as a single batch) so that if
      // one fee type fails (e.g. a race with another session), the
      // rest still get created instead of the whole batch rolling back.
      for (final type in missingTypes) {
        final data = StudentFeeItem(
          id: '',
          studentId: student.id,
          studentName: student.name,
          className: student.className,
          rollNumber: student.roll,
          feeType: type.code,
          totalAmount: 0,
          paidAmount: 0,
          sessionId: sessionId,
        ).toInsertJson();

        try {
          await _client.from('student_fee_items').insert(data);
        } catch (e) {
          // Row may already exist from a previous partial attempt —
          debugPrint('FEE ITEM INSERT ERROR for ${type.code}: $e');
        }
      }

      var refreshed = _client
          .from('student_fee_items')
          .select()
          .eq('student_id', student.id);
      if (sessionId != null) refreshed = refreshed.eq('session_id', sessionId);
      final allRows = await refreshed;
      return (allRows as List).map((r) => StudentFeeItem.fromJson(r)).toList();
    }

    return existing;
  }

  Future<void> updateTotalAmount(String feeItemId, double newTotal) async {
    await _client
        .from('student_fee_items')
        .update({'total_amount': newTotal})
        .eq('id', feeItemId);
  }

  Future<void> _incrementPaidAmount(
    String feeItemId,
    double amountToAdd,
  ) async {
    final row = await _client
        .from('student_fee_items')
        .select('paid_amount')
        .eq('id', feeItemId)
        .single();
    final current = (row['paid_amount'] as num).toDouble();
    await _client
        .from('student_fee_items')
        .update({'paid_amount': current + amountToAdd})
        .eq('id', feeItemId);
  }

  Future<void> onPaymentRecorded(String feeItemId, double amount) async {
    await _incrementPaidAmount(feeItemId, amount);
  }

  Future<void> onPaymentReversed(String feeItemId, double amount) async {
    await _incrementPaidAmount(feeItemId, -amount);
  }

  Future<List<StudentFeeItem>> getItemsForClass(String className) async {
    final sessionId = SessionContext.instance.currentSessionId;
    var query = _client
        .from('student_fee_items')
        .select()
        .eq('class_name', className);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    final rows = await query;
    return (rows as List).map((r) => StudentFeeItem.fromJson(r)).toList();
  }
}
