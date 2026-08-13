import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_service.dart';

/// Three-step flow: send OTP → verify OTP → set new password.
/// This gates password changes behind proof of email access, instead
/// of letting anyone with an unlocked phone change the login password
/// directly.
class ChangePasswordFlowPage extends StatefulWidget {
  const ChangePasswordFlowPage({super.key});

  @override
  State<ChangePasswordFlowPage> createState() => _ChangePasswordFlowPageState();
}

enum _Step { requestOtp, verifyOtp, setPassword }

class _ChangePasswordFlowPageState extends State<ChangePasswordFlowPage> {
  _Step _step = _Step.requestOtp;
  bool _busy = false;
  String? _error;

  final _otpController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();

  String get _adminEmail => AuthService.instance.currentUserEmail ?? '';

  @override
  void dispose() {
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthService.instance.sendPasswordResetOtp(_adminEmail);
      if (!mounted) return;
      setState(() {
        _step = _Step.verifyOtp;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not send code: $e';
        _busy = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Please enter the code');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthService.instance.verifyOtp(email: _adminEmail, otp: code);
      if (!mounted) return;
      setState(() {
        _step = _Step.setPassword;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid or expired code. Try again.';
        _busy = false;
      });
    }
  }

  Future<void> _setNewPassword() async {
    final newPassword = _newPasswordController.text.trim();
    final confirm = _confirmController.text.trim();

    if (newPassword.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters');
      return;
    }
    if (newPassword != confirm) {
      setState(() => _error = 'Passwords do not match');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthService.instance.changePassword(newPassword);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not update password: $e';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        title: const Text(
          'Change Password',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _buildStepContent(),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case _Step.requestOtp:
        return _RequestOtpStep(
          email: _adminEmail,
          busy: _busy,
          error: _error,
          onSend: _sendOtp,
        );
      case _Step.verifyOtp:
        return _VerifyOtpStep(
          email: _adminEmail,
          controller: _otpController,
          busy: _busy,
          error: _error,
          onVerify: _verifyOtp,
          onResend: _sendOtp,
        );
      case _Step.setPassword:
        return _SetPasswordStep(
          newPasswordController: _newPasswordController,
          confirmController: _confirmController,
          busy: _busy,
          error: _error,
          onSubmit: _setNewPassword,
        );
    }
  }
}

class _RequestOtpStep extends StatelessWidget {
  const _RequestOtpStep({
    required this.email,
    required this.busy,
    required this.error,
    required this.onSend,
  });

  final String email;
  final bool busy;
  final String? error;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.mark_email_read_outlined,
          size: 64,
          color: AppColors.primary,
        ),
        const SizedBox(height: 20),
        const Text(
          'Verify Your Identity',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'A 6-digit verification code will be sent to:\n$email',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: TextStyle(color: AppColors.error)),
        ],
        const SizedBox(height: 24),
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
            onPressed: busy ? null : onSend,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Send Verification Code',
                    style: TextStyle(color: Colors.white),
                  ),
          ),
        ),
      ],
    );
  }
}

class _VerifyOtpStep extends StatelessWidget {
  const _VerifyOtpStep({
    required this.email,
    required this.controller,
    required this.busy,
    required this.error,
    required this.onVerify,
    required this.onResend,
  });

  final String email;
  final TextEditingController controller;
  final bool busy;
  final String? error;
  final VoidCallback onVerify;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.pin_outlined, size: 64, color: AppColors.primary),
        const SizedBox(height: 20),
        const Text(
          'Enter Verification Code',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Code sent to $email',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),

        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, letterSpacing: 6),
          decoration: InputDecoration(
            hintText: '000000',
            errorText: error,
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),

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
            onPressed: busy ? null : onVerify,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Verify Code',
                    style: TextStyle(color: Colors.white),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: busy ? null : onResend,
          child: const Text('Resend Code'),
        ),
      ],
    );
  }
}

class _SetPasswordStep extends StatelessWidget {
  const _SetPasswordStep({
    required this.newPasswordController,
    required this.confirmController,
    required this.busy,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController newPasswordController;
  final TextEditingController confirmController;
  final bool busy;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_reset, size: 64, color: AppColors.primary),
        const SizedBox(height: 20),
        const Text(
          'Set New Password',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),

        TextField(
          controller: newPasswordController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'New Password (min 6 characters)',
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: confirmController,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Confirm New Password',
            errorText: error,
            filled: true,
            fillColor: AppColors.card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 20),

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
            onPressed: busy ? null : onSubmit,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Update Password',
                    style: TextStyle(color: Colors.white),
                  ),
          ),
        ),
      ],
    );
  }
}
