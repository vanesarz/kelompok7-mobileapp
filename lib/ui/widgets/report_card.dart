import 'package:flutter/material.dart';

import 'package:campus_report/app/format.dart';
import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/ui/detail/report_detail_screen.dart';
import 'package:campus_report/ui/widgets/report_photo.dart';
import 'package:campus_report/ui/widgets/status_badge.dart';

void openReport(BuildContext context, String id) {
  ScaffoldMessenger.of(context).clearSnackBars();
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ReportDetailScreen(reportId: id)),
  );
}

class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, this.showId = false});
  final Report report;
  final bool showId;

  @override
  Widget build(BuildContext context) {
    final date = showId ? report.history.last.at : report.createdAt;
    final metadata = showId
        ? '${report.id} · Diperbarui ${formatDate(date)}'
        : formatDate(date);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openReport(context, report.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >
                  MediaQuery.textScalerOf(context).scale(465);
              final badge = StatusBadge(status: report.status);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ReportPhoto(report: report),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.28,
                                letterSpacing: -.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              report.location,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                            if (wide) ...[
                              const SizedBox(height: 5),
                              Text(
                                metadata,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (wide) ...[const SizedBox(width: 12), badge],
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: muted,
                      ),
                    ],
                  ),
                  if (!wide) ...[
                    const SizedBox(height: 11),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          badge,
                          Text(
                            showId ? report.id : metadata,
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (showId) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Diperbarui ${formatDate(date)}',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
