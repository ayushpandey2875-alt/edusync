import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../students/data/student_model.dart';
import '../data/fee_item_model.dart';
import '../data/fee_type_model.dart';
import '../services/fee_type_service.dart';
import '../services/student_fee_item_service.dart';
import 'fee_item_detail_page.dart';

/// The full fee profile for one student — summary card at top, then
/// a row for every fee type (Admission, each month, Half-Yearly,
/// etc.) showing its amount/status, tappable to view/add payments.
class StudentFeeProfilePage extends StatefulWidget {
  const StudentFeeProfilePage({super.key, required this.student});

  final Student student;

  @override
  State<StudentFeeProfilePage> createState() => _StudentFeeProfilePageState();
}

class _StudentFeeProfilePageState extends State<StudentFeeProfilePage> {
  List<StudentFeeItem> _items = [];
  Map<String, String> _feeTypeLabels = {};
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
      final feeTypes = await FeeTypeService.instance.getAll();
      final labels = {for (final t in feeTypes) t.code: t.label};

      final items = await StudentFeeItemService.instance
          .getOrCreateItemsForStudent(widget.student);

      // Sort by the master list's display order.
      final orderMap = {for (final t in feeTypes) t.code: t.displayOrder};
      items.sort(
        (a, b) =>
            (orderMap[a.feeType] ?? 999).compareTo(orderMap[b.feeType] ?? 999),
      );

      if (!mounted) return;
      setState(() {
        _items = items;
        _feeTypeLabels = labels;
        _loading = false;
        if (items.isEmpty) {
          _error =
              'DEBUG: feeTypes found = ${feeTypes.length}, items created = ${items.length}. '
              'This means no error occurred, but 0 fee-type rows were returned.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load fee profile: $e';
        _loading = false;
      });
    }
  }

  double get _totalFee =>
      _items.fold<double>(0, (sum, i) => sum + i.totalAmount);
  double get _totalPaid =>
      _items.fold<double>(0, (sum, i) => sum + i.paidAmount);
  double get _totalDue => _items.fold<double>(0, (sum, i) => sum + i.dueAmount);

  Future<void> _openItem(StudentFeeItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FeeItemDetailPage(
          item: item,
          feeTypeLabel: _feeTypeLabels[item.feeType] ?? item.feeType,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Fee Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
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
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          student.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Class ${student.className} • Roll No: ${student.roll}',
                          style: const TextStyle(color: Colors.white70),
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
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            label: 'Total Fee',
                            value: formatIndianCurrency(_totalFee),
                          ),
                        ),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Paid',
                            value: formatIndianCurrency(_totalPaid),
                            color: AppColors.success,
                          ),
                        ),
                        Expanded(
                          child: _SummaryStat(
                            label: 'Due',
                            value: formatIndianCurrency(_totalDue),
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Fee Types',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  ..._items.map(
                    (item) => _FeeTypeRow(
                      item: item,
                      label: _feeTypeLabels[item.feeType] ?? item.feeType,
                      onTap: () => _openItem(item),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          '₹$value',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _FeeTypeRow extends StatelessWidget {
  const _FeeTypeRow({
    required this.item,
    required this.label,
    required this.onTap,
  });

  final StudentFeeItem item;
  final String label;
  final VoidCallback onTap;

  Color get _statusColor {
    if (item.isFullyPaid) return AppColors.success;
    if (item.isPartiallyPaid) return AppColors.warning;
    return AppColors.error;
  }

  String get _statusLabel {
    if (item.totalAmount <= 0) return 'Not Set';
    if (item.isFullyPaid) return 'Paid';
    if (item.isPartiallyPaid) return 'Partial';
    return 'Pending';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.totalAmount > 0
                            ? '₹${formatIndianCurrency(item.paidAmount)} / ₹${formatIndianCurrency(item.totalAmount)}'
                            : 'Amount not set',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      color: _statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, size: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
