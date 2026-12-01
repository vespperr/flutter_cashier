import 'package:flutter/foundation.dart';

@immutable
class ReportsOverview {
  const ReportsOverview({required this.auditLogCount});

  final int auditLogCount;
}
