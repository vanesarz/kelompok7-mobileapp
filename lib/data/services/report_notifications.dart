import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:campus_report/data/models/report.dart';

abstract final class ReportNotifications {
  static const _channel = MethodChannel('campus_report/report_notifications');

  static Future<void> show(Report report) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      await _channel.invokeMethod<void>('show', {
        'id': report.id,
        'status': report.status.label,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
