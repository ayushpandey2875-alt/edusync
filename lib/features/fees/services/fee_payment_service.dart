import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/fee_item_model.dart';
import 'student_fee_item_service.dart';

class FeePaymentService {
  FeePaymentService._();
  static final FeePaymentService instance = FeePaymentService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<FeePayment>> getPaymentsForItem(String feeItemId) async {
    final rows = await _client
        .from('fee_payments')
        .select()
        .eq('fee_item_id', feeItemId)
        .order('payment_date', ascending: false);
    return (rows as List).map((r) => FeePayment.fromJson(r)).toList();
  }

  /// Records a new payment and updates the parent fee item's running
  /// paid_amount total in the same operation.
  Future<void> addPayment(FeePayment payment) async {
    await _client.from('fee_payments').insert(payment.toInsertJson());
    await StudentFeeItemService.instance.onPaymentRecorded(
      payment.feeItemId,
      payment.amount,
    );
  }

  /// Updates an existing payment's amount — reverses the old amount's
  /// effect on the fee item and applies the new one.
  Future<void> updatePayment(
    FeePayment oldPayment,
    FeePayment updatedPayment,
  ) async {
    await _client
        .from('fee_payments')
        .update(updatedPayment.toInsertJson())
        .eq('id', oldPayment.id);

    final diff = updatedPayment.amount - oldPayment.amount;
    if (diff != 0) {
      await StudentFeeItemService.instance.onPaymentRecorded(
        oldPayment.feeItemId,
        diff,
      );
    }
  }

  Future<void> deletePayment(FeePayment payment) async {
    await _client.from('fee_payments').delete().eq('id', payment.id);
    await StudentFeeItemService.instance.onPaymentReversed(
      payment.feeItemId,
      payment.amount,
    );
  }

  /// All payments made today, across all students — used for the
  /// Today's Collection view.
  Future<List<FeePayment>> getTodaysPayments() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final rows = await _client
        .from('fee_payments')
        .select()
        .gte('payment_date', startOfDay.toIso8601String())
        .lt('payment_date', endOfDay.toIso8601String())
        .order('payment_date', ascending: false);
    return (rows as List).map((r) => FeePayment.fromJson(r)).toList();
  }

  /// All payments on a specific date — used for the History view.
  Future<List<FeePayment>> getPaymentsForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final rows = await _client
        .from('fee_payments')
        .select()
        .gte('payment_date', startOfDay.toIso8601String())
        .lt('payment_date', endOfDay.toIso8601String())
        .order('payment_date', ascending: false);
    return (rows as List).map((r) => FeePayment.fromJson(r)).toList();
  }

  /// Today's payments with student/fee-type details joined in — used
  /// directly by the Today's Collection UI.
  Future<List<Map<String, dynamic>>> getTodaysPaymentsWithDetails() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _getPaymentsWithDetailsBetween(startOfDay, endOfDay);
  }

  /// Payments on a specific date with student/fee-type details joined
  /// in — used by the History view.
  Future<List<Map<String, dynamic>>> getPaymentsWithDetailsForDate(
    DateTime date,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _getPaymentsWithDetailsBetween(startOfDay, endOfDay);
  }

  Future<List<Map<String, dynamic>>> _getPaymentsWithDetailsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await _client
        .from('fee_payments')
        .select('*, student_fee_items(student_name, class_name, fee_type)')
        .gte('payment_date', start.toIso8601String())
        .lt('payment_date', end.toIso8601String())
        .order('payment_date', ascending: false);
    return (rows as List).cast<Map<String, dynamic>>();
  }
}
