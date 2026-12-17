import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/services/campus_api.dart';
import 'package:campus_report/state/auth_store.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/auth/login_screen.dart';
import 'package:campus_report/ui/shell/campus_shell.dart';

void main() => runApp(const CampusReportApp());

class CampusReportApp extends StatelessWidget {
  const CampusReportApp({super.key, this.client});
  final http.Client? client;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<http.Client>(
          create: (_) => client ?? http.Client(),
          dispose: (_, value) => value.close(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              AuthStore(CampusApi(context.read<http.Client>())),
        ),
      ],
      child: const _SessionGate(),
    );
  }
}

class _SessionGate extends StatelessWidget {
  const _SessionGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthStore>();
    final session = auth.session;
    final app = MaterialApp(
      title: 'CampusReport',
      debugShowCheckedModeBanner: false,
      theme: campusTheme,
      home: session == null
          ? const LoginScreen()
          : CampusShell(user: session.user),
    );
    if (session == null) return app;
    // Discard all open routes and cached reports as soon as this session ends.
    return ChangeNotifierProvider(
      key: ObjectKey(session.user),
      create: (_) => ReportStore(auth, session)..refresh(),
      child: app,
    );
  }
}
