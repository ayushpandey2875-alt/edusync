import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/student_model.dart';
import '../services/student_service.dart';
import 'students_in_class_page.dart';

/// Entry point for the Students tab — shows every class with its
/// student count. Tapping a class opens the student list for it.
class ClassesListPage extends StatefulWidget {
  const ClassesListPage({super.key});

  @override
  State<ClassesListPage> createState() => ClassesListPageState();
}

class ClassesListPageState extends State<ClassesListPage> {
  Map<String, int> _classCounts = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Public so MainNavigation / SessionSwitcher can trigger a refresh.
  Future<void> reload() => _load();

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final counts = await StudentService.instance.getClassCounts();
      if (!mounted) return;
      setState(() {
        _classCounts = counts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load classes: $e';
        _loading = false;
      });
    }
  }

  Future<void> _openClass(String className) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentsInClassPage(className: className),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Students',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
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
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: SchoolClasses.all.length,
                itemBuilder: (context, index) {
                  final className = SchoolClasses.all[index];
                  final count = _classCounts[className] ?? 0;
                  return _ClassTile(
                    className: className,
                    studentCount: count,
                    onTap: () => _openClass(className),
                  );
                },
              ),
            ),
    );
  }
}

class _ClassTile extends StatelessWidget {
  const _ClassTile({
    required this.className,
    required this.studentCount,
    required this.onTap,
  });

  final String className;
  final int studentCount;
  final VoidCallback onTap;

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
                  radius: 24,
                  backgroundColor: AppColors.primary.withOpacity(0.15),
                  child: Icon(Icons.class_, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Class $className',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '$studentCount Students',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
