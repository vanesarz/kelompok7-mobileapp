import 'package:flutter/material.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/models/demo_user.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 18});

  final DemoUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = user.name.split(' ').take(2).map((word) => word[0]).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFDCEAFF),
      foregroundColor: campusBlue,
      child: Text(
        initials,
        style: TextStyle(fontSize: radius * 0.73, fontWeight: FontWeight.w800),
      ),
    );
  }
}
