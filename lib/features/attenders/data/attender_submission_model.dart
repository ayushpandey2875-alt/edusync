/// Represents one date-wise submission made by an attender towards
/// their total collection — backed by the attender_submissions table.
class AttenderSubmission {
  const AttenderSubmission({
    required this.id,
    required this.attenderId,
    required this.amount,
    required this.submissionDate,
    this.remarks = '',
    this.sessionId,
  });

  final String id;
  final String attenderId;
  final double amount;
  final DateTime submissionDate;
  final String remarks;
  final String? sessionId;

  factory AttenderSubmission.fromJson(Map<String, dynamic> json) {
    return AttenderSubmission(
      id: json['id'] as String,
      attenderId: json['attender_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      submissionDate: DateTime.parse(json['submission_date'] as String),
      remarks: json['remarks'] as String? ?? '',
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'attender_id': attenderId,
      'amount': amount,
      'submission_date': submissionDate.toIso8601String().split('T').first,
      'remarks': remarks,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}
