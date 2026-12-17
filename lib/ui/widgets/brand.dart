import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: campusBlue,
        borderRadius: BorderRadius.circular(size * .28),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.account_balance_rounded,
            size: size * .63,
            color: Colors.white,
          ),
          Positioned(
            right: size * .06,
            bottom: size * .06,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF83F5CC),
                border: Border.all(color: campusBlue, width: size * .042),
              ),
              child: Icon(
                Icons.check_rounded,
                size: size * .27,
                color: campusNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          const BrandMark(),
          const SizedBox(width: 10),
          Text(
            'CampusReport',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              fontSize: 22,
              color: light ? Colors.white : ink,
            ),
          ),
        ],
      ),
    );
  }
}
