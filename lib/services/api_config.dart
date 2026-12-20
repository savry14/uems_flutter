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

  /// Normalizes backend media URLs so they remain reachable from emulators,
  /// physical devices, and Flutter Web.
  static String resolveMediaUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';

    final originUri = Uri.parse(baseOrigin);

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed == null) return '';
      if (parsed.host == '127.0.0.1' || parsed.host == 'localhost') {
        final rewritten = parsed
            .replace(
              scheme: originUri.scheme,
              host: originUri.host,
              port: originUri.hasPort ? originUri.port : null,
            );
        return _isBackendMediaUrl(rewritten, originUri)
            ? rewritten.toString()
            : '';
      }
      return _isBackendMediaUrl(parsed, originUri) ? parsed.toString() : '';
    }

    final path = trimmed.replaceFirst(RegExp(r'^/+'), '');
    // Laravel persists relative paths on its public disk. Be tolerant of
    // legacy `storage/` responses, but always use the CORS-enabled API route.
    final publicPath = path.startsWith('public/storage/')
        ? path.substring('public/'.length)
        : path;
    final relativePath = publicPath.startsWith('storage/')
        ? publicPath.substring('storage/'.length)
        : publicPath;
    if (!_isAllowedMediaPath(relativePath)) return '';
    return '$baseOrigin/api/media/$relativePath';
  }

  static bool _isBackendMediaUrl(Uri url, Uri backendOrigin) {
    final sameOrigin = url.scheme == backendOrigin.scheme &&
        url.host.toLowerCase() == backendOrigin.host.toLowerCase() &&
        url.port == backendOrigin.port;
    if (!sameOrigin) return false;

    final path = url.path;
    return _isAllowedMediaPath(_pathAfterPrefix(path, '/api/media/')) ||
        _isAllowedMediaPath(_pathAfterPrefix(path, '/storage/'));
  }

  static String _pathAfterPrefix(String path, String prefix) {
    return path.startsWith(prefix) ? path.substring(prefix.length) : '';
  }

  static bool _isAllowedMediaPath(String path) {
    return path.startsWith('events/') || path.startsWith('profile_pictures/');
  }
}
