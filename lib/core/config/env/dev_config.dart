import '../app_config.dart';

class DevConfig implements AppConfig {
  // Android emulator → 10.0.2.2 maps to host machine localhost
  // Physical device  → replace with your machine's local IP
  @override
  String get baseUrl => 'http://10.0.2.2:8080/api/v1';

  @override
  String get keycloakTokenUrl =>
      'https://auth.omni-travaux.com/realms/ots-erp/protocol/openid-connect/token';

  @override
  String get keycloakClientId => 'ots_mobile';

  @override
  bool get isProduction => false;
}
