import 'dart:io';
import '../app_config.dart';

class DevConfig implements AppConfig {
  // Android emulator → 10.0.2.2 maps to host machine localhost
  // iOS simulator    → localhost maps to host machine
  // Physical device  → replace with your machine's local IP
  static String get _host => Platform.isAndroid ? '10.0.2.2' : 'localhost';

  @override
  String get baseUrl => 'http://$_host:8080/api/v1';

  @override
  String get keycloakTokenUrl =>
      'http://$_host:8180/realms/ots-erp/protocol/openid-connect/token';

  @override
  String get keycloakClientId => 'ots_mobile';

  @override
  bool get isProduction => false;
}
