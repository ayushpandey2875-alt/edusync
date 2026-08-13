import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/student_model.dart';
import '../services/student_service.dart';
import 'add_student_page.dart';
import 'student_detail_page.dart';

class StudentsInClassPage extends StatefulWidget {
  const StudentsInClassPage({super.key, required this.className});

  final String className;

  @override
  State<StudentsInClassPage> createState() => _StudentsInClassPageState();
}

class _StudentsInClassPageState extends State<StudentsInClassPage> {
  List<Student> _students = [];
  bool _loading = true;
  String? _error;
  String _searchQuery = '';
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await StudentService.instance.getStudentsInClass(
        widget.className,
      );
      if (!mounted) return;
      setState(() {
        _students = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load students: $e';
        _loading = false;
      });
    }
  }

  List<Student> get _filtered {
    if (_searchQuery.trim().isEmpty) return _students;
    final query = _searchQuery.toLowerCase();
    return _students
        .where((s) => s.name.toLowerCase().contains(query))
        .toList();
  }

  Future<void> _addStudent() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddStudentPage(fixedClassName: widget.className),
      ),
    );
    if (added == true) await _load();
  }

  Future<void> _editStudent(Student student) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AddStudentPage(fixedClassName: widget.className, existing: student),
      ),
    );
    if (updated == true) await _load();
  }

  Future<void> _openDetail(Student student) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudentDetailPage(student: student)),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search student...',
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : Text(
                'Class ${widget.className}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                if (_searching) _searchQuery = '';
                _searching = !_searching;
              });
            },
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: _addStudent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(_error!),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: _filtered.isEmpty
                  ? ListView(
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(
                            child: Text('No students in this class yet'),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filtered.length,
                      itemBuilder: (context, index) {
                        final student = _filtered[index];
                        return _StudentTile(
                          student: student,
                          onTap: () => _openDetail(student),
                          onEdit: () => _editStudent(student),
                        );
                      },
                    ),
            ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({
    required this.student,
    required this.onTap,
    required this.onEdit,
  });

  final Student student;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: AppColors.primary.withOpacity(0.15),
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Roll No: ${student.roll}${student.admissionNumber.isNotEmpty ? ' • Adm: ${student.admissionNumber}' : ''}',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Edit',
                ),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
