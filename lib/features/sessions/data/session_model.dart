class AcademicSession {
  const AcademicSession({
    required this.id,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.isActive,
  });

  final String id;
  final String label;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;

  factory AcademicSession.fromJson(Map<String, dynamic> json) {
    return AcademicSession(
      id: json['id'] as String,
      label: json['label'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      isActive: json['is_active'] as bool? ?? false,
    );
  }
}
