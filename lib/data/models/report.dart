enum ReportCategory {
  electronics('Elektronik'),
  furniture('Furnitur'),
  building('Bangunan'),
  sanitation('Sanitasi'),
  other('Lainnya');

  const ReportCategory(this.label);
  final String label;
}

enum ReportStatus {
  pending('Menunggu', 'Laporan diterima dan menunggu penanganan.'),
  inProgress('Diproses', 'Petugas sedang menangani laporan.'),
  resolved('Selesai', 'Penanganan laporan sudah selesai.');

  const ReportStatus(this.label, this.description);
  final String label;
  final String description;

  ReportStatus? get next => switch (this) {
    pending => inProgress,
    inProgress => resolved,
    resolved => null,
  };
}

class StatusEvent {
  const StatusEvent(this.status, this.at);

  final ReportStatus status;
  final DateTime at;
}

class Report {
  Report({
    required this.id,
    required this.version,
    required this.ownerId,
    required this.reporterName,
    required this.title,
    required this.location,
    required this.description,
    required this.category,
    required List<StatusEvent> history,
  }) : history = List.unmodifiable(history);

  final String id;
  final int version;
  final String ownerId;
  final String reporterName;
  final String title;
  final String location;
  final String description;
  final ReportCategory category;
  final List<StatusEvent> history;

  ReportStatus get status => history.last.status;
  DateTime get createdAt => history.first.at;

  factory Report.fromJson(Map<String, dynamic> json) {
    final history = (json['history'] as List)
        .map(
          (event) => StatusEvent(
            ReportStatus.values.byName(event['status'] as String),
            DateTime.parse(event['at'] as String),
          ),
        )
        .toList();
    if (history.isEmpty) throw const FormatException('Riwayat kosong');
    return Report(
      id: json['id'] as String,
      version: json['version'] as int,
      ownerId: json['ownerId'] as String,
      reporterName: json['reporterName'] as String,
      title: json['title'] as String,
      location: json['location'] as String,
      description: json['description'] as String,
      category: ReportCategory.values.byName(json['category'] as String),
      history: history,
    );
  }
}
