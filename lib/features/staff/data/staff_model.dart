/// Represents a staff member (teacher, attender, or other employee).
class Staff {
  const Staff({
    required this.id,
    required this.name,
    required this.role,
    required this.monthlySalary,
    this.mobile = '',
    this.email = '',
    this.sessionId,
  });

  final String id;
  final String name;
  final String role;
  final double monthlySalary;
  final String mobile;
  final String email;
  final String? sessionId;

  factory Staff.fromJson(Map<String, dynamic> json) {
    return Staff(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      monthlySalary: (json['monthly_salary'] as num).toDouble(),
      mobile: json['mobile'] as String? ?? '',
      email: json['email'] as String? ?? '',
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'role': role,
      'monthly_salary': monthlySalary,
      'mobile': mobile,
      'email': email,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}

/// Represents a single salary payment made to a staff member.
class SalaryPayment {
  const SalaryPayment({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.amountPaid,
    required this.month,
    required this.paymentDate,
    required this.paymentMode,
    this.remarks = '',
    this.sessionId,
  });

  final String id;
  final String staffId;
  final String staffName;
  final double amountPaid;
  final String month;
  final DateTime paymentDate;
  final String paymentMode;
  final String remarks;
  final String? sessionId;

  factory SalaryPayment.fromJson(Map<String, dynamic> json) {
    return SalaryPayment(
      id: json['id'] as String,
      staffId: json['staff_id'] as String,
      staffName: json['staff_name'] as String,
      amountPaid: (json['amount_paid'] as num).toDouble(),
      month: json['month'] as String,
      paymentDate: DateTime.parse(json['payment_date'] as String),
      paymentMode: json['payment_mode'] as String,
      remarks: json['remarks'] as String? ?? '',
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'staff_id': staffId,
      'staff_name': staffName,
      'amount_paid': amountPaid,
      'month': month,
      'payment_date': paymentDate.toIso8601String(),
      'payment_mode': paymentMode,
      'remarks': remarks,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}
