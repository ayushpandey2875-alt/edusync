import 'package:flutter/foundation.dart';
import 'data/session_model.dart';
import 'services/session_service.dart';

/// Holds the currently selected academic session for the whole app.
/// Every session-scoped query (Students, Fees, Attendance, Attenders)
/// should read `SessionContext.instance.currentSessionId` to filter by.
class SessionContext extends ChangeNotifier {
  SessionContext._();
  static final SessionContext instance = SessionContext._();

  AcademicSession? _current;
  List<AcademicSession> _all = [];

  AcademicSession? get current => _current;
  List<AcademicSession> get all => _all;
  String? get currentSessionId => _current?.id;

  Future<void> load() async {
    _all = await SessionService.instance.getAllSessions();
    try {
      _current = await SessionService.instance.getActiveSession();
    } catch (_) {
      _current = _all.isNotEmpty ? _all.first : null;
    }
    notifyListeners();
  }

  /// Switches the app to view a different session's data. Does not
  /// change which session is "active" in the database — that's a
  /// separate admin action — this just changes what the UI displays.
  void selectSession(AcademicSession session) {
    _current = session;
    notifyListeners();
  }
}
