import 'package:flutter/material.dart';
import '../../attendance/presentation/attendance_page.dart';
import '../../attenders/presentation/attender_lock_page.dart';
import '../../attenders/presentation/attenders_page.dart';
import '../../fees/presentation/fee_classes_list_page.dart';
import '../../home/presentation/home_page.dart';
import '../../sessions/presentation/select_session_page.dart';
import '../../sessions/session_context.dart';
import '../../staff/presentation/staff_lock_page.dart';
import '../../staff/presentation/staff_page.dart';
import '../../students/presentation/classes_list_page.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  bool _attendersUnlocked = false;
  bool _staffUnlocked = false;

  final _attendanceKey = GlobalKey<AttendancePageState>();
  final _classesListKey = GlobalKey<ClassesListPageState>();
  final _feeClassesKey = GlobalKey<FeeClassesListPageState>();

  static const int _attendanceTabIndex = 2;
  static const int _studentsTabIndex = 1;
  static const int _feesTabIndex = 4;

  void _onDestinationSelected(int index) {
    setState(() => _currentIndex = index);

    if (index == _attendanceTabIndex) {
      _attendanceKey.currentState?.reload();
    } else if (index == _studentsTabIndex) {
      _classesListKey.currentState?.reload();
    } else if (index == _feesTabIndex) {
      _feeClassesKey.currentState?.reload();
    }
  }

  Future<void> _switchSession() async {
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SelectSessionPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSession = SessionContext.instance.current;

    final pages = [
      const HomePage(),
      ClassesListPage(key: _classesListKey),
      AttendancePage(key: _attendanceKey),
      _attendersUnlocked
          ? const AttendersPage()
          : AttenderLockPage(
              onUnlocked: () => setState(() => _attendersUnlocked = true),
            ),
      FeeClassesListPage(key: _feeClassesKey),
      _staffUnlocked
          ? const StaffPage()
          : StaffLockPage(
              onUnlocked: () => setState(() => _staffUnlocked = true),
            ),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (currentSession != null)
            SafeArea(
              bottom: false,
              child: InkWell(
                onTap: _switchSession,
                child: Container(
                  width: double.infinity,
                  color: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_month,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Session: ${currentSession.label}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.unfold_more,
                        color: Colors.white70,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _currentIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onDestinationSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Attenders',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_rupee_outlined),
            selectedIcon: Icon(Icons.currency_rupee),
            label: 'Fees',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge),
            label: 'Staff',
          ),
        ],
      ),
    );
  }
}
