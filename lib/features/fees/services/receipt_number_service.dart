import 'package:supabase_flutter/supabase_flutter.dart';

/// Generates a guaranteed-unique daily receipt number in the format
/// REC-YYYYMMDD-NNNN (e.g. REC-20260725-0001).
class ReceiptNumberService {
  ReceiptNumberService._();

  static Future<String> generate() async {
    final client = Supabase.instance.client;
    final now = DateTime.now();
    final datePart =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final rows = await client
        .from('fee_payments')
        .select('receipt_number')
        .gte('payment_date', startOfDay.toIso8601String())
        .lt('payment_date', endOfDay.toIso8601String());

    var sequence = (rows as List).length + 1;
    var candidate = 'REC-$datePart-${sequence.toString().padLeft(4, '0')}';

    while (await _exists(client, candidate)) {
      sequence++;
      candidate = 'REC-$datePart-${sequence.toString().padLeft(4, '0')}';
    }

    return candidate;
  }

  static Future<bool> _exists(
    SupabaseClient client,
    String receiptNumber,
  ) async {
    final row = await client
        .from('fee_payments')
        .select('id')
        .eq('receipt_number', receiptNumber)
        .maybeSingle();
    return row != null;
  }
}
