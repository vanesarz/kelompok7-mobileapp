import 'package:flutter/material.dart';
import 'package:campus_report/app/format.dart';
import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/ui/widgets/status_badge.dart';

typedef ReportFilters = ({ReportStatus? status, ReportCategory? category});

class ReportFilterSheet extends StatefulWidget {
  const ReportFilterSheet({super.key, required this.initial});
  final ReportFilters initial;

  @override
  State<ReportFilterSheet> createState() => _ReportFilterSheetState();
}

class _ReportFilterSheetState extends State<ReportFilterSheet> {
  late ReportStatus? _status = widget.initial.status;
  late ReportCategory? _category = widget.initial.category;

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter laporan',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _status = null;
                    _category = null;
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Status', style: heading),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final status in ReportStatus.values)
                  ChoiceChip(
                    avatar: Icon(status.icon, size: 16, color: status.color),
                    label: Text(status.label),
                    selectedColor: status.background,
                    selected: _status == status,
                    onSelected: (chosen) =>
                        setState(() => _status = chosen ? status : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Kategori fasilitas', style: heading),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final category in ReportCategory.values)
                  ChoiceChip(
                    avatar: Icon(
                      categoryIcon(category),
                      size: 17,
                      color: campusBlue,
                    ),
                    label: Text(category.label),
                    selected: _category == category,
                    onSelected: (chosen) =>
                        setState(() => _category = chosen ? category : null),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context, (
                status: _status,
                category: _category,
              )),
              child: const Text('Terapkan filter'),
            ),
          ],
        ),
      ),
    );
  }
}
