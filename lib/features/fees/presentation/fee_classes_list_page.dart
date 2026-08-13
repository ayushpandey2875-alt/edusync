import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../students/data/student_model.dart';
import '../../students/services/student_service.dart';
import 'students_fee_list_page.dart';

/// Entry point for the Fees tab — mirrors the Students tab's class
/// list, since fees are always browsed by class → student.
class FeeClassesListPage extends StatefulWidget {
  const FeeClassesListPage({super.key});

  @override
  State<FeeClassesListPage> createState() => FeeClassesListPageState();
}

class FeeClassesListPageState extends State<FeeClassesListPage> {
  Map<String, int> _classCounts = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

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
        builder: (_) => StudentsFeeListPage(className: className),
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
          'Fees',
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
                  return _ClassFeeTile(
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

class _ClassFeeTile extends StatelessWidget {
  const _ClassFeeTile({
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
                  child: Icon(Icons.currency_rupee, color: AppColors.primary),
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
