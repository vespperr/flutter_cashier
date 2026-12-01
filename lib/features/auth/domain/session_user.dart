import 'package:flutter/foundation.dart';

@immutable
class SessionUser {
  const SessionUser({
    required this.id,
    required this.name,
    required this.roleName,
    required this.permissions,
  });

  final String id;
  final String name;
  final String roleName;
  final Set<String> permissions;

  bool get isAdmin =>
      roleName == 'admin' || permissions.contains('more.access');

  bool hasPermission(String key) => permissions.contains(key);
}
