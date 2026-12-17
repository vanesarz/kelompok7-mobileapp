import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/data/services/campus_api.dart';
import 'package:campus_report/data/services/report_notifications.dart';
import 'package:campus_report/state/auth_store.dart';

class ReportStore extends ChangeNotifier {
  ReportStore(this._auth, this._session);

  final AuthStore _auth;
  final Session _session;
  final _reports = <String, Report>{};
  bool _disposed = false;
  int _revision = 0;
  bool loading = false;
  String? error;

  List<Report> get reports =>
      _reports.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  Report? find(String id) => _reports[id];

  bool canEdit(Report report) =>
      _session.user.role == DemoRole.student &&
      _session.user.id == report.ownerId;
  bool canAdvance(Report report) =>
      _session.user.role == DemoRole.staff && report.status.next != null;

  Future<void> refresh() async {
    if (_disposed) return;
    final revision = ++_revision;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final fetched = await _auth.api.reports(_session.token);
      if (_disposed || revision != _revision) return;
      _reports
        ..clear()
        ..addEntries(fetched.map((report) => MapEntry(report.id, report)));
    } on CampusException catch (failure) {
      if (_disposed || revision != _revision) return;
      if (failure.statusCode == 401) _auth.expire(_session);
      error = failure.message;
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<Report?> submit({
    String? id,
    int? version,
    required String title,
    required String location,
    required String description,
    required ReportCategory category,
    required String requestId,
  }) async {
    if (_session.user.role != DemoRole.student) return null;
    final existing = id == null ? null : find(id);
    if (id != null && (existing == null || !canEdit(existing))) return null;
    final report = await _mutate(
      () => _auth.api.save(
        _session.token,
        {
          'title': title.trim(),
          'location': location.trim(),
          'description': description.trim(),
          'category': category.name,
          if (id != null) 'version': version,
        },
        id: id,
        requestId: requestId,
      ),
    );
    _accept(report, notify: id == null);
    return report;
  }

  Future<bool> delete(String id, {required int version}) async {
    final report = find(id);
    if (report == null || !canEdit(report)) return false;
    await _mutate(() => _auth.api.delete(_session.token, id, version));
    if (_disposed) return false;
    _reports.remove(id);
    _changed();
    return true;
  }

  Future<bool> advance(String id, {required int version}) async {
    final report = find(id);
    if (report == null || !canAdvance(report)) return false;
    final updated = await _mutate(
      () => _auth.api.advance(_session.token, id, version),
    );
    _accept(updated, notify: true);
    return true;
  }

  Future<T> _mutate<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on CampusException catch (failure) {
      if (failure.statusCode == 401) _auth.expire(_session);
      if (failure.statusCode == 404 || failure.statusCode == 409) {
        await refresh();
      }
      rethrow;
    }
  }

  void _accept(Report report, {required bool notify}) {
    if (_disposed) return;
    final previous = _reports[report.id];
    if (previous != null && report.version < previous.version) return;
    _reports[report.id] = report;
    _changed();
    if (notify) unawaited(ReportNotifications.show(report));
  }

  void _changed() {
    // A list response started before this write may contain older data.
    if (loading || error != null) {
      unawaited(refresh());
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
