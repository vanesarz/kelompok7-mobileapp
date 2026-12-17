import 'package:flutter/foundation.dart';
import 'package:campus_report/data/services/campus_api.dart';

class AuthStore extends ChangeNotifier {
  AuthStore(this.api);
  final CampusApi api;
  Session? _session;
  Session? get session => _session;
  String? notice;
  bool _disposed = false;

  Future<void> signIn(String email, String password) async {
    final result = await api.login(email, password);
    if (_disposed) return;
    _session = result;
    notice = null;
    notifyListeners();
  }

  void expire(Session previous) {
    if (_disposed || _session != previous) return;
    _session = null;
    notice = 'Sesi berakhir. Silakan masuk kembali.';
    notifyListeners();
  }

  Future<void> signOut() async {
    final current = _session;
    if (current == null) return;
    _session = null;
    notice = null;
    notifyListeners();
    try {
      await api.logout(current.token);
    } on CampusException catch (error) {
      if (!_disposed && _session == null && error.statusCode != 401) {
        notice =
            'Kamu sudah keluar di perangkat ini. Server belum mengonfirmasi.';
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
