import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../data/attender_model.dart';
import '../services/attender_service.dart';
import 'add_attender_page.dart';
import 'attender_detail_page.dart';

class AttendersPage extends StatefulWidget {
  const AttendersPage({super.key});

  @override
  State<AttendersPage> createState() => _AttendersPageState();
}

class _AttendersPageState extends State<AttendersPage> {
  final AttenderService _service = AttenderService.instance;

  List<Attender> _attenders = [];
  bool _loading = true;
  String? _error;
  String _searchQuery = '';
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _loadAttenders();
  }

  Future<void> _loadAttenders() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getAllAttenders();
      if (!mounted) return;
      setState(() {
        _attenders = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load attenders: $e';
        _loading = false;
      });
    }
  }

  List<Attender> get _filteredAttenders {
    if (_searchQuery.trim().isEmpty) return _attenders;
    final query = _searchQuery.toLowerCase();
    return _attenders
        .where((a) => a.name.toLowerCase().contains(query))
        .toList();
  }

  Future<void> _addAttender() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddAttenderPage()),
    );
    if (added == true) await _loadAttenders();
  }

  Future<void> _editAttender(Attender attender) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddAttenderPage(existing: attender)),
    );
    if (updated == true) await _loadAttenders();
  }

  Future<void> _openDetail(Attender attender) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AttenderDetailPage(attender: attender)),
    );
    await _loadAttenders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search attender',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : const Text(
                'Attenders',
                style: TextStyle(fontWeight: FontWeight.bold),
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
        onPressed: _addAttender,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAttenders,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Attenders',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_attenders.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Attender List',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _filteredAttenders.isEmpty
                          ? const Center(child: Text('No attender found'))
                          : ListView.builder(
                              itemCount: _filteredAttenders.length,
                              itemBuilder: (context, index) {
                                final attender = _filteredAttenders[index];
                                return _AttenderCard(
                                  attender: attender,
                                  onTap: () => _openDetail(attender),
                                  onEdit: () => _editAttender(attender),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _AttenderCard extends StatelessWidget {
  const _AttenderCard({
    required this.attender,
    required this.onTap,
    required this.onEdit,
  });

  final Attender attender;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final percentage = attender.collectionPercentage;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: AppColors.primary.withOpacity(0.15),
                      child: Icon(Icons.person, color: AppColors.primary),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        attender.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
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
                const SizedBox(height: 15),
                Text('Students: ${attender.totalStudents}'),
                const SizedBox(height: 6),
                Text(
                  'Collection: ₹${formatIndianCurrency(attender.totalCollection)}',
                ),
                const SizedBox(height: 6),
                Text(
                  'Due: ₹${formatIndianCurrency(attender.totalDue)}',
                  style: TextStyle(color: AppColors.error),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (percentage / 100).clamp(0.0, 1.0),
                    minHeight: 6,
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
                const SizedBox(height: 5),
                Text(
                  '${percentage.toStringAsFixed(1)}% Collected',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
