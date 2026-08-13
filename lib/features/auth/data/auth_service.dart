import 'package:supabase_flutter/supabase_flutter.dart';

/// Handles login, logout, OTP-based password reset, and fetching the
/// current user's role (admin/staff/student) from the app_users table.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  bool get isLoggedIn => _client.auth.currentUser != null;

  String? get currentUserEmail => _client.auth.currentUser?.email;

  Future<AppUserProfile?> getCurrentUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('app_users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) return null;

    return AppUserProfile(
      id: row['id'] as String,
      email: row['email'] as String,
      fullName: row['full_name'] as String,
      role: row['role'] as String,
    );
  }

  /// Sends a 6-digit verification code to [email]. Used before allowing
  /// a password change, so the request is proven to come from someone
  /// with access to the admin's actual inbox.
  Future<void> sendPasswordResetOtp(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  /// Verifies the OTP code sent to [email]. On success, the user is
  /// re-authenticated, which is required before updateUser() will
  /// accept a new password.
  Future<void> verifyOtp({required String email, required String otp}) async {
    await _client.auth.verifyOTP(type: OtpType.email, email: email, token: otp);
  }

  Future<void> changePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }
}

class AppUserProfile {
  const AppUserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  final String id;
  final String email;
  final String fullName;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'staff';
  bool get isStudent => role == 'student';
}
