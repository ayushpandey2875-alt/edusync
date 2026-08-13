import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../services/attender_lock_service.dart';

/// Shown before the Attenders module unlocks. Requires a separate
/// module-level password on top of the regular app login.
class AttenderLockPage extends StatefulWidget {
  const AttenderLockPage({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<AttenderLockPage> createState() => _AttenderLockPageState();
}

class _AttenderLockPageState extends State<AttenderLockPage> {
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final entered = _passwordController.text.trim();
    if (entered.isEmpty) {
      setState(() => _error = 'Please enter the password');
      return;
    }

    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      final correct = await AttenderLockService.instance.checkPassword(entered);
      if (!mounted) return;

      if (correct) {
        widget.onUnlocked();
      } else {
        setState(() => _error = 'Incorrect password');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not verify password. Try again.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              const Text(
                'Attenders Module Locked',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the module password to continue',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),

              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                keyboardType: TextInputType.number,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: _error,
                  prefixIcon: const Icon(Icons.key),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _checking ? null : _submit,
                  child: _checking
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Unlock',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
