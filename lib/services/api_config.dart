import 'package:flutter/foundation.dart';

/// Central API base URL and media URL resolution for the NUM Events backend.
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Default API port used by `php artisan serve`.
  static const int defaultPort = 8000;

  /// Resolves the Laravel REST API base URL for the active Flutter runtime.
  ///
  /// Override at build/run time for physical devices or staging servers via:
  /// `--dart-define=API_BASE_URL=http://<host-ip>:8000/api`
  static String get baseUrl {
    final configured = _envBaseUrl.trim();
    if (configured.isNotEmpty) {
      return configured.endsWith('/')
          ? configured.substring(0, configured.length - 1)
          : configured;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$defaultPort/api';
    }

    return 'http://127.0.0.1:$defaultPort/api';
  }

  /// Scheme + authority (e.g. `http://10.0.2.2:8000`) derived from [baseUrl].
  static String get baseOrigin {
    final uri = Uri.parse(baseUrl);
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  /// Normalizes backend image URLs so local `storage/...` assets remain
  /// reachable from emulators and physical devices.
  static String resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('assets/')) return trimmed;

    final originUri = Uri.parse(baseOrigin);

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed == null) return trimmed;
      if (parsed.host == '127.0.0.1' || parsed.host == 'localhost') {
        return parsed
            .replace(
              scheme: originUri.scheme,
              host: originUri.host,
              port: originUri.hasPort ? originUri.port : null,
            )
            .toString();
      }
      return trimmed;
    }

    if (trimmed.startsWith('/')) {
      return '$baseOrigin$trimmed';
    }
    if (trimmed.startsWith('storage/')) {
      return '$baseOrigin/$trimmed';
    }
    return '$baseOrigin/storage/$trimmed';
  }
}
