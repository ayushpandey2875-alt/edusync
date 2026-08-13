import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../data/fee_item_model.dart';
import '../services/fee_payment_service.dart';
import '../services/receipt_number_service.dart';
import '../services/receipt_pdf_service.dart';
import '../services/student_fee_item_service.dart';

/// Detail view for one fee-type item (e.g. "Monthly Fee - April" for
/// one student). Lets staff set/edit the total amount, record
/// payments (supporting partials), and view/edit the full payment
/// history for this fee type.
class FeeItemDetailPage extends StatefulWidget {
  const FeeItemDetailPage({
    super.key,
    required this.item,
    required this.feeTypeLabel,
  });

  final StudentFeeItem item;
  final String feeTypeLabel;

  @override
  State<FeeItemDetailPage> createState() => _FeeItemDetailPageState();
}

class _FeeItemDetailPageState extends State<FeeItemDetailPage> {
  late StudentFeeItem _item;
  List<FeePayment> _payments = [];
  bool _loadingPayments = true;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() => _loadingPayments = true);
    try {
      final payments = await FeePaymentService.instance.getPaymentsForItem(
        _item.id,
      );
      if (!mounted) return;
      setState(() {
        _payments = payments;
        _loadingPayments = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingPayments = false);
      _showSnack('Could not load payment history: $e');
    }
  }

  Future<void> _refreshItemTotals() async {
    // paid_amount lives on the item row and is updated by the payment
    // service — re-read it here so the header reflects the latest total.
    final payments = await FeePaymentService.instance.getPaymentsForItem(
      _item.id,
    );
    final totalPaid = payments.fold<double>(0, (sum, p) => sum + p.amount);
    if (!mounted) return;
    setState(() {
      _item = StudentFeeItem(
        id: _item.id,
        studentId: _item.studentId,
        studentName: _item.studentName,
        className: _item.className,
        rollNumber: _item.rollNumber,
        feeType: _item.feeType,
        totalAmount: _item.totalAmount,
        paidAmount: totalPaid,
        sessionId: _item.sessionId,
      );
    });
  }

  Future<void> _editTotalAmount() async {
    final controller = TextEditingController(
      text: _item.totalAmount.toStringAsFixed(0),
    );

    final newAmount = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set Amount — ${widget.feeTypeLabel}'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Total Amount',
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              Navigator.pop(context, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newAmount == null) return;

    try {
      await StudentFeeItemService.instance.updateTotalAmount(
        _item.id,
        newAmount,
      );
      if (!mounted) return;
      setState(() {
        _item = StudentFeeItem(
          id: _item.id,
          studentId: _item.studentId,
          studentName: _item.studentName,
          className: _item.className,
          rollNumber: _item.rollNumber,
          feeType: _item.feeType,
          totalAmount: newAmount,
          paidAmount: _item.paidAmount,
          sessionId: _item.sessionId,
        );
      });
    } catch (e) {
      _showSnack('Could not update amount: $e');
    }
  }

  Future<void> _addPayment() async {
    if (_item.totalAmount <= 0) {
      _showSnack('Please set the total amount first');
      return;
    }
    if (_item.dueAmount <= 0) {
      _showSnack('This fee is already fully paid');
      return;
    }

    final result = await showModalBottomSheet<FeePayment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddPaymentSheet(item: _item),
    );

    if (result == null) return;

    try {
      await FeePaymentService.instance.addPayment(result);
      await _refreshItemTotals();
      await _loadPayments();
      if (!mounted) return;
      _showReceiptOptions(result);
    } catch (e) {
      _showSnack('Could not save payment: $e');
    }
  }

  Future<void> _editPayment(FeePayment payment) async {
    final result = await showModalBottomSheet<FeePayment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddPaymentSheet(item: _item, existing: payment),
    );

    if (result == null) return;

    try {
      await FeePaymentService.instance.updatePayment(payment, result);
      await _refreshItemTotals();
      await _loadPayments();
    } catch (e) {
      _showSnack('Could not update payment: $e');
    }
  }

  Future<void> _deletePayment(FeePayment payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Payment'),
        content: Text(
          'Delete this payment of ₹${formatIndianCurrency(payment.amount)}?',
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
      await FeePaymentService.instance.deletePayment(payment);
      await _refreshItemTotals();
      await _loadPayments();
    } catch (e) {
      _showSnack('Could not delete payment: $e');
    }
  }

  /// Shows a popup after a successful payment, letting staff print
  /// the receipt or share it (e.g. on WhatsApp) via the system
  /// share sheet.
  Future<void> _showReceiptOptions(FeePayment payment) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment Recorded'),
        content: Text(
          'Receipt ${payment.receiptNumber} for ₹${formatIndianCurrency(payment.amount)} has been saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _generateAndPrint(payment);
            },
            child: const Text('Print'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              Navigator.pop(context);
              await _generateAndShare(payment);
            },
            child: const Text(
              'Share Receipt',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _generateAndPrint(FeePayment payment) async {
    try {
      final bytes = await ReceiptPdfService.generateReceipt(
        payment: payment,
        item: _item,
        feeTypeLabel: widget.feeTypeLabel,
      );
      await ReceiptPdfService.printReceipt(bytes);
    } catch (e) {
      _showSnack('Could not print receipt: $e');
    }
  }

  Future<void> _generateAndShare(FeePayment payment) async {
    try {
      final bytes = await ReceiptPdfService.generateReceipt(
        payment: payment,
        item: _item,
        feeTypeLabel: widget.feeTypeLabel,
      );
      await ReceiptPdfService.shareReceipt(bytes, payment.receiptNumber);
    } catch (e) {
      _showSnack('Could not share receipt: $e');
    }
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
        title: Text(
          widget.feeTypeLabel,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _editTotalAmount,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Set Amount',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        onPressed: _addPayment,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Payment', style: TextStyle(color: Colors.white)),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _refreshItemTotals();
          await _loadPayments();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  _row(
                    'Total Amount',
                    '₹${formatIndianCurrency(_item.totalAmount)}',
                  ),
                  const Divider(),
                  _row(
                    'Paid Amount',
                    '₹${formatIndianCurrency(_item.paidAmount)}',
                    color: AppColors.success,
                  ),
                  const Divider(),
                  _row(
                    'Due Amount',
                    '₹${formatIndianCurrency(_item.dueAmount)}',
                    color: AppColors.error,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Payment History',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_loadingPayments)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_payments.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: Text('No payments recorded yet')),
              )
            else
              ..._payments.map(
                (payment) => _PaymentTile(
                  payment: payment,
                  onEdit: () => _editPayment(payment),
                  onDelete: () => _deletePayment(payment),
                  onReceipt: () => _showReceiptOptions(payment),
                ),
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _row(String title, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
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
    required this.onReceipt,
  });

  final FeePayment payment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReceipt;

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
                  '₹${formatIndianCurrency(payment.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${payment.paymentMode} • ${payment.paymentDate.day}/${payment.paymentDate.month}/${payment.paymentDate.year}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Receipt: ${payment.receiptNumber} • By: ${payment.takenBy}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                if (payment.remarks.isNotEmpty)
                  Text(
                    payment.remarks,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onReceipt,
            icon: Icon(
              Icons.picture_as_pdf_outlined,
              size: 18,
              color: AppColors.primary,
            ),
            tooltip: 'Print/Share Receipt',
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

/// Bottom sheet for recording or editing a payment.
class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({required this.item, this.existing});

  final StudentFeeItem item;
  final FeePayment? existing;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _remarksController = TextEditingController();
  final _receiptController = TextEditingController();
  final _takenByController = TextEditingController();

  String _paymentMode = 'Cash';
  DateTime _paymentDate = DateTime.now();
  bool _generatingReceipt = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _amountController.text = existing.amount.toStringAsFixed(0);
      _remarksController.text = existing.remarks;
      _receiptController.text = existing.receiptNumber;
      _takenByController.text = existing.takenBy;
      _paymentMode = existing.paymentMode;
      _paymentDate = existing.paymentDate;
    } else {
      _amountController.text = widget.item.dueAmount.toStringAsFixed(0);
      _generateReceipt();
    }
  }

  Future<void> _generateReceipt() async {
    setState(() => _generatingReceipt = true);
    final receipt = await ReceiptNumberService.generate();
    if (!mounted) return;
    setState(() {
      _receiptController.text = receipt;
      _generatingReceipt = false;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _remarksController.dispose();
    _receiptController.dispose();
    _takenByController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _paymentDate = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());

    Navigator.pop(
      context,
      FeePayment(
        id: widget.existing?.id ?? '',
        feeItemId: widget.item.id,
        amount: amount,
        paymentMode: _paymentMode,
        paymentDate: _paymentDate,
        receiptNumber: _receiptController.text.trim(),
        takenBy: _takenByController.text.trim(),
        remarks: _remarksController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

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
                  isEditing ? 'Edit Payment' : 'Add Payment',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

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
                    if (double.tryParse(value) == null) return 'Invalid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  initialValue: _paymentMode,
                  decoration: const InputDecoration(
                    labelText: 'Payment Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'Online', child: Text('Online')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(
                      value: 'Bank Transfer',
                      child: Text('Bank Transfer'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _paymentMode = v);
                  },
                ),
                const SizedBox(height: 12),

                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Payment Date',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      '${_paymentDate.day}/${_paymentDate.month}/${_paymentDate.year}',
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _receiptController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Receipt Number',
                    border: const OutlineInputBorder(),
                    suffixIcon: _generatingReceipt
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _takenByController,
                  decoration: const InputDecoration(
                    labelText: 'Taken By',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Enter who took this payment';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _remarksController,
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
                    onPressed: _generatingReceipt ? null : _submit,
                    child: Text(
                      isEditing ? 'Update Payment' : 'Save Payment',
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
