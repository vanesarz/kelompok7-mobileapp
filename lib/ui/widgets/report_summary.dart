import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/ui/widgets/status_badge.dart';

class ReportSummary extends StatelessWidget {
  const ReportSummary({
    super.key,
    required this.reports,
    this.selected,
    this.onSelected,
  });
  final List<Report> reports;
  final ReportStatus? selected;
  final ValueChanged<ReportStatus?>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vertical =
              constraints.maxWidth <
              MediaQuery.textScalerOf(context).scale(270);
          final items = [
            for (final status in ReportStatus.values)
              _StatusCount(
                status: status,
                vertical: vertical,
                count: reports
                    .where((report) => report.status == status)
                    .length,
                active: selected == status,
                onTap: onSelected == null
                    ? null
                    : () => onSelected!(selected == status ? null : status),
              ),
          ];
          if (vertical) return Column(children: items);
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in items.indexed) ...[
                  if (index != 0)
                    const VerticalDivider(width: 1, indent: 16, endIndent: 16),
                  Expanded(child: item),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.status,
    required this.count,
    required this.active,
    required this.onTap,
    required this.vertical,
  });
  final ReportStatus status;
  final int count;
  final bool active;
  final bool vertical;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final number = Text(
      '$count',
      style: TextStyle(
        fontSize: 22,
        height: 1.1,
        fontWeight: FontWeight.w800,
        color: status.color,
      ),
    );
    final label = Text(
      status.label,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        color: active ? status.color : muted,
        fontWeight: FontWeight.w600,
      ),
    );
    final icon = Icon(status.icon, size: 19, color: status.color);
    return Semantics(
      selected: onTap == null ? null : active,
      button: onTap != null,
      child: Ink(
        color: active ? status.background : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: vertical ? 16 : 4,
              vertical: 14,
            ),
            child: vertical
                ? Row(
                    children: [
                      icon,
                      const SizedBox(width: 8),
                      Expanded(child: label),
                      number,
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: 7,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [icon, number],
                      ),
                      const SizedBox(height: 5),
                      label,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
