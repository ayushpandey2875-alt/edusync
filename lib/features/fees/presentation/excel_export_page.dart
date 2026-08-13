import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../students/data/student_model.dart';
import '../services/excel_export_service.dart';

/// Lets staff export a class-wise fee report, or a payments report
/// for any date range, as a downloadable/shareable .xlsx file.
class ExcelExportPage extends StatefulWidget {
  const ExcelExportPage({super.key});

  @override
  State<ExcelExportPage> createState() => _ExcelExportPageState();
}

class _ExcelExportPageState extends State<ExcelExportPage> {
  String _selectedClass = SchoolClasses.all.first;
  DateTimeRange _selectedRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 7)),
    end: DateTime.now(),
  );

  bool _exportingClassReport = false;
  bool _exportingPaymentsReport = false;

  Future<void> _exportClassReport() async {
    setState(() => _exportingClassReport = true);
    try {
      final path = await ExcelExportService.exportClassFeeReport(
        _selectedClass,
      );
      if (!mounted) return;
      await _showExportedDialog(path);
    } catch (e) {
      _showSnack('Could not export report: $e');
    } finally {
      if (mounted) setState(() => _exportingClassReport = false);
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedRange,
    );
    if (picked != null) setState(() => _selectedRange = picked);
  }

  Future<void> _exportPaymentsReport() async {
    setState(() => _exportingPaymentsReport = true);
    try {
      final path = await ExcelExportService.exportPaymentsReport(
        startDate: _selectedRange.start,
        endDate: _selectedRange.end,
      );
      if (!mounted) return;
      await _showExportedDialog(path);
    } catch (e) {
      _showSnack('Could not export report: $e');
    } finally {
      if (mounted) setState(() => _exportingPaymentsReport = false);
    }
  }

  /// Shows the saved file's location with platform-appropriate
  /// actions: on mobile, Share is the primary (and reliable) option;
  /// on desktop, Open File / Show in Folder work better since the
  /// OS share sheet doesn't support attaching real files to every app.
  Future<void> _showExportedDialog(String path) async {
    final isDesktop = ExcelExportService.isDesktop;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Ready'),
        content: Text('Saved to:\n$path'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (isDesktop)
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await ExcelExportService.showInFolder(path);
                } catch (e) {
                  _showSnack('Could not open folder: $e');
                }
              },
              child: const Text('Show in Folder'),
            ),
          if (isDesktop)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await ExcelExportService.openFile(path);
                } catch (e) {
                  _showSnack('Could not open file: $e');
                }
              },
              child: const Text(
                'Open File',
                style: TextStyle(color: Colors.white),
              ),
            )
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await ExcelExportService.shareFile(path);
                } catch (e) {
                  _showSnack('Could not share: $e');
                }
              },
              child: const Text('Share', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Excel Export',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'Class Fee Report',
            description:
                'Total, Paid, and Due amount for every fee type of every student in a class.',
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedClass,
                  decoration: const InputDecoration(
                    labelText: 'Select Class',
                    border: OutlineInputBorder(),
                  ),
                  items: SchoolClasses.all
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedClass = v);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: _exportingClassReport
                        ? null
                        : _exportClassReport,
                    icon: _exportingClassReport
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.table_chart, color: Colors.white),
                    label: const Text(
                      'Export Class Report',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _SectionCard(
            title: 'Payments Report',
            description:
                'Every payment collected within a date range, with student, fee type, and receipt details.',
            child: Column(
              children: [
                InkWell(
                  onTap: _pickDateRange,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date Range',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      '${_selectedRange.start.day}/${_selectedRange.start.month}/${_selectedRange.start.year}'
                      '  —  '
                      '${_selectedRange.end.day}/${_selectedRange.end.month}/${_selectedRange.end.year}',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: _exportingPaymentsReport
                        ? null
                        : _exportPaymentsReport,
                    icon: _exportingPaymentsReport
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.receipt_long, color: Colors.white),
                    label: const Text(
                      'Export Payments Report',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
