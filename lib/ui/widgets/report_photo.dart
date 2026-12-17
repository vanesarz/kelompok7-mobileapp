import 'package:flutter/material.dart';

import 'package:campus_report/app/format.dart';
import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/report.dart';

class ReportPhoto extends StatelessWidget {
  const ReportPhoto({super.key, required this.report, this.large = false});

  final Report report;
  final bool large;

  static bool hasPhoto(Report report) => _assetFor(report) != null;

  static String? _assetFor(Report report) =>
      switch ((report.id, report.category)) {
        ('CR-001', ReportCategory.electronics) => 'projector',
        ('CR-002', ReportCategory.sanitation) => 'faucet',
        ('CR-003', ReportCategory.furniture) => 'chair',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final asset = _assetFor(report);
    if (large) {
      return asset == null
          ? const SizedBox.shrink()
          : ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/$asset.jpg',
                width: double.infinity,
                height: 184,
                fit: BoxFit.cover,
                semanticLabel: 'Foto ilustrasi fasilitas',
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            );
    }

    final placeholder = ColoredBox(
      color: const Color(0xFFE8F0FC),
      child: Center(
        child: Icon(categoryIcon(report.category), color: campusBlue, size: 23),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 68,
        height: 65,
        child: asset == null
            ? placeholder
            : Image.asset(
                'assets/images/$asset.jpg',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
