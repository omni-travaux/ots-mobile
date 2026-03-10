import 'env/dev_config.dart';
import 'env/prod_config.dart';

// Usage:
//   Dev  (default): flutter run
//   Prod:           flutter run --dart-define=ENV=prod
//                   flutter build apk --dart-define=ENV=prod

abstract class AppConfig {
  static const String _env = String.fromEnvironment('ENV', defaultValue: 'dev');

  static AppConfig get instance => _env == 'prod' ? ProdConfig() : DevConfig();

  String get baseUrl;
  String get keycloakTokenUrl;
  String get keycloakClientId;
  bool get isProduction;
}
