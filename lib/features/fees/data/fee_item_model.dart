/// Represents one fee-type entry for one student for one session —
/// e.g. "Aarav's April Monthly Fee: Total ₹5000, Paid ₹5000".
/// Backed by the student_fee_items table.
class StudentFeeItem {
  const StudentFeeItem({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.rollNumber,
    required this.feeType,
    required this.totalAmount,
    required this.paidAmount,
    this.sessionId,
  });

  final String id;
  final String studentId;
  final String studentName;
  final String className;
  final String rollNumber;
  final String feeType; // matches fee_type_master.code
  final double totalAmount;
  final double paidAmount;
  final String? sessionId;

  double get dueAmount => (totalAmount - paidAmount).clamp(0, totalAmount);

  bool get isFullyPaid => totalAmount > 0 && paidAmount >= totalAmount;
  bool get isPartiallyPaid => paidAmount > 0 && paidAmount < totalAmount;
  bool get isUnpaid => paidAmount <= 0;

  factory StudentFeeItem.fromJson(Map<String, dynamic> json) {
    return StudentFeeItem(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      studentName: json['student_name'] as String,
      className: json['class_name'] as String,
      rollNumber: json['roll_number'] as String,
      feeType: json['fee_type'] as String,
      totalAmount: (json['total_amount'] as num).toDouble(),
      paidAmount: (json['paid_amount'] as num).toDouble(),
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'student_id': studentId,
      'student_name': studentName,
      'class_name': className,
      'roll_number': rollNumber,
      'fee_type': feeType,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}

/// Represents one actual payment made towards a StudentFeeItem —
/// supports partial payments and full history. Backed by fee_payments.
class FeePayment {
  const FeePayment({
    required this.id,
    required this.feeItemId,
    required this.amount,
    required this.paymentMode,
    required this.paymentDate,
    required this.receiptNumber,
    required this.takenBy,
    this.remarks = '',
  });

  final String id;
  final String feeItemId;
  final double amount;
  final String paymentMode;
  final DateTime paymentDate;
  final String receiptNumber;
  final String takenBy;
  final String remarks;

  factory FeePayment.fromJson(Map<String, dynamic> json) {
    return FeePayment(
      id: json['id'] as String,
      feeItemId: json['fee_item_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      paymentMode: json['payment_mode'] as String,
      paymentDate: DateTime.parse(json['payment_date'] as String),
      receiptNumber: json['receipt_number'] as String,
      takenBy: json['taken_by'] as String,
      remarks: json['remarks'] as String? ?? '',
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'fee_item_id': feeItemId,
      'amount': amount,
      'payment_mode': paymentMode,
      'payment_date': paymentDate.toIso8601String(),
      'receipt_number': receiptNumber,
      'taken_by': takenBy,
      'remarks': remarks,
    };
  }
}
