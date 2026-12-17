import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/ui/widgets/campus_art.dart';

class CampusBanner extends StatelessWidget {
  const CampusBanner({
    super.key,
    required this.user,
    required this.onAction,
    required this.pending,
    required this.wide,
  });
  final DemoUser user;
  final VoidCallback onAction;
  final int? pending;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final student = user.role == DemoRole.student;
    final prompt = student
        ? 'Ada fasilitas yang rusak?'
        : switch (pending) {
            null => 'Antrean perbaikan kampus',
            0 => 'Semua laporan sudah ditinjau.',
            _ => '$pending laporan menunggu.',
          };
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CampusArt(alignment: Alignment(.84, .5)),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF103584),
                    Color(0xE414409C),
                    Color(0x0010408A),
                  ],
                  stops: [0, .4, .88],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              wide ? 28 : 20,
              12,
              wide ? 28 : 18,
            ),
            child: FractionallySizedBox(
              widthFactor: .78,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${user.name.split(' ').first}!',
                    style: const TextStyle(
                      fontSize: 24,
                      letterSpacing: -.7,
                      height: 1.2,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    prompt,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: campusNavy,
                      iconColor: campusBlue,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 44),
                      textStyle: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: onAction,
                    icon: Icon(
                      student ? Icons.add_rounded : Icons.assignment_outlined,
                      size: 19,
                    ),
                    label: Text(
                      student
                          ? 'Buat laporan baru'
                          : (pending == 0 ? 'Semua laporan' : 'Lihat antrean'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
