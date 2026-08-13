/// Represents a fee collector/attendant, backed by the Supabase
/// `attenders` table.
class Attender {
  const Attender({
    required this.id,
    required this.name,
    this.totalStudents = 0,
    this.totalCollection = 0,
    this.totalDue = 0,
    this.sessionId,
  });

  final String id;
  final String name;
  final int totalStudents;
  final double totalCollection;
  final double totalDue;
  final String? sessionId;

  double get totalExpected => totalCollection + totalDue;

  double get collectionPercentage {
    if (totalExpected == 0) return 0;
    return (totalCollection / totalExpected) * 100;
  }

  factory Attender.fromJson(Map<String, dynamic> json) {
    return Attender(
      id: json['id'] as String,
      name: json['name'] as String,
      totalStudents: json['total_students'] as int? ?? 0,
      totalCollection: (json['total_collection'] as num?)?.toDouble() ?? 0,
      totalDue: (json['total_due'] as num?)?.toDouble() ?? 0,
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'total_students': totalStudents,
      'total_collection': totalCollection,
      'total_due': totalDue,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}
