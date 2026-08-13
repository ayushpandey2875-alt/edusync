import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../staff/data/staff_model.dart';
import '../../staff/services/staff_service.dart';
import '../../students/data/student_model.dart';
import '../../students/services/student_service.dart';
import '../data/attendance_model.dart';
import '../data/staff_attendance_model.dart';
import '../services/attendance_service.dart';
import '../services/staff_attendance_service.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => AttendancePageState();
}

class AttendancePageState extends State<AttendancePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final StudentService _studentService = StudentService.instance;
  final AttendanceService _attendanceService = AttendanceService.instance;
  final StaffService _staffService = StaffService.instance;
  final StaffAttendanceService _staffAttendanceService =
      StaffAttendanceService.instance;

  // ---- Students side ----
  List<Student> _allStudents = [];
  List<String> _classNames = [];
  String? _selectedClass;
  DateTime _selectedDate = DateTime.now();
  final Map<String, AttendanceStatus> _studentStatusMap = {};
  bool _loadingStudents = true;
  bool _loadingStudentAttendance = false;
  bool _savingStudents = false;
  String? _studentError;

  // ---- Teachers/Staff side ----
  List<Staff> _allStaff = [];
  DateTime _staffDate = DateTime.now();
  final Map<String, StaffAttendanceStatus> _staffStatusMap = {};
  bool _loadingStaff = true;
  bool _loadingStaffAttendance = false;
  bool _savingStaff = false;
  String? _staffError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadStudents();
    _loadStaff();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Called by MainNavigation whenever this tab becomes active — since
  /// IndexedStack keeps the page alive, initState only runs once.
  Future<void> reload() async {
    await _loadStudents();
    await _loadStaff();
  }

  // =========================================================
  // Students
  // =========================================================

  Future<void> _loadStudents() async {
    setState(() {
      _loadingStudents = true;
      _studentError = null;
    });
    try {
      final students = await _studentService.getAllStudents();
      final classNames = students.map((s) => s.className).toSet().toList()
        ..sort();

      if (!mounted) return;
      setState(() {
        _allStudents = students;
        _classNames = classNames;
        _selectedClass = classNames.contains(_selectedClass)
            ? _selectedClass
            : (classNames.isNotEmpty ? classNames.first : null);
        _loadingStudents = false;
      });

      if (_selectedClass != null) await _loadStudentAttendance();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _studentError = 'Could not load students: $e';
        _loadingStudents = false;
      });
    }
  }

  List<Student> get _studentsInClass =>
      _allStudents.where((s) => s.className == _selectedClass).toList();

  Future<void> _loadStudentAttendance() async {
    if (_selectedClass == null) return;

    setState(() => _loadingStudentAttendance = true);
    try {
      final records = await _attendanceService.getForClassAndDate(
        className: _selectedClass!,
        date: _selectedDate,
      );

      if (!mounted) return;
      setState(() {
        _studentStatusMap.clear();
        for (final student in _studentsInClass) {
          _studentStatusMap[student.id] = AttendanceStatus.present;
        }
        for (final record in records) {
          _studentStatusMap[record.studentId] = record.status;
        }
        _loadingStudentAttendance = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingStudentAttendance = false);
      _showSnack('Could not load attendance: $e');
    }
  }

  Future<void> _pickStudentDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;

    setState(() => _selectedDate = picked);
    await _loadStudentAttendance();
  }

  Future<void> _saveStudentAttendance() async {
    if (_selectedClass == null) return;

    setState(() => _savingStudents = true);
    try {
      final records = _studentsInClass.map((student) {
        return AttendanceRecord(
          studentId: student.id,
          studentName: student.name,
          className: _selectedClass!,
          date: _selectedDate,
          status: _studentStatusMap[student.id] ?? AttendanceStatus.present,
        );
      }).toList();

      await _attendanceService.saveAttendance(records);

      if (!mounted) return;
      _showSnack('Attendance saved successfully');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not save attendance: $e');
    } finally {
      if (mounted) setState(() => _savingStudents = false);
    }
  }

  int get _presentStudentCount => _studentStatusMap.values
      .where((s) => s == AttendanceStatus.present)
      .length;

  // =========================================================
  // Staff / Teachers
  // =========================================================

  Future<void> _loadStaff() async {
    setState(() {
      _loadingStaff = true;
      _staffError = null;
    });
    try {
      final staffList = await _staffService.getAllStaff();
      if (!mounted) return;
      setState(() {
        _allStaff = staffList;
        _loadingStaff = false;
      });
      await _loadStaffAttendance();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _staffError = 'Could not load staff: $e';
        _loadingStaff = false;
      });
    }
  }

  Future<void> _loadStaffAttendance() async {
    setState(() => _loadingStaffAttendance = true);
    try {
      final records = await _staffAttendanceService.getForDate(_staffDate);

      if (!mounted) return;
      setState(() {
        _staffStatusMap.clear();
        for (final staff in _allStaff) {
          _staffStatusMap[staff.id] = StaffAttendanceStatus.present;
        }
        for (final record in records) {
          _staffStatusMap[record.staffId] = record.status;
        }
        _loadingStaffAttendance = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingStaffAttendance = false);
      _showSnack('Could not load staff attendance: $e');
    }
  }

  Future<void> _pickStaffDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _staffDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;

    setState(() => _staffDate = picked);
    await _loadStaffAttendance();
  }

  Future<void> _saveStaffAttendance() async {
    setState(() => _savingStaff = true);
    try {
      final records = _allStaff.map((staff) {
        return StaffAttendanceRecord(
          staffId: staff.id,
          staffName: staff.name,
          date: _staffDate,
          status: _staffStatusMap[staff.id] ?? StaffAttendanceStatus.present,
        );
      }).toList();

      await _staffAttendanceService.saveAttendance(records);

      if (!mounted) return;
      _showSnack('Teacher attendance saved successfully');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not save attendance: $e');
    } finally {
      if (mounted) setState(() => _savingStaff = false);
    }
  }

  int get _presentStaffCount => _staffStatusMap.values
      .where((s) => s == StaffAttendanceStatus.present)
      .length;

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
          'Attendance',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Students'),
            Tab(text: 'Teachers'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildStudentTab(), _buildStaffTab()],
      ),
    );
  }

  Widget _buildStudentTab() {
    if (_loadingStudents)
      return const Center(child: CircularProgressIndicator());
    if (_studentError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(_studentError!),
        ),
      );
    }
    if (_classNames.isEmpty)
      return const Center(child: Text('No students added yet'));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedClass,
                      decoration: InputDecoration(
                        labelText: 'Class',
                        filled: true,
                        fillColor: AppColors.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: _classNames
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (value) async {
                        if (value == null) return;
                        setState(() => _selectedClass = value);
                        await _loadStudentAttendance();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickStudentDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_month, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$_presentStudentCount / ${_studentsInClass.length} Present',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingStudentAttendance
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _studentsInClass.length,
                  itemBuilder: (context, index) {
                    final student = _studentsInClass[index];
                    final status =
                        _studentStatusMap[student.id] ??
                        AttendanceStatus.present;
                    return _StudentAttendanceTile(
                      student: student,
                      status: status,
                      onChanged: (newStatus) {
                        setState(
                          () => _studentStatusMap[student.id] = newStatus,
                        );
                      },
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _savingStudents ? null : _saveStudentAttendance,
              child: _savingStudents
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Save Attendance',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStaffTab() {
    if (_loadingStaff) return const Center(child: CircularProgressIndicator());
    if (_staffError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(_staffError!),
        ),
      );
    }
    if (_allStaff.isEmpty)
      return const Center(child: Text('No staff added yet'));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              InkWell(
                onTap: _pickStaffDate,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${_staffDate.day}/${_staffDate.month}/${_staffDate.year}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$_presentStaffCount / ${_allStaff.length} Present',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingStaffAttendance
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _allStaff.length,
                  itemBuilder: (context, index) {
                    final staff = _allStaff[index];
                    final status =
                        _staffStatusMap[staff.id] ??
                        StaffAttendanceStatus.present;
                    return _StaffAttendanceTile(
                      staff: staff,
                      status: status,
                      onChanged: (newStatus) {
                        setState(() => _staffStatusMap[staff.id] = newStatus);
                      },
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _savingStaff ? null : _saveStaffAttendance,
              child: _savingStaff
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Save Teacher Attendance',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StudentAttendanceTile extends StatelessWidget {
  const _StudentAttendanceTile({
    required this.student,
    required this.status,
    required this.onChanged,
  });

  final Student student;
  final AttendanceStatus status;
  final ValueChanged<AttendanceStatus> onChanged;

  Color _colorFor(AttendanceStatus s) {
    switch (s) {
      case AttendanceStatus.present:
        return AppColors.success;
      case AttendanceStatus.absent:
        return AppColors.error;
      case AttendanceStatus.leave:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Roll: ${student.roll}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ToggleButtons(
            borderRadius: BorderRadius.circular(10),
            constraints: const BoxConstraints(minHeight: 32, minWidth: 46),
            isSelected: AttendanceStatus.values
                .map((s) => s == status)
                .toList(),
            selectedColor: Colors.white,
            fillColor: _colorFor(status),
            onPressed: (index) => onChanged(AttendanceStatus.values[index]),
            children: const [
              Text('P', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('A', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('L', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StaffAttendanceTile extends StatelessWidget {
  const _StaffAttendanceTile({
    required this.staff,
    required this.status,
    required this.onChanged,
  });

  final Staff staff;
  final StaffAttendanceStatus status;
  final ValueChanged<StaffAttendanceStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    final isPresent = status == StaffAttendanceStatus.present;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  staff.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  staff.role,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ToggleButtons(
            borderRadius: BorderRadius.circular(10),
            constraints: const BoxConstraints(minHeight: 32, minWidth: 60),
            isSelected: [isPresent, !isPresent],
            selectedColor: Colors.white,
            fillColor: isPresent ? AppColors.success : AppColors.error,
            onPressed: (index) => onChanged(
              index == 0
                  ? StaffAttendanceStatus.present
                  : StaffAttendanceStatus.absent,
            ),
            children: const [
              Text('P', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('A', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
