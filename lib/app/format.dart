import 'package:flutter/material.dart';

import 'package:campus_report/data/models/report.dart';

String formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year} · $hour.$minute';
}

IconData categoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.electronics => Icons.electrical_services_outlined,
  ReportCategory.furniture => Icons.chair_outlined,
  ReportCategory.building => Icons.apartment_outlined,
  ReportCategory.sanitation => Icons.water_drop_outlined,
  ReportCategory.other => Icons.build_outlined,
};
