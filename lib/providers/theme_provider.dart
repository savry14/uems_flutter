import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and exposes the user's selected [ThemeMode] across launches.
final themeProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);

class ThemeController extends Notifier<ThemeMode> {
  static const String _themeModeKey = 'num_events_theme_mode_v1';

  @override
  ThemeMode build() {
    unawaited(_restoreThemeMode());
    // Use Light Mode until a previously saved user selection is restored.
    return ThemeMode.light;
  }

  Future<void> _restoreThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_themeModeKey);
      if (saved == null) return;

      final restored = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
      if (restored != null && state != restored) {
        state = restored;
      }
    } catch (_) {
      // Ignore storage lookup errors (e.g. unmocked platform channels in tests).
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, mode.name);
    } catch (_) {
      // Keep in-memory state updated even if persistence is unavailable.
    }
  }

  /// Returns whether dark appearance is effectively active for [mode]
  /// given the current [platformBrightness].
  static bool isDarkMode(
    ThemeMode mode, {
    required Brightness platformBrightness,
  }) {
    return switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
  }

  Future<void> toggleDarkMode(bool enabled) {
    return setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark] based on the
  /// effective brightness of the current [state] and [platformBrightness].
  Future<void> toggleBrightness(Brightness platformBrightness) {
    final isCurrentlyDark = isDarkMode(
      state,
      platformBrightness: platformBrightness,
    );
    return toggleDarkMode(!isCurrentlyDark);
  }
}
