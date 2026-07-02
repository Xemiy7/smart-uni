import 'package:flutter/foundation.dart';

import 'env_config.dart';

/// Resolves the SmartUni REST API base URL for the current platform and build.
abstract final class ApiConfig {
  static const int defaultPort = 3000;

  /// IPv4 of your dev machine on the local network (`ipconfig` → Wi‑Fi).
  /// Run `.\scripts\update_dev_ip.ps1` when your router assigns a new address.
  static const String devMachineLanHost = '10.74.4.101';

  /// Loopback alias used by the Android emulator to reach the host machine.
  static const String androidEmulatorHost = '10.0.2.2';

  static const String localHost = 'localhost';

  /// Resolved API root, without a trailing slash.
  static String get baseUrl {
    final override = EnvConfig.apiBaseUrl.trim();
    if (override.isNotEmpty) {
      return _normalizeBaseUrl(override);
    }

    // Release / production builds always use the baked-in production URL.
    if (kReleaseMode || EnvConfig.isProduction) {
      final production = EnvConfig.productionApiUrl.trim();
      if (production.isEmpty) {
        throw StateError(
          'Production API URL is not configured. Rebuild with:\n'
          '  flutter build apk --release --dart-define=API_BASE_URL=https://your-api.com\n'
          'Or run .\\scripts\\build_release.ps1 after setting config\\production.env',
        );
      }
      return _normalizeBaseUrl(production);
    }

    final port = EnvConfig.apiPort;
    final host = EnvConfig.apiHost.trim().isNotEmpty
        ? EnvConfig.apiHost.trim()
        : _resolveDevHostForPlatform();

    return 'http://$host:$port';
  }

  static String _resolveDevHostForPlatform() {
    // Use 127.0.0.1 on web — "localhost" often resolves to IPv6 (::1) and can
    // hit another service on the same port (e.g. a Next.js dev server).
    if (kIsWeb) {
      return '127.0.0.1';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (EnvConfig.apiHost.trim().isNotEmpty) {
          return EnvConfig.apiHost.trim();
        }
        return devMachineLanHost;
      case TargetPlatform.iOS:
        return EnvConfig.useLanHost ? devMachineLanHost : localHost;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
        return localHost;
      case TargetPlatform.fuchsia:
        return devMachineLanHost;
    }
  }

  static String _normalizeBaseUrl(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
}
