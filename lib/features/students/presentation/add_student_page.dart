import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/student_model.dart';
import '../services/student_service.dart';

class AddStudentPage extends StatefulWidget {
  const AddStudentPage({
    super.key,
    required this.fixedClassName,
    this.existing,
  });

  /// The class this student is being added to — pre-filled and
  /// locked, since students are always added from within a class page.
  final String fixedClassName;

  /// When editing an existing student, this is passed in and the
  /// form pre-fills with their current details.
  final Student? existing;

  @override
  State<AddStudentPage> createState() => _AddStudentPageState();
}

class _AddStudentPageState extends State<AddStudentPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _fatherController = TextEditingController();
  final _motherController = TextEditingController();
  final _rollController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _aadhaarController = TextEditingController();
  final _admissionNumberController = TextEditingController();

  DateTime? _dob;
  DateTime _admissionDate = DateTime.now();
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _fatherController.text = existing.fatherName;
      _motherController.text = existing.motherName;
      _rollController.text = existing.roll;
      _mobileController.text = existing.mobile;
      _addressController.text = existing.address;
      _aadhaarController.text = existing.aadhaarNumber;
      _admissionNumberController.text = existing.admissionNumber;
      _dob = existing.dob;
      _admissionDate = existing.admissionDate ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherController.dispose();
    _motherController.dispose();
    _rollController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _aadhaarController.dispose();
    _admissionNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(DateTime.now().year - 12),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _pickAdmissionDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _admissionDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _admissionDate = picked);
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final student = Student(
        id: widget.existing?.id ?? '',
        name: _nameController.text.trim(),
        className: widget.fixedClassName,
        roll: _rollController.text.trim(),
        fatherName: _fatherController.text.trim(),
        motherName: _motherController.text.trim(),
        mobile: _mobileController.text.trim(),
        address: _addressController.text.trim(),
        dob: _dob,
        aadhaarNumber: _aadhaarController.text.trim(),
        admissionNumber: _admissionNumberController.text.trim(),
        admissionDate: _admissionDate,
      );

      if (_isEditing) {
        await StudentService.instance.updateStudent(
          widget.existing!.id,
          student,
        );
      } else {
        await StudentService.instance.addStudent(student);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save student: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: Text(
          _isEditing
              ? 'Edit Student'
              : 'Add Student — ${widget.fixedClassName}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _field(
                controller: _nameController,
                label: 'Student Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _fatherController,
                label: 'Father Name',
                icon: Icons.man,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _motherController,
                label: 'Mother Name',
                icon: Icons.woman,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _rollController,
                label: 'Roll Number',
                icon: Icons.confirmation_number,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _admissionNumberController,
                label: 'Admission Number',
                icon: Icons.badge_outlined,
              ),
              const SizedBox(height: 15),

              _dateTile(
                label: 'Date of Birth',
                value: _dob,
                onTap: _pickDob,
                icon: Icons.cake_outlined,
                required: false,
              ),
              const SizedBox(height: 15),

              _dateTile(
                label: 'Admission Date',
                value: _admissionDate,
                onTap: _pickAdmissionDate,
                icon: Icons.event_available,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _aadhaarController,
                label: 'Aadhaar Number',
                icon: Icons.credit_card,
                keyboard: TextInputType.number,
                required: false,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _mobileController,
                label: 'Mobile Number',
                icon: Icons.phone,
                keyboard: TextInputType.phone,
                required: false,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _addressController,
                label: 'Address',
                icon: Icons.location_on,
                maxLines: 3,
                required: false,
              ),
              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _saveStudent,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Update Student' : 'Save Student',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty)) {
          return 'Please enter $label';
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _dateTile({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    required IconData icon,
    bool required = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value == null
                    ? (required ? '$label *' : label)
                    : '$label: ${value.day}/${value.month}/${value.year}',
                style: TextStyle(
                  color: value == null ? AppColors.textSecondary : null,
                ),
              ),
            ),
            const Icon(Icons.calendar_month, size: 18),
          ],
        ),
      ),
    );
  }
}
