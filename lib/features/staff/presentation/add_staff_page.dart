import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/staff_model.dart';
import '../services/staff_service.dart';

/// Form to add a new staff member, or edit an existing one when
/// [existing] is passed in.
class AddStaffPage extends StatefulWidget {
  const AddStaffPage({super.key, this.existing});

  final Staff? existing;

  @override
  State<AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends State<AddStaffPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  final _salaryController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();

  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _roleController.text = existing.role;
      _salaryController.text = existing.monthlySalary.toStringAsFixed(0);
      _mobileController.text = existing.mobile;
      _emailController.text = existing.email;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _salaryController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final staff = Staff(
        id: widget.existing?.id ?? '',
        name: _nameController.text.trim(),
        role: _roleController.text.trim(),
        monthlySalary: double.parse(_salaryController.text.trim()),
        mobile: _mobileController.text.trim(),
        email: _emailController.text.trim(),
      );

      if (_isEditing) {
        await StaffService.instance.updateStaff(widget.existing!.id, staff);
      } else {
        await StaffService.instance.addStaff(staff);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save staff: $e')));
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
          _isEditing ? 'Edit Staff' : 'Add Staff',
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
                label: 'Staff Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _roleController,
                label: 'Role (e.g. Teacher, Attender)',
                icon: Icons.work_outline,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _salaryController,
                label: 'Monthly Salary',
                icon: Icons.currency_rupee,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Enter monthly salary';
                  if (double.tryParse(value) == null) return 'Invalid amount';
                  return null;
                },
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
                controller: _emailController,
                label: 'Email (for login)',
                icon: Icons.email_outlined,
                keyboard: TextInputType.emailAddress,
                required: false,
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _save,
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
                          _isEditing ? 'Update Staff' : 'Save Staff',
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
    bool required = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator:
          validator ??
          (value) {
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
}
