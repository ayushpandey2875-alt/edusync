import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../services/fee_payment_service.dart';

/// Shows every fee payment collected today, with a date picker to
/// look back at any past date's collections instead.
class TodaysCollectionPage extends StatefulWidget {
  const TodaysCollectionPage({super.key});

  @override
  State<TodaysCollectionPage> createState() => _TodaysCollectionPageState();
}

class _TodaysCollectionPageState extends State<TodaysCollectionPage> {
  DateTime _selectedDate = DateTime.now();
  List<Map<String, dynamic>> _payments = [];
  Map<String, String> _feeTypeLabels = {};
  bool _loading = true;
  String? _error;

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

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
      final labelRows = await Supabase.instance.client
          .from('fee_type_master')
          .select('code, label');
      final labels = <String, String>{
        for (final row in (labelRows as List))
          row['code'] as String: row['label'] as String,
      };

      final payments = _isToday
          ? await FeePaymentService.instance.getTodaysPaymentsWithDetails()
          : await FeePaymentService.instance.getPaymentsWithDetailsForDate(
              _selectedDate,
            );

      if (!mounted) return;
      setState(() {
        _payments = payments;
        _feeTypeLabels = labels;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load collections: $e';
        _loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      await _load();
    }
  }

  double get _totalCollected {
    return _payments.fold<double>(
      0,
      (sum, row) => sum + (row['amount'] as num).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: Text(
          _isToday ? "Today's Collection" : 'Collection History',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Select Date',
          ),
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
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '₹${formatIndianCurrency(_totalCollected)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_payments.length} payments',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _payments.isEmpty
                        ? ListView(
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(
                                  child: Text('No collections on this date'),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _payments.length,
                            itemBuilder: (context, index) {
                              final row = _payments[index];
                              final feeItem =
                                  row['student_fee_items']
                                      as Map<String, dynamic>?;
                              final studentName =
                                  feeItem?['student_name'] as String? ??
                                  'Unknown';
                              final className =
                                  feeItem?['class_name'] as String? ?? '';
                              final feeTypeCode =
                                  feeItem?['fee_type'] as String? ?? '';
                              final feeTypeLabel =
                                  _feeTypeLabels[feeTypeCode] ?? feeTypeCode;
                              final amount = (row['amount'] as num).toDouble();
                              final date = DateTime.parse(
                                row['payment_date'] as String,
                              );
                              final takenBy = row['taken_by'] as String? ?? '';

                              return _CollectionTile(
                                studentName: studentName,
                                className: className,
                                feeTypeLabel: feeTypeLabel,
                                amount: amount,
                                date: date,
                                takenBy: takenBy,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    required this.studentName,
    required this.className,
    required this.feeTypeLabel,
    required this.amount,
    required this.date,
    required this.takenBy,
  });

  final String studentName;
  final String className;
  final String feeTypeLabel;
  final double amount;
  final DateTime date;
  final String takenBy;

  @override
  Widget build(BuildContext context) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final period = date.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:${date.minute.toString().padLeft(2, '0')} $period';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withOpacity(0.15),
            child: Icon(Icons.receipt_long, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  studentName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Class $className • $feeTypeLabel',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '$timeStr • By: $takenBy',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${formatIndianCurrency(amount)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.success,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
