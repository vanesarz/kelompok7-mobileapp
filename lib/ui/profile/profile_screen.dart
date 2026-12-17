import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/state/auth_store.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/widgets/campus_art.dart';
import 'package:campus_report/ui/widgets/page_body.dart';
import 'package:campus_report/ui/widgets/report_summary.dart';
import 'package:campus_report/ui/widgets/user_avatar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.onTracking,
  });

  final DemoUser user;
  final VoidCallback onTracking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reports = context
        .watch<ReportStore>()
        .reports
        .where(
          (report) => user.role == DemoRole.staff || report.ownerId == user.id,
        )
        .toList();
    return PageBody(
      width: 560,
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Stack(
          alignment: Alignment.topCenter,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.elliptical(150, 27),
              ),
              child: Stack(
                children: [
                  SizedBox(
                    height: 120,
                    width: double.infinity,
                    child: const CampusArt(alignment: Alignment(0.7, 0.28)),
                  ),
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0x8D26357E)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 80),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: UserAvatar(user: user, radius: 33),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    user.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    user.role.label,
                    style: const TextStyle(color: muted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (reports.isNotEmpty) ReportSummary(reports: reports),
              const SizedBox(height: 20),
              Text(
                'Aktivitas & akun',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.alternate_email_rounded,
                        color: campusBlue,
                      ),
                      title: const Text('Email akun'),
                      subtitle: Text(user.email),
                    ),
                    const Divider(height: 1, color: outline),
                    ListTile(
                      leading: const Icon(
                        Icons.history_rounded,
                        color: campusBlue,
                      ),
                      title: const Text('Riwayat laporan'),
                      subtitle: Text(
                        user.role == DemoRole.student
                            ? 'Lihat laporan yang kamu buat'
                            : 'Pantau laporan fasilitas kampus',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onTracking,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFAB3749),
                  backgroundColor: const Color(0xFFFFF0F2),
                  side: const BorderSide(color: Color(0xFFF4CAD1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  context.read<AuthStore>().signOut();
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar Akun'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
