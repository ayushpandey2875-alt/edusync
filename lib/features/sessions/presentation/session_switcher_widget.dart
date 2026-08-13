import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/session_model.dart';
import '../services/session_service.dart';
import '../session_context.dart';

/// A compact session picker shown in the AppBar (e.g. "2026-27 ▾").
/// Tapping it opens a bottom sheet to switch sessions or create a new one.
class SessionSwitcherWidget extends StatefulWidget {
  const SessionSwitcherWidget({super.key, this.onSessionChanged});

  /// Called after the user switches sessions, so the parent page can
  /// reload its data for the newly selected session.
  final VoidCallback? onSessionChanged;

  @override
  State<SessionSwitcherWidget> createState() => _SessionSwitcherWidgetState();
}

class _SessionSwitcherWidgetState extends State<SessionSwitcherWidget> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SessionContext.instance,
      builder: (context, _) {
        final current = SessionContext.instance.current;

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _openSwitcher,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.event_note, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  current?.label ?? 'No Session',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSwitcher() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _SessionSwitcherSheet(onChanged: widget.onSessionChanged),
    );
  }
}

class _SessionSwitcherSheet extends StatefulWidget {
  const _SessionSwitcherSheet({this.onChanged});

  final VoidCallback? onChanged;

  @override
  State<_SessionSwitcherSheet> createState() => _SessionSwitcherSheetState();
}

class _SessionSwitcherSheetState extends State<_SessionSwitcherSheet> {
  bool _creatingNew = false;
  final _labelController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _selectSession(session) async {
    SessionContext.instance.selectSession(session);
    if (!mounted) return;
    Navigator.pop(context);
    widget.onChanged?.call();
  }

  Future<void> _createNewSession() async {
    final label = _labelController.text.trim();
    if (label.isEmpty) return;

    // Parse "2027-28" style label into start/end dates (April–March
    // academic year), matching the Indian school calendar convention.
    final parts = label.split('-');
    if (parts.length != 2) {
      _showSnack('Use format like 2027-28');
      return;
    }
    final startYear = int.tryParse(parts[0]);
    if (startYear == null) {
      _showSnack('Use format like 2027-28');
      return;
    }

    setState(() => _saving = true);
    try {
      await SessionService.instance.createSession(
        label: label,
        startDate: DateTime(startYear, 4, 1),
        endDate: DateTime(startYear + 1, 3, 31),
      );
      await SessionContext.instance.load();
      if (!mounted) return;
      Navigator.pop(context);
      widget.onChanged?.call();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not create session: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final sessions = SessionContext.instance.all;
    final currentId = SessionContext.instance.currentSessionId;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Academic Session',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Switch to view a different year\'s data, or create a new session.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),

            ...sessions.map((session) {
              final isSelected = session.id == currentId;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withOpacity(0.1)
                      : AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: isSelected
                      ? Border.all(color: AppColors.primary)
                      : null,
                ),
                child: ListTile(
                  title: Text(
                    session.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${session.startDate.day}/${session.startDate.month}/${session.startDate.year} - '
                    '${session.endDate.day}/${session.endDate.month}/${session.endDate.year}',
                  ),
                  trailing: session.isActive
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Active',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                            ),
                          ),
                        )
                      : (isSelected
                            ? Icon(Icons.check_circle, color: AppColors.primary)
                            : null),
                  onTap: () => _selectSession(session),
                ),
              );
            }),

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),

            if (!_creatingNew)
              OutlinedButton.icon(
                onPressed: () => setState(() => _creatingNew = true),
                icon: const Icon(Icons.add),
                label: const Text('Create New Session'),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _labelController,
                    decoration: const InputDecoration(
                      labelText: 'Session Label (e.g. 2027-28)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      onPressed: _saving ? null : _createNewSession,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Create Session',
                              style: TextStyle(color: Colors.white),
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
