import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/format.dart';
import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/data/services/campus_api.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/form/report_form_screen.dart';
import 'package:campus_report/ui/widgets/page_body.dart';
import 'package:campus_report/ui/widgets/report_photo.dart';
import 'package:campus_report/ui/widgets/status_badge.dart';

class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  bool _working = false;
  String? _actionError;

  Future<void> _edit(Report report) async {
    setState(() => _actionError = null);
    final updated = await Navigator.of(context).push<Report>(
      MaterialPageRoute(builder: (_) => ReportFormScreen(report: report)),
    );
    if (updated == null || !mounted) return;
    _showMessage('Perubahan disimpan.');
  }

  Future<void> _delete(Report report) async {
    if (_working) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus laporan?'),
          content: Text(
            'Laporan ${report.id} beserta riwayatnya akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    await _performAction(
      () => context.read<ReportStore>().delete(
        report.id,
        version: report.version,
      ),
      failureMessage: 'Laporan gagal dihapus.',
      onSuccess: () {
        _showMessage('Laporan ${report.id} dihapus.');
        Navigator.of(context).pop();
      },
    );
  }

  Future<void> _advance(Report report, ReportStatus next) => _performAction(
    () =>
        context.read<ReportStore>().advance(report.id, version: report.version),
    failureMessage: 'Status gagal diperbarui.',
    onSuccess: () => _showMessage('Status diperbarui ke ${next.label}.'),
  );

  Future<void> _performAction(
    Future<bool> Function() action, {
    required String failureMessage,
    required VoidCallback onSuccess,
  }) async {
    if (_working) return;
    setState(() {
      _working = true;
      _actionError = null;
    });
    try {
      final succeeded = await action();
      if (!mounted) return;
      if (!succeeded) {
        setState(() => _actionError = failureMessage);
      } else if (ModalRoute.of(context)?.isCurrent == true) {
        onSuccess();
      }
    } on CampusException catch (error) {
      if (mounted) setState(() => _actionError = error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReportStore>();
    final report = store.find(widget.reportId);
    final canEdit = report != null && store.canEdit(report);
    final next = report != null && store.canAdvance(report)
        ? report.status.next
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail laporan')),
      body: report == null
          ? const PageBody(
              children: [
                Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Laporan sudah tidak tersedia.'),
                  ),
                ),
              ],
            )
          : PageBody(
              width: 620,
              children: [
                _ReportOverview(report: report),
                if (ReportPhoto.hasPhoto(report)) ...[
                  const SizedBox(height: 14),
                  ReportPhoto(report: report, large: true),
                ],
                const SizedBox(height: 14),
                _StatusTimeline(report: report),
              ],
            ),
      bottomNavigationBar:
          report != null && (canEdit || next != null || _actionError != null)
          ? _ReportActions(
              error: _actionError,
              working: _working,
              canEdit: canEdit,
              next: next,
              onEdit: () => _edit(report),
              onDelete: () => _delete(report),
              onAdvance: next == null ? null : () => _advance(report, next),
            )
          : null,
    );
  }
}

class _ReportOverview extends StatelessWidget {
  const _ReportOverview({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  report.id,
                  style: text.labelLarge?.copyWith(color: campusBlue),
                ),
                _ReportMetadata(
                  icon: categoryIcon(report.category),
                  label: report.category.label,
                  inline: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              report.title,
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            StatusBadge(status: report.status),
            const SizedBox(height: 14),
            _ReportMetadata(icon: Icons.place_outlined, label: report.location),
            const SizedBox(height: 6),
            _ReportMetadata(
              icon: Icons.person_outline,
              label: 'Dilaporkan oleh ${report.reporterName}',
            ),
            const SizedBox(height: 6),
            _ReportMetadata(
              icon: Icons.calendar_today_outlined,
              label: formatDate(report.createdAt),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: outline),
            ),
            Text(
              'Deskripsi',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(report.description, style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _ReportMetadata extends StatelessWidget {
  const _ReportMetadata({
    required this.icon,
    required this.label,
    this.inline = false,
  });

  final IconData icon;
  final String label;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: inline ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final events = {for (final event in report.history) event.status: event};
    final stages = ReportStatus.values;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Proses Penanganan Laporan',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            for (final status in stages)
              _TimelineStep(
                status: status,
                event: events[status],
                current: status == report.status,
                first: status == stages.first,
                last: status == stages.last,
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.status,
    required this.event,
    required this.current,
    required this.first,
    required this.last,
  });

  final ReportStatus status;
  final StatusEvent? event;
  final bool current;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reached = event != null;
    return Stack(
      children: [
        PositionedDirectional(
          start: 15,
          top: first ? 16 : 0,
          bottom: last ? null : 0,
          height: last ? 16 : null,
          width: 2,
          child: const ColoredBox(color: outline),
        ),
        Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: reached ? status.background : canvas,
                ),
                child: Icon(
                  status.icon,
                  size: 17,
                  color: reached ? status.color : muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          status.label,
                          style: text.titleSmall?.copyWith(
                            color: reached ? ink : muted,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (current)
                          Text(
                            'Tahap saat ini',
                            style: text.labelMedium?.copyWith(
                              color: status.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (event case final update?) ...[
                      Text(status.description, style: text.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        formatDate(update.at),
                        style: text.bodySmall?.copyWith(color: muted),
                      ),
                    ] else
                      Text(
                        'Belum tercapai',
                        style: text.bodyMedium?.copyWith(color: muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportActions extends StatelessWidget {
  const _ReportActions({
    required this.error,
    required this.working,
    required this.canEdit,
    required this.next,
    required this.onEdit,
    required this.onDelete,
    required this.onAdvance,
  });

  final String? error;
  final bool working;
  final bool canEdit;
  final ReportStatus? next;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onAdvance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: const Border(top: BorderSide(color: outline)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error case final message?)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: canEdit || next != null ? 8 : 0,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  ),
                if (canEdit) _ownerButtons(colors),
                if (next case final status?)
                  FilledButton.icon(
                    onPressed: working ? null : onAdvance,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: working ? _progress : Icon(status.icon),
                    label: Text('Tandai ${status.label}'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ownerButtons(ColorScheme colors) {
    final edit = FilledButton.tonalIcon(
      onPressed: working ? null : onEdit,
      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
      icon: const Icon(Icons.edit_outlined),
      label: const Text('Edit laporan'),
    );
    final delete = OutlinedButton.icon(
      onPressed: working ? null : onDelete,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.error,
        minimumSize: const Size(0, 48),
      ),
      icon: working ? _progress : const Icon(Icons.delete_outline),
      label: const Text('Hapus laporan'),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >=
            MediaQuery.textScalerOf(context).scale(352)) {
          return Row(
            children: [
              Expanded(child: edit),
              const SizedBox(width: 8),
              Expanded(child: delete),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [edit, const SizedBox(height: 8), delete],
        );
      },
    );
  }

  static const _progress = SizedBox.square(
    dimension: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}
