import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/form/report_form_screen.dart';
import 'package:campus_report/ui/home/report_list_screen.dart';
import 'package:campus_report/ui/profile/profile_screen.dart';
import 'package:campus_report/ui/tracking/tracking_screen.dart';
import 'package:campus_report/ui/widgets/brand.dart';
import 'package:campus_report/ui/widgets/report_card.dart';
import 'package:campus_report/ui/widgets/user_avatar.dart';

class CampusShell extends StatefulWidget {
  const CampusShell({super.key, required this.user});
  final DemoUser user;

  @override
  State<CampusShell> createState() => _CampusShellState();
}

class _CampusShellState extends State<CampusShell> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) context.read<ReportStore>().refresh();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int index) {
    FocusScope.of(context).unfocus();
    setState(() => _tab = index);
    final store = context.read<ReportStore>();
    if (index != 2 && !store.loading) store.refresh();
  }

  Future<void> _createReport() async {
    final report = await Navigator.of(
      context,
    ).push<Report>(MaterialPageRoute(builder: (_) => const ReportFormScreen()));
    if (report == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Laporan ${report.id} terkirim.'),
          persist: false,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Lihat laporan',
            onPressed: () {
              if (mounted && ModalRoute.of(context)?.isCurrent == true) {
                openReport(context, report.id);
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final student = user.role == DemoRole.student;
    final wide = MediaQuery.sizeOf(context).width >= 1040;
    final destinations = [
      ('Beranda', Icons.home_outlined, Icons.home_rounded),
      (
        student ? 'Laporan Saya' : 'Pantau Laporan',
        Icons.assignment_outlined,
        Icons.assignment_rounded,
      ),
      ('Profil', Icons.person_outline, Icons.person_rounded),
    ];
    final loading = context.select<ReportStore, bool>((store) => store.loading);
    final create = student ? _createReport : null;
    return Scaffold(
      appBar: AppBar(
        title: _tab == 0 ? const Brand() : Text(destinations[_tab].$1),
        actions: [
          if (_tab != 2) ...[
            IconButton(
              tooltip: 'Muat ulang laporan',
              onPressed: loading ? null : context.read<ReportStore>().refresh,
              icon: loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, color: muted),
            ),
            IconButton(
              tooltip: 'Buka profil',
              onPressed: () => _select(2),
              icon: UserAvatar(user: user),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            NavigationRail(
              extended: true,
              minExtendedWidth: 208,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFE5EEFF),
              selectedLabelTextStyle: const TextStyle(
                fontFamily: 'Roboto',
                color: campusBlue,
                fontWeight: FontWeight.w800,
              ),
              selectedIndex: _tab,
              onDestinationSelected: _select,
              destinations: [
                for (final (label, icon, selected) in destinations)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected, color: campusBlue),
                    label: Text(label),
                  ),
              ],
            ),
          Expanded(
            key: const ValueKey('pages'),
            child: IndexedStack(
              index: _tab,
              children: [
                ReportListScreen(user: user, onCreate: create),
                TrackingScreen(user: user, onCreate: create),
                ProfileScreen(user: user, onTracking: () => _select(1)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _select,
              destinations: [
                for (final (label, icon, selected) in destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected, color: campusBlue),
                    label: label,
                  ),
              ],
            ),
    );
  }
}
