import 'package:supabase_flutter/supabase_flutter.dart';
import '../../sessions/session_context.dart';
import '../data/student_model.dart';

class StudentService {
  StudentService._();
  static final StudentService instance = StudentService._();

  final SupabaseClient _client = Supabase.instance.client;

  /// Returns all students in the currently selected academic session.
  Future<List<Student>> getAllStudents() async {
    final sessionId = SessionContext.instance.currentSessionId;
    var query = _client.from('students').select();
    if (sessionId != null) {
      query = query.eq('session_id', sessionId);
    }
    final rows = await query;
    final students = (rows as List).map((r) => Student.fromJson(r)).toList();
    students.sort((a, b) => _compareRoll(a.roll, b.roll));
    return students;
  }

  Future<List<Student>> getStudentsInClass(String className) async {
    final all = await getAllStudents();
    return all.where((s) => s.className == className).toList();
  }

  /// Compares roll numbers numerically when possible (so "2" sorts
  /// before "10"), falling back to plain text comparison for
  /// non-numeric roll numbers.
  int _compareRoll(String a, String b) {
    final numA = int.tryParse(a);
    final numB = int.tryParse(b);
    if (numA != null && numB != null) return numA.compareTo(numB);
    return a.compareTo(b);
  }

  /// Count of students per class, for the class-list overview page.
  Future<Map<String, int>> getClassCounts() async {
    final all = await getAllStudents();
    final counts = <String, int>{};
    for (final student in all) {
      counts[student.className] = (counts[student.className] ?? 0) + 1;
    }
    return counts;
  }

  /// Adds a student, then auto-creates one `student_fee_items` row for
  /// every fee type in `fee_type_master` — so the Fee Profile page
  /// has something to show immediately, with total_amount starting
  /// at 0 (editable later per student).
  Future<void> addStudent(Student student) async {
    final sessionId = SessionContext.instance.currentSessionId;
    final data = student.toInsertJson();
    if (sessionId != null) data['session_id'] = sessionId;

    final inserted = await _client
        .from('students')
        .insert(data)
        .select()
        .single();

    final newStudentId = inserted['id'] as String;

    await _createFeeItemsForStudent(
      studentId: newStudentId,
      studentName: student.name,
      className: student.className,
      rollNumber: student.roll,
      sessionId: sessionId,
    );
  }

  Future<void> _createFeeItemsForStudent({
    required String studentId,
    required String studentName,
    required String className,
    required String rollNumber,
    required String? sessionId,
  }) async {
    final feeTypes = await _client
        .from('fee_type_master')
        .select('code')
        .order('display_order');

    final rows = (feeTypes as List).map((row) {
      return {
        'student_id': studentId,
        'student_name': studentName,
        'class_name': className,
        'roll_number': rollNumber,
        'fee_type': row['code'] as String,
        'total_amount': 0,
        'paid_amount': 0,
        if (sessionId != null) 'session_id': sessionId,
      };
    }).toList();

    if (rows.isNotEmpty) {
      await _client.from('student_fee_items').insert(rows);
    }
  }

  Future<void> updateStudent(String id, Student student) async {
    await _client.from('students').update(student.toInsertJson()).eq('id', id);
  }

  Future<void> deleteStudent(String id) async {
    await _client.from('students').delete().eq('id', id);
  }
}
