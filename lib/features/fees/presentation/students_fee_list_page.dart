import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../students/data/student_model.dart';
import '../../students/services/student_service.dart';
import '../data/fee_item_model.dart';
import '../services/student_fee_item_service.dart';
import 'student_fee_profile_page.dart';

/// Shows every student in a class with their overall fee status
/// (total due across all fee types), so staff can quickly see who
/// still owes money.
class StudentsFeeListPage extends StatefulWidget {
  const StudentsFeeListPage({super.key, required this.className});

  final String className;

  @override
  State<StudentsFeeListPage> createState() => _StudentsFeeListPageState();
}

class _StudentSummary {
  _StudentSummary({
    required this.student,
    required this.totalDue,
    required this.totalPaid,
  });
  final Student student;
  final double totalDue;
  final double totalPaid;
}

class _StudentsFeeListPageState extends State<StudentsFeeListPage> {
  List<_StudentSummary> _summaries = [];
  bool _loading = true;
  String? _error;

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
      final students = await StudentService.instance.getStudentsInClass(
        widget.className,
      );
      final classItems = await StudentFeeItemService.instance.getItemsForClass(
        widget.className,
      );

      final itemsByStudent = <String, List<StudentFeeItem>>{};
      for (final item in classItems) {
        itemsByStudent.putIfAbsent(item.studentId, () => []).add(item);
      }

      final summaries = students.map((student) {
        final items = itemsByStudent[student.id] ?? [];
        final totalDue = items.fold<double>(0, (sum, i) => sum + i.dueAmount);
        final totalPaid = items.fold<double>(0, (sum, i) => sum + i.paidAmount);
        return _StudentSummary(
          student: student,
          totalDue: totalDue,
          totalPaid: totalPaid,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _summaries = summaries;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load fee data: $e';
        _loading = false;
      });
    }
  }

  Future<void> _openProfile(Student student) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentFeeProfilePage(student: student),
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
        title: Text(
          'Class ${widget.className} — Fees',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
          : _summaries.isEmpty
          ? const Center(child: Text('No students in this class yet'))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _summaries.length,
                itemBuilder: (context, index) {
                  final summary = _summaries[index];
                  return _StudentFeeTile(
                    summary: summary,
                    onTap: () => _openProfile(summary.student),
                  );
                },
              ),
            ),
    );
  }
}

class _StudentFeeTile extends StatelessWidget {
  const _StudentFeeTile({required this.summary, required this.onTap});

  final _StudentSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasDue = summary.totalDue > 0;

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
                  backgroundColor:
                      (hasDue ? AppColors.error : AppColors.success)
                          .withOpacity(0.15),
                  child: Icon(
                    hasDue ? Icons.pending_actions : Icons.check_circle,
                    color: hasDue ? AppColors.error : AppColors.success,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.student.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Roll No: ${summary.student.roll}',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      hasDue
                          ? '₹${formatIndianCurrency(summary.totalDue)} due'
                          : 'Paid up',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: hasDue ? AppColors.error : AppColors.success,
                      ),
                    ),
                    Text(
                      'Paid ₹${formatIndianCurrency(summary.totalPaid)}',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
