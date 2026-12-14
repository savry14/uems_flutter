import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_colors.dart';
import '../providers/auth_provider.dart';
import '../screens/home_screen.dart';
import '../screens/welcome_screen.dart';
import '../widgets/branding.dart';

/// Allows user-feedback messages to survive navigation between screens.
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return MaterialApp(
      title: 'NUM Events',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: appMessengerKey,
      theme: _theme(),
      home: auth.when(
        loading: () => const _LaunchScreen(),
        error: (error, _) => _LaunchError(
          message: error.toString(),
          onRetry: () => ref.read(authProvider.notifier).restoreSession(),
        ),
        data: (user) =>
            user == null ? const WelcomeScreen() : const HomeScreen(),
      ),
    );
  }

  ThemeData _theme() {
    const scheme = ColorScheme.light(
      primary: AppColors.royalBlue,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.lightBlue,
      onPrimaryContainer: AppColors.royalBlue,
      secondary: AppColors.slateGray,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.lightBlue,
      onSecondaryContainer: AppColors.royalBlue,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      outline: AppColors.lightGrayBorder,
      error: AppColors.danger,
    );
    final textTheme = ThemeData.light().textTheme.apply(
      bodyColor: AppColors.slateGray,
      displayColor: AppColors.ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.pageBackground,
      textTheme: textTheme.copyWith(
        headlineLarge: const TextStyle(
          fontSize: 34,
          height: 1.16,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          color: AppColors.ink,
        ),
        headlineMedium: const TextStyle(
          fontSize: 28,
          height: 1.2,
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
          color: AppColors.ink,
        ),
        headlineSmall: const TextStyle(
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
          color: AppColors.ink,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
        titleMedium: const TextStyle(
          fontSize: 16,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        bodyLarge: const TextStyle(fontSize: 16, height: 1.5),
        bodyMedium: const TextStyle(fontSize: 14, height: 1.45),
        bodySmall: const TextStyle(fontSize: 12, height: 1.35),
      ),
      iconTheme: const IconThemeData(color: AppColors.slateGray),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.lightGrayBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        hintStyle: const TextStyle(color: AppColors.muted),
        labelStyle: const TextStyle(color: AppColors.slateGray),
        floatingLabelStyle: const TextStyle(color: AppColors.royalBlue),
        prefixIconColor: AppColors.slateGray,
        suffixIconColor: AppColors.slateGray,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.lightGrayBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.lightGrayBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.royalBlue,
            width: 2,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.royalBlue,
          foregroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.royalBlue,
          backgroundColor: AppColors.white,
          side: const BorderSide(color: AppColors.lightGrayBorder),
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.royalBlue),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.lightBlue,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.royalBlue
                : AppColors.slateGray,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.royalBlue
                : AppColors.slateGray,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.lightBlue,
        side: const BorderSide(color: AppColors.lightGrayBorder),
        labelStyle: const TextStyle(color: AppColors.slateGray),
        secondaryLabelStyle: const TextStyle(color: AppColors.royalBlue),
        iconTheme: const IconThemeData(color: AppColors.royalBlue),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.lightGrayBorder),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.lightGrayBorder),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.royalBlue,
        contentTextStyle: TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.royalBlue,
      ),
    );
  }
}

class _LaunchScreen extends StatelessWidget {
  const _LaunchScreen();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NumBrand(),
          SizedBox(height: 28),
          SizedBox(width: 26, height: 26, child: CircularProgressIndicator()),
        ],
      ),
    ),
  );
}

class _LaunchError extends StatelessWidget {
  const _LaunchError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 48),
                const SizedBox(height: 12),
                Text('Unable to start NUM Events', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
