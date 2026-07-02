/// Build-time environment flags (set via `--dart-define`).
///
/// Development:
///   flutter run --dart-define=API_BASE_URL=http://10.74.4.101:3000
///   flutter run --dart-define=API_HOST=10.0.2.2
///
/// Production package (installable APK — no flutter run):
///   .\\scripts\\build_release.ps1
abstract final class EnvConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Full API root, e.g. `https://api.yourdomain.com` or `http://10.74.4.101:3000`.
  /// Required for release builds (`kReleaseMode`).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Same as [apiBaseUrl] — set at build time for production packages.
  static const String productionApiUrl = apiBaseUrl;

  /// Optional host override for dev (e.g. `10.0.2.2` on Android emulator).
  static const String apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: '',
  );

  static const int apiPort = int.fromEnvironment(
    'API_PORT',
    defaultValue: 3000,
  );

  static const bool useLanHost = bool.fromEnvironment(
    'USE_LAN_HOST',
    defaultValue: false,
  );

  static bool get isDevelopment => appEnv == 'development';
  static bool get isProduction => appEnv == 'production' || appEnv == 'prod';
}
