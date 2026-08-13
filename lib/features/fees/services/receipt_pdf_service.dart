import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/constants/school_info.dart';
import '../data/fee_item_model.dart';

/// Generates a PDF fee receipt and offers Print / Share (WhatsApp,
/// etc.) via the system share sheet.
class ReceiptPdfService {
  ReceiptPdfService._();

  static Future<Uint8List> generateReceipt({
    required FeePayment payment,
    required StudentFeeItem item,
    required String feeTypeLabel,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(24),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        SchoolInfo.name,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        SchoolInfo.address,
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Ph: ${SchoolInfo.phone1} / ${SchoolInfo.phone2}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(),
                pw.Center(
                  child: pw.Text(
                    'FEE RECEIPT',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 10),

                _row('Receipt No.', payment.receiptNumber),
                _row(
                  'Date',
                  '${payment.paymentDate.day}/${payment.paymentDate.month}/${payment.paymentDate.year}',
                ),
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.SizedBox(height: 8),

                _row('Student Name', item.studentName),
                _row('Class', item.className),
                _row('Roll Number', item.rollNumber),
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.SizedBox(height: 8),

                _row('Fee Type', feeTypeLabel),
                _row('Amount Paid', 'Rs. ${payment.amount.toStringAsFixed(0)}'),
                _row('Payment Mode', payment.paymentMode),
                _row('Taken By', payment.takenBy),
                if (payment.remarks.isNotEmpty)
                  _row('Remarks', payment.remarks),
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.SizedBox(height: 8),

                _row('Total Fee', 'Rs. ${item.totalAmount.toStringAsFixed(0)}'),
                _row('Total Paid', 'Rs. ${item.paidAmount.toStringAsFixed(0)}'),
                _row('Due', 'Rs. ${item.dueAmount.toStringAsFixed(0)}'),

                pw.SizedBox(height: 30),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    'Authorized Signature',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// Opens the OS print dialog / preview for the given PDF bytes.
  static Future<void> printReceipt(Uint8List bytes) async {
    await Printing.layoutPdf(onLayout: (format) async => bytes);
  }

  /// Opens the native share sheet (WhatsApp, email, etc.) for the PDF.
  static Future<void> shareReceipt(
    Uint8List bytes,
    String receiptNumber,
  ) async {
    await Printing.sharePdf(bytes: bytes, filename: '$receiptNumber.pdf');
  }
}
