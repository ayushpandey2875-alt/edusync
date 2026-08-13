import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/student_fee_item_service.dart';

/// Builds .xlsx reports (class-wise fee summary, or payments over a
/// date range), saves them to disk, and shares/opens them using
/// whichever method actually works on the current platform.
class ExcelExportService {
  ExcelExportService._();

  static final SupabaseClient _client = Supabase.instance.client;

  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  /// One row per (student, fee-type) for the given class — Total,
  /// Paid, Due, and Status for every fee type of every student.
  /// Returns the full path of the saved file.
  static Future<String> exportClassFeeReport(String className) async {
    final items = await StudentFeeItemService.instance.getItemsForClass(
      className,
    );

    final labelRows = await _client
        .from('fee_type_master')
        .select('code, label')
        .order('display_order');
    final labels = <String, String>{
      for (final row in (labelRows as List))
        row['code'] as String: row['label'] as String,
    };

    final excel = Excel.createExcel();
    final sheetName = 'Class $className Fees';
    final sheet = excel[sheetName];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Student Name'),
      TextCellValue('Roll Number'),
      TextCellValue('Fee Type'),
      TextCellValue('Total Amount'),
      TextCellValue('Paid Amount'),
      TextCellValue('Due Amount'),
      TextCellValue('Status'),
    ]);

    for (final item in items) {
      final label = labels[item.feeType] ?? item.feeType;
      final status = item.isFullyPaid
          ? 'Paid'
          : item.isPartiallyPaid
          ? 'Partial'
          : 'Pending';

      sheet.appendRow([
        TextCellValue(item.studentName),
        TextCellValue(item.rollNumber),
        TextCellValue(label),
        DoubleCellValue(item.totalAmount),
        DoubleCellValue(item.paidAmount),
        DoubleCellValue(item.dueAmount),
        TextCellValue(status),
      ]);
    }

    return _saveFile(excel, fileName: 'Fee_Report_Class_$className.xlsx');
  }

  /// Every payment made within [startDate, endDate] (inclusive),
  /// with student/class/fee-type details joined in. Returns the
  /// full path of the saved file.
  static Future<String> exportPaymentsReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    ).add(const Duration(days: 1));

    final rows = await _client
        .from('fee_payments')
        .select('*, student_fee_items(student_name, class_name, fee_type)')
        .gte('payment_date', start.toIso8601String())
        .lt('payment_date', end.toIso8601String())
        .order('payment_date');

    final labelRows = await _client
        .from('fee_type_master')
        .select('code, label');
    final labels = <String, String>{
      for (final row in (labelRows as List))
        row['code'] as String: row['label'] as String,
    };

    final excel = Excel.createExcel();
    final sheet = excel['Payments'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Student Name'),
      TextCellValue('Class'),
      TextCellValue('Fee Type'),
      TextCellValue('Amount'),
      TextCellValue('Payment Mode'),
      TextCellValue('Receipt Number'),
      TextCellValue('Taken By'),
      TextCellValue('Remarks'),
    ]);

    double totalAmount = 0;

    for (final row in (rows as List)) {
      final feeItem = row['student_fee_items'] as Map<String, dynamic>?;
      final studentName = feeItem?['student_name'] as String? ?? 'Unknown';
      final classNameValue = feeItem?['class_name'] as String? ?? '';
      final feeTypeCode = feeItem?['fee_type'] as String? ?? '';
      final feeTypeLabel = labels[feeTypeCode] ?? feeTypeCode;
      final amount = (row['amount'] as num).toDouble();
      final date = DateTime.parse(row['payment_date'] as String);

      totalAmount += amount;

      sheet.appendRow([
        TextCellValue('${date.day}/${date.month}/${date.year}'),
        TextCellValue(studentName),
        TextCellValue(classNameValue),
        TextCellValue(feeTypeLabel),
        DoubleCellValue(amount),
        TextCellValue(row['payment_mode'] as String? ?? ''),
        TextCellValue(row['receipt_number'] as String? ?? ''),
        TextCellValue(row['taken_by'] as String? ?? ''),
        TextCellValue(row['remarks'] as String? ?? ''),
      ]);
    }

    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue('Total'),
      DoubleCellValue(totalAmount),
    ]);

    final startLabel = '${start.day}-${start.month}-${start.year}';
    final endLabel = '${endDate.day}-${endDate.month}-${endDate.year}';

    return _saveFile(
      excel,
      fileName: 'Payments_${startLabel}_to_$endLabel.xlsx',
    );
  }

  /// Saves the workbook to a real folder on disk and returns the
  /// full file path. Uses Downloads on desktop where available,
  /// falling back to the app's own documents folder (used on
  /// mobile, where Downloads isn't accessible this way).
  static Future<String> _saveFile(
    Excel excel, {
    required String fileName,
  }) async {
    final bytes = excel.save();
    if (bytes == null) {
      throw Exception('Could not generate Excel file');
    }

    Directory? directory;
    if (isDesktop) {
      try {
        directory = await getDownloadsDirectory();
      } catch (_) {
        directory = null;
      }
    }
    directory ??= await getApplicationDocumentsDirectory();

    final path = '${directory.path}${Platform.pathSeparator}$fileName';
    final file = File(path);
    await file.writeAsBytes(bytes);

    return path;
  }

  /// Opens the file with the OS default application — used on
  /// desktop, where Excel/LibreOffice etc. can open it directly.
  static Future<void> openFile(String path) async {
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [path]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [path]);
    }
  }

  /// Reveals the file in the OS file browser — a reliable fallback
  /// on Windows, where the native share sheet doesn't support
  /// attaching real files to some apps like WhatsApp Desktop.
  static Future<void> showInFolder(String path) async {
    if (Platform.isWindows) {
      await Process.run('explorer.exe', ['/select,', path]);
    } else if (Platform.isMacOS) {
      await Process.run('open', ['-R', path]);
    } else if (Platform.isLinux) {
      final dir = File(path).parent.path;
      await Process.run('xdg-open', [dir]);
    }
  }

  /// Opens the native share sheet — this is the primary and fully
  /// working option on Android/iOS (attaches the real file to
  /// WhatsApp, email, etc.).
  static Future<void> shareFile(String path) async {
    await Share.shareXFiles([XFile(path)]);
  }
}
