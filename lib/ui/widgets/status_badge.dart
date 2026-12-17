import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';

extension StatusStyle on ReportStatus {
  Color get color => switch (this) {
    ReportStatus.pending => statusAmber,
    ReportStatus.inProgress => campusBlue,
    ReportStatus.resolved => statusGreen,
  };
  Color get background => switch (this) {
    ReportStatus.pending => const Color(0xFFFFF1D9),
    ReportStatus.inProgress => const Color(0xFFE7EFFF),
    ReportStatus.resolved => const Color(0xFFDCF7ED),
  };
  IconData get icon => switch (this) {
    ReportStatus.pending => Icons.schedule_rounded,
    ReportStatus.inProgress => Icons.build_outlined,
    ReportStatus.resolved => Icons.check_circle_outline_rounded,
  };
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text.rich(
          TextSpan(
            children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Icon(status.icon, size: 14, color: status.color),
                ),
              ),
              TextSpan(text: status.label),
            ],
          ),
          style: TextStyle(
            color: status.color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
