import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/widgets/report_card.dart';

class ReportResults extends StatelessWidget {
  const ReportResults({
    super.key,
    required this.reports,
    this.onReset,
    this.onCreate,
    this.tracking = false,
  });
  final List<Report> reports;
  final VoidCallback? onReset;
  final VoidCallback? onCreate;
  final bool tracking;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReportStore>();
    final error = store.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.loading && reports.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Memuat laporan',
              ),
            ),
          ),
        if (error != null)
          _Message(
            icon: Icons.cloud_off_outlined,
            title: 'Gagal memuat laporan',
            description: error,
            action: 'Coba lagi',
            onTap: store.refresh,
          ),
        if (!store.loading && error == null && reports.isEmpty)
          if (onReset != null)
            _Message(
              icon: Icons.search_off_rounded,
              title: 'Tidak ada laporan yang cocok',
              description: 'Coba kata kunci atau filter lain.',
              action: 'Reset filter',
              onTap: onReset,
            )
          else
            _Message(
              icon: Icons.assignment_outlined,
              title: tracking && onCreate != null
                  ? 'Kamu belum membuat laporan'
                  : 'Belum ada laporan',
              description: tracking && onCreate != null
                  ? 'Laporan yang kamu kirim akan muncul di sini.'
                  : 'Laporan fasilitas kampus akan muncul di sini.',
              action: 'Buat laporan baru',
              onTap: onCreate,
            ),
        for (final report in reports)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ReportCard(report: report, showId: tracking),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String description;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Icon(icon, color: campusBlue, size: 36),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted),
              ),
              if (onTap != null) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: onTap, child: Text(action)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
