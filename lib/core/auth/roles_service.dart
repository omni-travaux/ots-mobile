import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

class RolesService {
  final _storage = const FlutterSecureStorage();

  Future<List<String>> getRoles() async {
    final token = await _storage.read(key: 'access_token');
    if (token == null) return [];
    try {
      final parts = token.split('.');
      if (parts.length < 2) return [];
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final json = jsonDecode(decoded) as Map<String, dynamic>;

      final allRoles = <String>{};

      // 1. Client roles: resource_access.<clientId>.roles
      final clientId = AppConfig.instance.keycloakClientId;
      final resourceAccess = json['resource_access'] as Map<String, dynamic>?;
      final clientAccess = resourceAccess?[clientId] as Map<String, dynamic>?;
      final clientRoles = clientAccess?['roles'] as List<dynamic>?;
      if (clientRoles != null) allRoles.addAll(clientRoles.map((r) => r.toString()));

      // 2. Realm roles: realm_access.roles (fallback)
      final realmAccess = json['realm_access'] as Map<String, dynamic>?;
      final realmRoles = realmAccess?['roles'] as List<dynamic>?;
      if (realmRoles != null) allRoles.addAll(realmRoles.map((r) => r.toString()));

      final result = allRoles.toList();
      // ignore: avoid_print
      print('[ROLES] client=$clientId roles=$result');
      return result;
    } catch (e) {
      // ignore: avoid_print
      print('[ROLES] Error decoding token: $e');
      return [];
    }
  }

  Future<bool> isManager() async {
    final roles = await getRoles();
    return roles.any((r) {
      final up = r.toUpperCase();
      return up.contains('ADMIN') || up.contains('MANAGER');
    });
  }
}

final rolesServiceProvider = Provider<RolesService>((ref) => RolesService());

final userRolesProvider = FutureProvider<List<String>>((ref) async {
  return ref.read(rolesServiceProvider).getRoles();
});

final isManagerProvider = FutureProvider<bool>((ref) async {
  return ref.read(rolesServiceProvider).isManager();
});
