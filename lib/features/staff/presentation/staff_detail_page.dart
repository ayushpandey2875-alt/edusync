import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../attendance/presentation/monthly_staff_attendance_page.dart';
import '../data/staff_model.dart';
import '../services/staff_service.dart';
import 'add_staff_page.dart';

class StaffDetailPage extends StatefulWidget {
  const StaffDetailPage({super.key, required this.staff});

  final Staff staff;

  @override
  State<StaffDetailPage> createState() => _StaffDetailPageState();
}

class _StaffDetailPageState extends State<StaffDetailPage> {
  final StaffService _service = StaffService.instance;

  late Staff _staff;
  List<SalaryPayment> _payments = [];
  bool _loading = true;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _staff = widget.staff;
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() => _loading = true);
    try {
      final data = await _service.getSalaryPayments(_staff.id);
      if (!mounted) return;
      setState(() {
        _payments = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showSnack('Could not load salary history: $e');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  double get _totalPaid =>
      _payments.fold<double>(0, (sum, p) => sum + p.amountPaid);

  Future<void> _editStaff() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddStaffPage(existing: _staff)),
    );
    if (updated == true) {
      final refreshed = await _service.getAllStaff();
      final match = refreshed.where((s) => s.id == _staff.id);
      if (match.isNotEmpty && mounted) {
        setState(() => _staff = match.first);
      }
    }
  }

  Future<void> _confirmDeleteStaff() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Staff'),
        content: Text('Delete ${_staff.name}\'s record permanently?'),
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
      await _service.deleteStaff(_staff.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showSnack('Could not delete: $e');
    }
  }

  void _openAttendanceHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MonthlyStaffAttendancePage(
          staffId: _staff.id,
          staffName: _staff.name,
        ),
      ),
    );
  }

  Future<void> _payNow() async {
    final result = await showModalBottomSheet<SalaryPayment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PaySalarySheet(staff: _staff),
    );

    if (result == null) return;

    try {
      await _service.addSalaryPayment(result);
      await _loadPayments();
    } catch (e) {
      _showSnack('Could not save payment: $e');
    }
  }

  Future<void> _editPayment(SalaryPayment payment) async {
    final result = await showModalBottomSheet<SalaryPayment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PaySalarySheet(staff: _staff, existing: payment),
    );

    if (result == null) return;

    try {
      await _service.updateSalaryPayment(payment.id, result);
      await _loadPayments();
    } catch (e) {
      _showSnack('Could not update payment: $e');
    }
  }

  Future<void> _deletePayment(SalaryPayment payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Payment'),
        content: Text(
          'Delete salary payment of ₹${formatIndianCurrency(payment.amountPaid)} for ${payment.month}?',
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
      await _service.deleteSalaryPayment(payment.id);
      await _loadPayments();
    } catch (e) {
      _showSnack('Could not delete payment: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = _staff;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Staff Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _editStaff,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: _deleting ? null : _confirmDeleteStaff,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadPayments,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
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
                      staff.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      staff.role,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(
                      'Monthly Salary',
                      '₹${formatIndianCurrency(staff.monthlySalary)}',
                    ),
                    const Divider(),
                    _row(
                      'Total Paid (all time)',
                      '₹${formatIndianCurrency(_totalPaid)}',
                      valueColor: AppColors.success,
                    ),
                    if (staff.mobile.isNotEmpty) ...[
                      const Divider(),
                      _row('Mobile', staff.mobile),
                    ],
                    if (staff.email.isNotEmpty) ...[
                      const Divider(),
                      _row('Email', staff.email),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _payNow,
                  icon: const Icon(Icons.payments, color: Colors.white),
                  label: const Text(
                    'Pay Salary',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              InkWell(
                onTap: _openAttendanceHistory,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primary.withOpacity(0.15),
                        child: Icon(
                          Icons.calendar_month,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'View Attendance History',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Payment History',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                )
              else if (_payments.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No salary payments recorded yet'),
                )
              else
                ..._payments.map(
                  (p) => _PaymentTile(
                    payment: p,
                    onEdit: () => _editPayment(p),
                    onDelete: () => _deletePayment(p),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String title, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.payment,
    required this.onEdit,
    required this.onDelete,
  });

  final SalaryPayment payment;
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
          Icon(Icons.receipt_long, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.month,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${payment.paymentMode} • ${payment.paymentDate.day}/${payment.paymentDate.month}/${payment.paymentDate.year}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${formatIndianCurrency(payment.amountPaid)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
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

/// Bottom sheet form to record or edit a salary payment. The month
/// is a proper Month + Year picker instead of free text, so history
/// is consistent and sortable.
class _PaySalarySheet extends StatefulWidget {
  const _PaySalarySheet({required this.staff, this.existing});

  final Staff staff;
  final SalaryPayment? existing;

  @override
  State<_PaySalarySheet> createState() => _PaySalarySheetState();
}

class _PaySalarySheetState extends State<_PaySalarySheet> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String _paymentMode = 'Cash';
  late int _selectedMonthIndex; // 0-11
  late int _selectedYear;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _amountController.text = existing.amountPaid.toStringAsFixed(0);
      _paymentMode = existing.paymentMode;
      final parts = existing.month.split(' ');
      _selectedMonthIndex = _monthNames.indexOf(parts.first).clamp(0, 11);
      _selectedYear =
          int.tryParse(parts.length > 1 ? parts[1] : '') ?? DateTime.now().year;
    } else {
      _amountController.text = widget.staff.monthlySalary.toStringAsFixed(0);
      final now = DateTime.now();
      _selectedMonthIndex = now.month - 1;
      _selectedYear = now.year;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final monthLabel = '${_monthNames[_selectedMonthIndex]} $_selectedYear';

    Navigator.pop(
      context,
      SalaryPayment(
        id: widget.existing?.id ?? '',
        staffId: widget.staff.id,
        staffName: widget.staff.name,
        amountPaid: double.parse(_amountController.text.trim()),
        month: monthLabel,
        paymentDate: widget.existing?.paymentDate ?? DateTime.now(),
        paymentMode: _paymentMode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = List.generate(6, (i) => DateTime.now().year - 2 + i);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing
                      ? 'Edit Salary Payment'
                      : 'Pay Salary — ${widget.staff.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedMonthIndex,
                        decoration: const InputDecoration(
                          labelText: 'Month',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i,
                            child: Text(_monthNames[i]),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedMonthIndex = v);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: years.contains(_selectedYear)
                            ? _selectedYear
                            : years.first,
                        decoration: const InputDecoration(
                          labelText: 'Year',
                          border: OutlineInputBorder(),
                        ),
                        items: years
                            .map(
                              (y) =>
                                  DropdownMenuItem(value: y, child: Text('$y')),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedYear = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return 'Enter amount';
                    if (double.tryParse(value) == null) {
                      return 'Invalid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  initialValue: _paymentMode,
                  decoration: const InputDecoration(
                    labelText: 'Payment Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'Online', child: Text('Online')),
                    DropdownMenuItem(
                      value: 'Bank Transfer',
                      child: Text('Bank Transfer'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _paymentMode = v);
                  },
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: _submit,
                    child: Text(
                      _isEditing ? 'Update Payment' : 'Confirm Payment',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
