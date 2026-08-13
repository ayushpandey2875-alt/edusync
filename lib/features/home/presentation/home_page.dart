import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/school_info.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/login_page.dart';
import '../../attendance/services/attendance_service.dart';
import '../../fees/presentation/excel_export_page.dart';
import '../../fees/presentation/todays_collection_page.dart';
import '../../fees/services/student_fee_item_service.dart';
import '../../settings/presentation/change_password_flow_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../settings/services/settings_service.dart';
import '../../staff/services/staff_service.dart';
import '../../students/services/student_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _noticeKey = 'latest_notice';
  static const _defaultNotice = 'Welcome to SHNRGIC School Management System.';

  bool _loading = true;

  int _totalStudents = 0;
  int _totalStaff = 0;
  double _feeCollectionPercent = 0;
  double _todaysAttendancePercent = 0;

  String _notice = _defaultNotice;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _loading = true);
    try {
      final students = await StudentService.instance.getAllStudents();
      final staff = await StaffService.instance.getAllStaff();

      // Fee collection % across every class this session.
      final classNames = students.map((s) => s.className).toSet().toList();
      double totalFee = 0;
      double totalPaid = 0;
      for (final className in classNames) {
        final items = await StudentFeeItemService.instance.getItemsForClass(
          className,
        );
        totalFee += items.fold<double>(0, (sum, i) => sum + i.totalAmount);
        totalPaid += items.fold<double>(0, (sum, i) => sum + i.paidAmount);
      }
      final feePercent = totalFee > 0 ? (totalPaid / totalFee * 100) : 0.0;

      // Today's attendance % across all classes marked so far today.
      double attendancePercent = 0;
      if (classNames.isNotEmpty) {
        int totalMarked = 0;
        int totalPresent = 0;
        for (final className in classNames) {
          final records = await AttendanceService.instance.getForClassAndDate(
            className: className,
            date: DateTime.now(),
          );
          totalMarked += records.length;
          totalPresent += records
              .where((r) => r.status.name == 'present')
              .length;
        }
        attendancePercent = totalMarked > 0
            ? (totalPresent / totalMarked * 100)
            : 0;
      }

      final noticeValue = await SettingsService.instance.getValue(_noticeKey);

      final profile = await AuthService.instance.getCurrentUserProfile();

      if (!mounted) return;
      setState(() {
        _totalStudents = students.length;
        _totalStaff = staff.length;
        _feeCollectionPercent = feePercent;
        _todaysAttendancePercent = attendancePercent;
        _notice = noticeValue ?? _defaultNotice;
        _isAdmin = profile?.isAdmin ?? false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AuthService.instance.signOut();

    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  void _openTodaysCollection() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TodaysCollectionPage()),
    );
  }

  void _openChangePassword() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChangePasswordFlowPage()),
    );
  }

  void _openExcelExport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExcelExportPage()),
    );
  }

  Future<void> _editNotice() async {
    final controller = TextEditingController(text: _notice);

    final updated = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Notice'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'e.g. School will remain closed on 15th August',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (updated == null || updated.isEmpty) return;

    try {
      await SettingsService.instance.setValue(_noticeKey, updated);
      if (!mounted) return;
      setState(() => _notice = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update notice: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'SHNRGIC',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _openChangePassword,
            icon: const Icon(Icons.password),
            tooltip: 'Change Password',
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _WelcomeCard(textTheme: textTheme),
                    const SizedBox(height: 24),

                    Text('Overview', style: textTheme.titleLarge),
                    const SizedBox(height: 12),

                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.3,
                      children: [
                        _DashboardCard(
                          icon: Icons.people,
                          title: 'Students',
                          value: '$_totalStudents',
                        ),
                        _DashboardCard(
                          icon: Icons.person,
                          title: 'Staff',
                          value: '$_totalStaff',
                        ),
                        _DashboardCard(
                          icon: Icons.calendar_month,
                          title: "Today's Attendance",
                          value: _totalStudents == 0
                              ? '—'
                              : '${_todaysAttendancePercent.toStringAsFixed(0)}%',
                        ),
                        _DashboardCard(
                          icon: Icons.currency_rupee,
                          title: 'Fee Collection',
                          value: _totalStudents == 0
                              ? '—'
                              : '${_feeCollectionPercent.toStringAsFixed(0)}%',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    InkWell(
                      onTap: _openTodaysCollection,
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
                              backgroundColor: AppColors.primary.withOpacity(
                                0.15,
                              ),
                              child: Icon(
                                Icons.receipt_long,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Today's Collection",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'View fee payments received today, or browse by date',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 14),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    InkWell(
                      onTap: _openExcelExport,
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
                              backgroundColor: AppColors.primary.withOpacity(
                                0.15,
                              ),
                              child: Icon(
                                Icons.table_chart,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Excel Export',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Export class fee reports or payments by date',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 14),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Latest Notice', style: textTheme.titleLarge),
                        if (_isAdmin)
                          IconButton(
                            onPressed: _editNotice,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            tooltip: 'Edit Notice',
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    _NoticeCard(message: _notice),
                  ],
                ),
              ),
            ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  SchoolInfo.logoAssetPath,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  SchoolInfo.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Welcome Back 👋',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Admin',
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manage your school easily',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: AppColors.primary),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(title, style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
