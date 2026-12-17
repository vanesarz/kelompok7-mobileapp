import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';

class CampusArt extends StatelessWidget {
  const CampusArt({super.key, this.alignment = Alignment.centerRight});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/campus.jpg',
      fit: BoxFit.cover,
      alignment: alignment,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const DecoratedBox(
        decoration: BoxDecoration(gradient: campusGradient),
      ),
    );
  }
}
