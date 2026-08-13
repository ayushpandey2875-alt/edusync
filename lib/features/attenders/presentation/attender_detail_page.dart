import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../data/attender_model.dart';
import '../data/attender_submission_model.dart';
import '../services/attender_service.dart';
import '../services/attender_submission_service.dart';
import 'add_attender_page.dart';

class AttenderDetailPage extends StatefulWidget {
  const AttenderDetailPage({super.key, required this.attender});

  final Attender attender;

  @override
  State<AttenderDetailPage> createState() => _AttenderDetailPageState();
}

class _AttenderDetailPageState extends State<AttenderDetailPage> {
  late Attender _attender;
  bool _deleting = false;

  List<AttenderSubmission> _submissions = [];
  bool _loadingSubmissions = true;

  @override
  void initState() {
    super.initState();
    _attender = widget.attender;
    _loadSubmissions();
  }

  Future<void> _loadSubmissions() async {
    setState(() => _loadingSubmissions = true);
    try {
      final data = await AttenderSubmissionService.instance
          .getSubmissionsForAttender(_attender.id);
      if (!mounted) return;
      setState(() {
        _submissions = data;
        _loadingSubmissions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSubmissions = false);
      _showSnack('Could not load submissions: $e');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editAttender() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddAttenderPage(existing: _attender)),
    );
    if (updated == true) {
      final refreshed = await AttenderService.instance.getAllAttenders();
      final match = refreshed.where((a) => a.id == _attender.id);
      if (match.isNotEmpty && mounted) {
        setState(() => _attender = match.first);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Attender'),
        content: Text('Delete ${_attender.name}\'s record permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _deleting = true);
    try {
      await AttenderService.instance.deleteAttender(_attender.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showSnack('Could not delete: $e');
    }
  }

  /// Shared bottom sheet for both adding a new submission and editing
  /// an existing one — pass [existing] to pre-fill and edit in place.
  Future<void> _openSubmissionSheet({AttenderSubmission? existing}) async {
    final amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    final remarksController = TextEditingController(
      text: existing?.remarks ?? '',
    );
    DateTime selectedDate = existing?.submissionDate ?? DateTime.now();

    final result = await showModalBottomSheet<AttenderSubmission>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing != null ? 'Edit Submission' : 'Add Submission',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount Submitted',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setSheetState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Submission Date',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: remarksController,
                      decoration: const InputDecoration(
                        labelText: 'Remarks (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        onPressed: () {
                          final amount = double.tryParse(
                            amountController.text.trim(),
                          );
                          if (amount == null || amount <= 0) return;
                          Navigator.pop(
                            context,
                            AttenderSubmission(
                              id: existing?.id ?? '',
                              attenderId: _attender.id,
                              amount: amount,
                              submissionDate: selectedDate,
                              remarks: remarksController.text.trim(),
                            ),
                          );
                        },
                        child: Text(
                          existing != null
                              ? 'Update Submission'
                              : 'Save Submission',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result == null) return;

    try {
      if (existing != null) {
        await AttenderSubmissionService.instance.updateSubmission(
          existing.id,
          result,
        );
      } else {
        await AttenderSubmissionService.instance.addSubmission(result);
      }
      await _loadSubmissions();
    } catch (e) {
      _showSnack('Could not save submission: $e');
    }
  }

  Future<void> _deleteSubmission(AttenderSubmission submission) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Submission'),
        content: Text(
          'Delete submission of ₹${formatIndianCurrency(submission.amount)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AttenderSubmissionService.instance.deleteSubmission(submission.id);
      await _loadSubmissions();
    } catch (e) {
      _showSnack('Could not delete submission: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final attender = _attender;
    final percentage = attender.collectionPercentage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Attender Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _editAttender,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: _deleting ? null : _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: () => _openSubmissionSheet(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Submission',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadSubmissions,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: const Icon(
                        Icons.person,
                        size: 55,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      attender.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${attender.totalStudents} Students Managed',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Collection Progress',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (percentage / 100).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.border,
                        valueColor: AlwaysStoppedAnimation(
                          percentage >= 80
                              ? AppColors.success
                              : percentage >= 50
                              ? AppColors.warning
                              : AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${percentage.toStringAsFixed(1)}% Completed',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(
                      Icons.currency_rupee,
                      'Total Collection',
                      '₹${formatIndianCurrency(attender.totalCollection)}',
                    ),
                    _row(
                      Icons.pending_actions,
                      'Total Due',
                      '₹${formatIndianCurrency(attender.totalDue)}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Submission History',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),

              if (_loadingSubmissions)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_submissions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: Text('No submissions recorded yet')),
                )
              else
                ..._submissions.map(
                  (s) => _SubmissionTile(
                    submission: s,
                    onEdit: () => _openSubmissionSheet(existing: s),
                    onDelete: () => _deleteSubmission(s),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(title)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SubmissionTile extends StatelessWidget {
  const _SubmissionTile({
    required this.submission,
    required this.onEdit,
    required this.onDelete,
  });

  final AttenderSubmission submission;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '₹${formatIndianCurrency(submission.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${submission.submissionDate.day}/${submission.submissionDate.month}/${submission.submissionDate.year}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                if (submission.remarks.isNotEmpty)
                  Text(
                    submission.remarks,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
          IconButton(
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, size: 18, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
