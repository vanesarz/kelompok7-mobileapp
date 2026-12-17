import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/format.dart';
import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';
import 'package:campus_report/data/services/campus_api.dart';
import 'package:campus_report/state/report_store.dart';
import 'package:campus_report/ui/widgets/page_body.dart';
import 'package:campus_report/ui/widgets/report_photo.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key, this.report});

  final Report? report;

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _form = GlobalKey<FormState>();
  late Report? _editingReport = widget.report;
  late final _title = TextEditingController(text: widget.report?.title);
  late final _location = TextEditingController(text: widget.report?.location);
  late final _description = TextEditingController(
    text: widget.report?.description,
  );
  late ReportCategory _category =
      widget.report?.category ?? ReportCategory.electronics;

  ({
    String title,
    String location,
    String description,
    ReportCategory category,
  })?
  _lastSubmitted;
  String? _requestId;
  String? _error;
  bool _submitting = false;
  bool _hasConflict = false;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Kolom ini wajib diisi.' : null;

  Future<void> _submit() async {
    if (_submitting || _hasConflict || !_form.currentState!.validate()) return;

    final values = (
      title: _title.text.trim(),
      location: _location.text.trim(),
      description: _description.text.trim(),
      category: _category,
    );
    final previousId = _lastSubmitted == values ? _requestId : null;
    final requestId = previousId ?? newRequestId();
    _requestId = requestId;
    _lastSubmitted = values;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await context.read<ReportStore>().submit(
        id: _editingReport?.id,
        version: _editingReport?.version,
        requestId: requestId,
        title: values.title,
        location: values.location,
        description: values.description,
        category: values.category,
      );
      if (!mounted) return;
      if (result == null) {
        setState(() => _error = 'Laporan gagal disimpan. Coba lagi.');
      } else if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(result);
      }
    } on CampusException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _hasConflict = _editingReport != null && error.statusCode == 409;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _loadLatest(Report latest) {
    setState(() {
      _editingReport = latest;
      _title.text = latest.title;
      _location.text = latest.location;
      _description.text = latest.description;
      _category = latest.category;
      _lastSubmitted = null;
      _hasConflict = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final report = _editingReport;
    final store = context.watch<ReportStore>();
    final latest = report == null ? null : store.find(report.id);
    final retryRefresh = _hasConflict && store.error != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(report == null ? 'Buat Laporan Baru' : 'Edit laporan'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _form,
              child: PageBody(
                width: 580,
                children: [
                  _buildFields(context),
                  if (report != null && ReportPhoto.hasPhoto(report)) ...[
                    const SizedBox(height: 16),
                    ReportPhoto(report: report, large: true),
                  ],
                ],
              ),
            ),
          ),
          _FormFooter(
            editing: report != null,
            submitting: _submitting,
            error: retryRefresh ? store.error : _error,
            onRetry: retryRefresh && !store.loading ? store.refresh : null,
            onLoadLatest:
                _hasConflict &&
                    latest != null &&
                    latest.version != report?.version
                ? () => _loadLatest(latest)
                : null,
            onSubmit: _submitting || _hasConflict ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildFields(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = !_submitting && !_hasConflict;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Informasi fasilitas',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              enabled: enabled,
              decoration: const InputDecoration(
                labelText: 'Judul laporan',
                hintText: 'Contoh: AC tidak dingin',
              ),
              maxLength: 80,
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<ReportCategory>(
              key: ValueKey(_editingReport?.version),
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kategori fasilitas',
              ),
              items: [
                for (final category in ReportCategory.values)
                  DropdownMenuItem(
                    value: category,
                    child: Row(
                      children: [
                        Icon(
                          categoryIcon(category),
                          size: 18,
                          color: campusBlue,
                        ),
                        const SizedBox(width: 8),
                        Flexible(child: Text(category.label)),
                      ],
                    ),
                  ),
              ],
              onChanged: enabled
                  ? (value) {
                      if (value != null) _category = value;
                    }
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              enabled: enabled,
              decoration: const InputDecoration(
                labelText: 'Lokasi gedung & ruang',
                prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                hintText: 'Contoh: Gedung A, lantai 2, ruang 203',
              ),
              maxLength: 100,
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _description,
              enabled: enabled,
              decoration: const InputDecoration(
                labelText: 'Deskripsi kerusakan',
                hintText: 'Apa yang rusak dan kapan kamu melihatnya?',
                alignLabelWithHint: true,
              ),
              minLines: 3,
              maxLines: 6,
              maxLength: 500,
              validator: _required,
            ),
          ],
        ),
      ),
    );
  }
}

class _FormFooter extends StatelessWidget {
  const _FormFooter({
    required this.editing,
    required this.submitting,
    required this.error,
    required this.onRetry,
    required this.onLoadLatest,
    required this.onSubmit,
  });

  final bool editing;
  final bool submitting;
  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback? onLoadLatest;
  final VoidCallback? onSubmit;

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
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error case final message?) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: TextStyle(color: colors.error)),
                  ),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Muat ulang laporan'),
                    )
                  else if (onLoadLatest != null)
                    TextButton(
                      onPressed: onLoadLatest,
                      child: const Text('Ganti dengan data terbaru'),
                    ),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  onPressed: onSubmit,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Menyimpan laporan',
                          ),
                        )
                      : Icon(
                          editing ? Icons.save_outlined : Icons.send_outlined,
                        ),
                  label: Text(
                    editing ? 'Simpan perubahan' : 'Kirim Laporan Fasilitas',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
