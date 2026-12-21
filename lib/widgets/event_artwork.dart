import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../apps/app_colors.dart';
import '../models/event_model.dart';

class EventArtwork extends StatelessWidget {
  const EventArtwork({
    super.key,
    required this.event,
    this.height = 120,
    this.showOverlays = false,
  });

  final EventModel event;
  final double height;
  final bool showOverlays;

  @override
  Widget build(BuildContext context) {
    final icon = _iconFor(event.category);
    final fallback = _FallbackArtwork(
      icon: icon,
      category: event.category,
      height: height,
    );
    final image = event.image.trim();
    final cover = image.isEmpty
        ? fallback
        : _ResilientNetworkImage(
            url: image,
            fallback: fallback,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: showOverlays
            ? Stack(
                fit: StackFit.expand,
                children: [
                  cover,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.royalBlueDark.withValues(alpha: .2),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : cover,
      ),
    );
  }

  IconData _iconFor(String category) {
    return switch (category) {
      EventCategory.technology => Icons.code_rounded,
      EventCategory.education => Icons.menu_book_rounded,
      EventCategory.workshop => Icons.handyman_rounded,
      EventCategory.seminar => Icons.record_voice_over_rounded,
      EventCategory.sports ||
      EventCategory.competition => Icons.emoji_events_rounded,
      EventCategory.career => Icons.work_outline_rounded,
      EventCategory.others ||
      EventCategory.universityActivities => Icons.groups_rounded,
      _ => Icons.event_rounded,
    };
  }
}

/// Loads event poster images reliably across Web, Android Emulator, and devices.
///
/// For local Laravel backend images on native platforms (`!kIsWeb`), downloads
/// the bytes via `package:http` with `Accept-Encoding: identity` and
/// `Connection: close`, caches them in memory, and renders via `Image.memory`
/// (avoiding `Image.network` + `php artisan serve` `Connection closed while
/// receiving data` issues on the Android Emulator `10.0.2.2` proxy).
class _ResilientNetworkImage extends StatefulWidget {
  const _ResilientNetworkImage({
    required this.url,
    required this.fallback,
  });

  final String url;
  final Widget fallback;

  @override
  State<_ResilientNetworkImage> createState() => _ResilientNetworkImageState();
}

class _ResilientNetworkImageState extends State<_ResilientNetworkImage> {
  static final Map<String, Uint8List> _memoryCache = {};
  static final Map<String, Future<Uint8List?>> _inFlight = {};

  Uint8List? _bytes;
  bool _loading = false;
  bool _failed = false;

  bool get _isLocalBackendImage {
    final uri = Uri.tryParse(widget.url);
    if (uri == null) return false;
    final isLocalHost =
        uri.host == '10.0.2.2' ||
        uri.host == '127.0.0.1' ||
        uri.host == 'localhost';
    final isMediaPath =
        uri.path.contains('/api/media/') || uri.path.contains('/storage/');
    return isLocalHost || isMediaPath;
  }

  @override
  void initState() {
    super.initState();
    _startLoadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _ResilientNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = null;
      _loading = false;
      _failed = false;
      _startLoadIfNeeded();
    }
  }

  void _startLoadIfNeeded() {
    if (kIsWeb || !_isLocalBackendImage) return;

    final url = widget.url.trim();
    final cached = _memoryCache[url];
    if (cached != null && cached.isNotEmpty) {
      _bytes = cached;
      _loading = false;
      _failed = false;
      return;
    }

    _loading = true;
    _failed = false;

    final future = _inFlight.putIfAbsent(url, () => _fetchBytes(url));
    future.then((result) {
      _inFlight.remove(url);
      if (!mounted || widget.url.trim() != url) return;
      setState(() {
        _loading = false;
        if (result != null && result.isNotEmpty) {
          _memoryCache[url] = result;
          _bytes = result;
          _failed = false;
        } else {
          _failed = true;
        }
      });
    });
  }

  static List<String> _buildCandidates(String primary) {
    final list = <String>[];
    if (primary.contains('/api/media/')) {
      list.add(primary.replaceFirst('/api/media/', '/storage/'));
    }
    if (!list.contains(primary)) {
      list.add(primary);
    }
    return list;
  }

  static Future<Uint8List?> _fetchBytes(String primaryUrl) async {
    final uri = Uri.tryParse(primaryUrl);
    if (uri == null) return null;

    // On Android Emulator with `php artisan serve`, single-shot downloads
    // larger than ~64 KB can fail in Dart HttpClient with
    // "Connection closed while receiving data". Fetch `/api/media/...` in
    // small HTTP 206 Range chunks first for rock-solid reliability.
    if (uri.path.contains('/api/media/')) {
      final chunked = await _fetchInChunks(uri);
      if (chunked != null && chunked.isNotEmpty) {
        return chunked;
      }
    }

    final candidates = _buildCandidates(primaryUrl);
    for (final url in candidates) {
      final candidateUri = Uri.tryParse(url);
      if (candidateUri == null) continue;

      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final response = await http
              .get(
                candidateUri,
                headers: const {
                  'Accept-Encoding': 'identity',
                  'Connection': 'close',
                  'Accept': 'image/*,*/*;q=0.8',
                },
              )
              .timeout(const Duration(seconds: 15));

          if (response.statusCode >= 200 &&
              response.statusCode < 300 &&
              response.bodyBytes.isNotEmpty) {
            return response.bodyBytes;
          }

          debugPrint(
            'EventArtwork failed to load "$url": HTTP ${response.statusCode}',
          );
          if (response.statusCode == 404 || response.statusCode == 403) {
            break;
          }
        } catch (error) {
          debugPrint(
            'EventArtwork failed to load "$url" (attempt ${attempt + 1}): $error',
          );
        }
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    return null;
  }

  static Future<Uint8List?> _fetchInChunks(Uri uri) async {
    const chunkSize = 32768; // 32 KB per request
    final buffer = BytesBuilder(copy: false);
    var offset = 0;
    int? totalLength;

    while (true) {
      final end = offset + chunkSize - 1;
      http.Response response;
      try {
        response = await http
            .get(
              uri,
              headers: {
                'Range': 'bytes=$offset-$end',
                'Accept-Encoding': 'identity',
                'Connection': 'close',
                'Accept': 'image/*,*/*;q=0.8',
              },
            )
            .timeout(const Duration(seconds: 15));
      } catch (error) {
        debugPrint(
          'EventArtwork chunk fetch failed "$uri" @ $offset: $error',
        );
        return null;
      }

      if (response.statusCode == 404 || response.statusCode == 403) {
        debugPrint('EventArtwork failed to load "$uri": HTTP ${response.statusCode}');
        return null;
      }

      if (response.statusCode == 200 && offset == 0) {
        return response.bodyBytes.isNotEmpty ? response.bodyBytes : null;
      }

      if (response.statusCode != 206 || response.bodyBytes.isEmpty) {
        debugPrint(
          'EventArtwork unexpected chunk status ${response.statusCode} for "$uri"',
        );
        return null;
      }

      buffer.add(response.bodyBytes);
      offset += response.bodyBytes.length;

      final contentRange = response.headers['content-range'];
      if (contentRange != null) {
        final slash = contentRange.lastIndexOf('/');
        if (slash != -1 && slash + 1 < contentRange.length) {
          totalLength = int.tryParse(contentRange.substring(slash + 1).trim());
        }
      }

      if (totalLength != null && offset >= totalLength) {
        break;
      }
      if (totalLength == null && response.bodyBytes.length < chunkSize) {
        break;
      }
    }

    final bytes = buffer.takeBytes();
    return bytes.isNotEmpty ? bytes : null;
  }

  @override
  Widget build(BuildContext context) {
    // External URLs (e.g. Unsplash) and Flutter Web use standard Image.network.
    if (kIsWeb || !_isLocalBackendImage) {
      final currentUrl = widget.url.trim();
      return Image.network(
        currentUrl,
        key: ValueKey(currentUrl),
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Stack(
            fit: StackFit.expand,
            children: [
              widget.fallback,
              const Center(child: CircularProgressIndicator()),
            ],
          );
        },
        errorBuilder: (context, error, stackTrace) {
          debugPrint('EventArtwork failed to load "$currentUrl": $error');
          return widget.fallback;
        },
      );
    }

    if (_bytes != null && _bytes!.isNotEmpty) {
      return Image.memory(
        _bytes!,
        key: ValueKey(widget.url),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    }

    if (_loading && !_failed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.fallback,
          const Center(child: CircularProgressIndicator()),
        ],
      );
    }

    return widget.fallback;
  }
}

class _FallbackArtwork extends StatelessWidget {
  const _FallbackArtwork({
    required this.icon,
    required this.category,
    required this.height,
  });
  final IconData icon;
  final String category;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = switch (category) {
      EventCategory.sports || EventCategory.competition => const [
        Color(0xFF1D4ED8),
        Color(0xFF0F766E),
      ],
      EventCategory.seminar || EventCategory.career => const [
        Color(0xFF4338CA),
        Color(0xFF1E40AF),
      ],
      EventCategory.workshop || EventCategory.technology => const [
        Color(0xFF2563EB),
        Color(0xFF0E7490),
      ],
      _ => const [Color(0xFF1E40AF), Color(0xFF4F46E5)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            bottom: -20,
            child: Icon(
              icon,
              size: height * .88,
              color: AppColors.white.withValues(alpha: .18),
            ),
          ),
          Positioned(
            left: 26,
            bottom: 20,
            child: Icon(
              icon,
              size: height * .3,
              color: AppColors.white.withValues(alpha: .9),
            ),
          ),
        ],
      ),
    );
  }
}
