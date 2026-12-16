import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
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
    final themeMode = ref.watch(themeProvider);
    return MaterialApp(
      title: 'NUM Events',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: appMessengerKey,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: themeMode,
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

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final containerColor =
        isDark ? AppColors.darkRoyalBlueContainer : AppColors.lightBlue;
    final onContainerColor =
        isDark ? AppColors.royalBlueSoft : AppColors.royalBlue;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.white;
    final backgroundColor =
        isDark ? AppColors.darkBackground : AppColors.pageBackground;
    final inkColor = isDark ? AppColors.darkInk : AppColors.ink;
    final secondaryColor = isDark ? AppColors.darkSlate : AppColors.slateGray;
    final mutedColor = isDark ? AppColors.darkMuted : AppColors.muted;
    final borderColor =
        isDark ? AppColors.darkBorder : AppColors.lightGrayBorder;
    final errorColor = isDark ? AppColors.darkDanger : AppColors.danger;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primaryColor,
      onPrimary: isDark ? AppColors.darkBackground : AppColors.white,
      primaryContainer: containerColor,
      onPrimaryContainer: onContainerColor,
      secondary: secondaryColor,
      onSecondary: isDark ? AppColors.darkBackground : AppColors.white,
      secondaryContainer: containerColor,
      onSecondaryContainer: onContainerColor,
      surface: surfaceColor,
      onSurface: inkColor,
      onSurfaceVariant: secondaryColor,
      outline: borderColor,
      error: errorColor,
      onError: AppColors.white,
    );

    final baseTheme = isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = baseTheme.textTheme.apply(
      bodyColor: secondaryColor,
      displayColor: inkColor,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: backgroundColor,
      textTheme: textTheme.copyWith(
        headlineLarge: TextStyle(
          fontSize: 34,
          height: 1.16,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          color: inkColor,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          height: 1.2,
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
          color: inkColor,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
          color: inkColor,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: inkColor,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: inkColor,
        ),
        bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: secondaryColor),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: secondaryColor,
        ),
        bodySmall: TextStyle(fontSize: 12, height: 1.35, color: mutedColor),
      ),
      iconTheme: IconThemeData(color: secondaryColor),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: surfaceColor,
        foregroundColor: inkColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: inkColor,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        hintStyle: TextStyle(color: mutedColor),
        labelStyle: TextStyle(color: secondaryColor),
        floatingLabelStyle: TextStyle(color: primaryColor),
        prefixIconColor: secondaryColor,
        suffixIconColor: secondaryColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: primaryColor,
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
          foregroundColor: primaryColor,
          backgroundColor: surfaceColor,
          side: BorderSide(color: borderColor),
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primaryColor),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: containerColor,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primaryColor
                : secondaryColor,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? primaryColor
                : secondaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceColor,
        selectedColor: containerColor,
        side: BorderSide(color: borderColor),
        labelStyle: TextStyle(color: secondaryColor),
        secondaryLabelStyle: TextStyle(color: primaryColor),
        iconTheme: IconThemeData(color: primaryColor),
      ),
      dividerTheme: DividerThemeData(color: borderColor),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? AppColors.darkSurfaceElevated : AppColors.royalBlue,
        contentTextStyle: const TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primaryColor,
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
