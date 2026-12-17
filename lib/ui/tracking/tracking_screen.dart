import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/widgets/page_body.dart';
import 'package:campus_report/ui/widgets/report_results.dart';
import 'package:campus_report/ui/widgets/report_summary.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.user, this.onCreate});
  final DemoUser user;
  final VoidCallback? onCreate;
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  ReportStatus? _status;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReportStore>();
    final reports =
        store.reports
            .where(
              (report) =>
                  widget.user.role == DemoRole.staff ||
                  report.ownerId == widget.user.id,
            )
            .toList()
          ..sort((a, b) => b.history.last.at.compareTo(a.history.last.at));
    final visible = reports
        .where((report) => _status == null || report.status == _status)
        .toList();
    return PageBody(
      width: 790,
      onRefresh: store.refresh,
      children: [
        if (reports.isNotEmpty) ...[
          ReportSummary(
            reports: reports,
            selected: _status,
            onSelected: (status) => setState(() => _status = status),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  _status == null
                      ? 'Pembaruan terbaru'
                      : '${_status!.label} (${visible.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_status != null)
                TextButton(
                  onPressed: () => setState(() => _status = null),
                  child: const Text('Lihat semua'),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        ReportResults(
          reports: visible,
          tracking: true,
          onCreate: widget.onCreate,
          onReset: _status == null
              ? null
              : () => setState(() => _status = null),
        ),
      ],
    );
  }
}
