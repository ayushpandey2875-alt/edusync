import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/attender_model.dart';
import '../services/attender_service.dart';

/// Form to add a new attender, or edit an existing one when
/// [existing] is passed in.
class AddAttenderPage extends StatefulWidget {
  const AddAttenderPage({super.key, this.existing});

  final Attender? existing;

  @override
  State<AddAttenderPage> createState() => _AddAttenderPageState();
}

class _AddAttenderPageState extends State<AddAttenderPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _totalStudentsController = TextEditingController();
  final _totalCollectionController = TextEditingController();
  final _totalDueController = TextEditingController();

  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _totalStudentsController.text = existing.totalStudents.toString();
      _totalCollectionController.text = existing.totalCollection
          .toStringAsFixed(0);
      _totalDueController.text = existing.totalDue.toStringAsFixed(0);
    } else {
      _totalStudentsController.text = '0';
      _totalCollectionController.text = '0';
      _totalDueController.text = '0';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _totalStudentsController.dispose();
    _totalCollectionController.dispose();
    _totalDueController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final attender = Attender(
        id: widget.existing?.id ?? '',
        name: _nameController.text.trim(),
        totalStudents: int.tryParse(_totalStudentsController.text.trim()) ?? 0,
        totalCollection:
            double.tryParse(_totalCollectionController.text.trim()) ?? 0,
        totalDue: double.tryParse(_totalDueController.text.trim()) ?? 0,
      );

      if (_isEditing) {
        await AttenderService.instance.updateAttender(
          widget.existing!.id,
          attender,
        );
      } else {
        await AttenderService.instance.addAttender(attender);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save attender: $e')));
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
          _isEditing ? 'Edit Attender' : 'Add Attender',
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
                label: 'Attender Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _totalStudentsController,
                label: 'Total Students',
                icon: Icons.people,
                keyboard: TextInputType.number,
              ),
              const SizedBox(height: 15),

              _field(
                controller: _totalCollectionController,
                label: 'Total Collection',
                icon: Icons.currency_rupee,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 15),

              _field(
                controller: _totalDueController,
                label: 'Total Due',
                icon: Icons.pending_actions,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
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
                          _isEditing ? 'Update Attender' : 'Save Attender',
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
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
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
