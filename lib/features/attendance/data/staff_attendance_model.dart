enum StaffAttendanceStatus { present, absent }

extension StaffAttendanceStatusLabel on StaffAttendanceStatus {
  String get label =>
      this == StaffAttendanceStatus.present ? 'Present' : 'Absent';
}

class StaffAttendanceRecord {
  const StaffAttendanceRecord({
    required this.staffId,
    required this.staffName,
    required this.date,
    required this.status,
  });

  final String staffId;
  final String staffName;
  final DateTime date;
  final StaffAttendanceStatus status;

  factory StaffAttendanceRecord.fromJson(Map<String, dynamic> json) {
    return StaffAttendanceRecord(
      staffId: json['staff_id'] as String,
      staffName: json['staff_name'] as String,
      date: DateTime.parse(json['attendance_date'] as String),
      status: StaffAttendanceStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => StaffAttendanceStatus.present,
      ),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'staff_id': staffId,
      'staff_name': staffName,
      'attendance_date': date.toIso8601String().split('T').first,
      'status': status.name,
    };
  }
}
