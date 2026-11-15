enum Flavor { development, staging, production }

/// Build-time config from `--dart-define-from-file=env/<flavor>.json`.
///
/// Everything here ships inside the app binary. Never put secrets here.
abstract final class Env {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const _flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'development',
  );

  static Flavor get flavor => Flavor.values.byName(_flavor);

  static bool get isDevelopment => flavor == Flavor.development;

  static bool get isProduction => flavor == Flavor.production;
}
