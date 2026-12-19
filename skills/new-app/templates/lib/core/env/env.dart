enum Flavor { development, staging, production }

/// Build-time config from `--dart-define-from-file=env/<flavor>.json`.
///
/// Everything here ships inside the app binary. Never put secrets here.
abstract final class Env {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Development flavor only: answer requests from `assets/mock_api/`.
  /// Agents turn it on for one launch with `--dart-define=USE_MOCK_API=true`,
  /// which beats the env file's value, so the file never changes for them.
  static const useMockApi = bool.fromEnvironment('USE_MOCK_API');

  /// Debug runs only: open the app on this path instead of home, so agents
  /// can check a deep screen (`--dart-define=START_ROUTE=/orders/42`).
  /// Release builds ignore it (`startLocation`).
  static const startRoute = String.fromEnvironment('START_ROUTE');

  /// Mock runs only: `MockApiInterceptor` reads
  /// `assets/mock_api/<scenario>.<fixture>.json` before the default fixture
  /// (`--dart-define=MOCK_SCENARIO=orders_many`).
  static const mockScenario = String.fromEnvironment('MOCK_SCENARIO');

  static const _flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'development',
  );

  static Flavor get flavor => Flavor.values.byName(_flavor);

  static bool get isDevelopment => flavor == Flavor.development;

  static bool get isProduction => flavor == Flavor.production;
}
