import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/home/campus_banner.dart';
import 'package:campus_report/ui/home/report_filters.dart';
import 'package:campus_report/ui/widgets/page_body.dart';
import 'package:campus_report/ui/widgets/report_results.dart';
import 'package:campus_report/ui/widgets/report_summary.dart';

class ReportListScreen extends StatefulWidget {
  const ReportListScreen({super.key, required this.user, this.onCreate});
  final DemoUser user;
  final VoidCallback? onCreate;

  @override
  State<ReportListScreen> createState() => _ReportListScreenState();
}

class _ReportListScreenState extends State<ReportListScreen> {
  final _search = TextEditingController();
  ReportStatus? _status;
  ReportCategory? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset([ReportStatus? status]) => setState(() {
    _search.clear();
    _category = null;
    _status = status;
  });

  Future<void> _filters() async {
    final result = await showModalBottomSheet<ReportFilters>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) =>
          ReportFilterSheet(initial: (status: _status, category: _category)),
    );
    if (!mounted || result == null) return;
    setState(() {
      _status = result.status;
      _category = result.category;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReportStore>();
    final all = store.reports;
    final query = _search.text.trim().toLowerCase();
    final visible = all.where((report) {
      final matches = [
        report.id,
        report.title,
        report.location,
        report.description,
        report.category.label,
      ].any((text) => text.toLowerCase().contains(query));
      return matches &&
          (_status == null || _status == report.status) &&
          (_category == null || _category == report.category);
    }).toList();
    final filtered = _category != null || _status != null || query.isNotEmpty;
    final known = all.isNotEmpty || (!store.loading && store.error == null);
    final pending = known
        ? all.where((r) => r.status == ReportStatus.pending).length
        : null;

    return PageBody(
      width: 1080,
      onRefresh: store.refresh,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 820;
            final overview = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampusBanner(
                  wide: wide,
                  user: widget.user,
                  pending: pending,
                  onAction:
                      widget.onCreate ??
                      () => _reset(pending == 0 ? null : ReportStatus.pending),
                ),
                if (known) ...[
                  const SizedBox(height: 14),
                  ReportSummary(
                    reports: all,
                    selected: _status,
                    onSelected: (value) => setState(() => _status = value),
                  ),
                ],
              ],
            );
            final list = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        filtered
                            ? 'Hasil pencarian (${visible.length})'
                            : 'Laporan terbaru',
                        style: const TextStyle(
                          fontSize: 19,
                          letterSpacing: -.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (filtered && visible.isNotEmpty)
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                        ),
                        onPressed: _reset,
                        child: const Text('Reset filter'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Cari laporan',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 22,
                          ),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 19,
                                  ),
                                  onPressed: () => setState(_search.clear),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.outlined(
                      onPressed: _filters,
                      tooltip: 'Filter laporan',
                      style: IconButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: const BorderSide(color: outline),
                        backgroundColor: _category != null || _status != null
                            ? campusBlue
                            : Colors.white,
                        foregroundColor: _category != null || _status != null
                            ? Colors.white
                            : ink,
                        fixedSize: const Size.square(52),
                      ),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ],
                ),
                if (_status != null || _category != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (_status case final status?)
                        InputChip(
                          label: Text(status.label),
                          onDeleted: () => setState(() => _status = null),
                        ),
                      if (_category case final category?)
                        InputChip(
                          label: Text(category.label),
                          onDeleted: () => setState(() => _category = null),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                ReportResults(
                  reports: visible,
                  onReset: filtered ? _reset : null,
                ),
              ],
            );
            if (!wide) {
              return Column(
                children: [overview, const SizedBox(height: 22), list],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: constraints.maxWidth * .37, child: overview),
                const SizedBox(width: 28),
                Expanded(child: list),
              ],
            );
          },
        ),
      ],
    );
  }
}
