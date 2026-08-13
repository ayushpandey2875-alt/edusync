enum AttendanceStatus { present, absent, leave }

extension AttendanceStatusLabel on AttendanceStatus {
  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.leave:
        return 'Leave';
    }
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.date,
    required this.status,
  });

  final String studentId;
  final String studentName;
  final String className;
  final DateTime date;
  final AttendanceStatus status;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      studentId: json['student_id'] as String,
      studentName: json['student_name'] as String,
      className: json['class_name'] as String,
      date: DateTime.parse(json['attendance_date'] as String),
      status: AttendanceStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AttendanceStatus.present,
      ),
    );
  }

  Map<String, dynamic> toInsertJson({String? markedBy}) {
    return {
      'student_id': studentId,
      'student_name': studentName,
      'class_name': className,
      'attendance_date': date.toIso8601String().split('T').first,
      'status': status.name,
      if (markedBy != null) 'marked_by': markedBy,
    };
  }
}
