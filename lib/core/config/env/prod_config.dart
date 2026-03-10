import '../app_config.dart';

class ProdConfig implements AppConfig {
  @override
  String get baseUrl => 'https://api.omni-travaux.com/api/v1';

  @override
  String get keycloakTokenUrl =>
      'https://auth.omni-travaux.com/realms/ots-erp/protocol/openid-connect/token';

  @override
  String get keycloakClientId => 'ots_mobile';

  @override
  bool get isProduction => true;
}
