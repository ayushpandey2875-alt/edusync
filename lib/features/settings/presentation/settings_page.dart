import 'package:flutter/material.dart';
import '../../../core/constants/school_info.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../services/settings_service.dart';
import 'change_password_flow_page.dart';
import 'module_password_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _loading = true;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  Future<void> _checkAccess() async {
    try {
      final profile = await AuthService.instance.getCurrentUserProfile();
      if (!mounted) return;
      setState(() {
        _isAdmin = profile?.isAdmin ?? false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAdmin = false;
        _loading = false;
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
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _isAdmin
          ? _buildSettingsList(context)
          : _buildAccessDenied(),
    );
  }

  Widget _buildAccessDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            const Text(
              'Admin Access Only',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Only the school administrator can access Settings.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 8),
        _SectionHeader('Account'),
        _SettingsTile(
          icon: Icons.password,
          title: 'Change Login Password',
          subtitle: 'Requires email verification',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordFlowPage()),
            );
          },
        ),

        const SizedBox(height: 20),
        _SectionHeader('Module Security'),
        _SettingsTile(
          icon: Icons.people_outline,
          title: 'Attenders Module Password',
          subtitle: 'Change the PIN required to open Attenders',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ModulePasswordPage(
                  title: 'Attenders Module',
                  settingKey: 'attenders_password',
                ),
              ),
            );
          },
        ),
        _SettingsTile(
          icon: Icons.badge_outlined,
          title: 'Staff Module Password',
          subtitle: 'Change the PIN required to open Staff',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ModulePasswordPage(
                  title: 'Staff Module',
                  settingKey: 'staff_password',
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 20),
        _SectionHeader('About'),
        _SettingsTile(
          icon: Icons.school_outlined,
          title: SchoolInfo.name,
          subtitle: 'College Code: ${SchoolInfo.collegeCode}',
          onTap: null,
        ),
        _SettingsTile(
          icon: Icons.email_outlined,
          title: SchoolInfo.email,
          onTap: null,
        ),
        _SettingsTile(
          icon: Icons.language,
          title: SchoolInfo.website,
          onTap: null,
        ),
        _SettingsTile(
          icon: Icons.phone_outlined,
          title: '${SchoolInfo.phone1} / ${SchoolInfo.phone2}',
          onTap: null,
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.card,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.12),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle != null ? Text(subtitle!) : null,
        trailing: onTap != null
            ? Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: AppColors.textSecondary,
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}
