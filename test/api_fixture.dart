import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

typedef _Json = Map<String, dynamic>;

_Json _event(String status, int hours) => {
  'status': status,
  'at': DateTime.now()
      .toUtc()
      .subtract(Duration(hours: hours))
      .toIso8601String(),
};

_Json _report(
  String id,
  String title,
  String location,
  String category,
  List<_Json> history,
) => {
  'id': id,
  'version': 1,
  'ownerId': id == 'CR-003' ? 'guest' : 'student-demo',
  'reporterName': id == 'CR-003' ? 'Aldi Saputra' : 'Nadia Putri',
  'title': title,
  'location': location,
  'category': category,
  'history': history,
  'description': 'Lampu indikator mati meski kabel daya sudah terpasang.',
};

http.Client testClient({List<int> listFailures = const []}) {
  final failures = [...listFailures];
  final reports = [
    _report(
      'CR-001',
      'Proyektor tidak menyala',
      'Gedung A · Ruang 302',
      'electronics',
      [_event('pending', 2)],
    ),
    _report(
      'CR-002',
      'Keran wastafel bocor',
      'Gedung B · Lantai 1',
      'sanitation',
      [_event('pending', 24), _event('inProgress', 4)],
    ),
    _report(
      'CR-003',
      'Kaki kursi baca longgar',
      'Perpustakaan · Lantai 2',
      'furniture',
      [_event('pending', 72), _event('inProgress', 48), _event('resolved', 19)],
    ),
  ];
  http.Response response(_Json body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);
  return MockClient((request) async {
    final path = request.url.path;
    final body = request.bodyBytes.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(utf8.decode(request.bodyBytes)) as _Json;
    if (path == '/api/login') {
      if (body['password'] != 'campus123') {
        return response({'error': 'Email atau kata sandi tidak cocok.'}, 401);
      }
      final staff = body['email'] == 'petugas@demo.campus';
      return response({
        'token': 'test',
        'user': {
          'id': staff ? 'staff-demo' : 'student-demo',
          'name': staff ? 'Raka Pratama' : 'Nadia Putri',
          'role': staff ? 'staff' : 'student',
          'email': body['email'],
        },
      });
    }
    if (request.headers['Authorization'] != 'Bearer test') {
      return response({'error': 'Sesi berakhir.'}, 401);
    }
    if (path == '/api/logout') return http.Response('', 204);
    if (request.method == 'GET') {
      if (failures.isNotEmpty) {
        return response({'error': 'Coba lagi.'}, failures.removeAt(0));
      }
      return response({'reports': reports});
    }
    if (path == '/api/reports' && request.method == 'POST') {
      final created = _report('CR-004', '', '', '', [_event('pending', 0)])
        ..addAll(body);
      reports.add(created);
      return response({'report': created}, 201);
    }
    final report = reports.singleWhere(
      (entry) => entry['id'] == request.url.pathSegments[2],
    );
    if (request.method == 'DELETE') {
      reports.remove(report);
      return http.Response('', 204);
    }
    if (path.endsWith('/advance')) {
      final history = report['history'] as List<_Json>;
      history.add(_event(history.length == 1 ? 'inProgress' : 'resolved', 0));
    } else {
      report.addAll(body);
    }
    report['version']++;
    return response({'report': report});
  });
}
