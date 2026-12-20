import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/apps/app_colors.dart';
import 'package:uems_flutter_3/apps/my_app.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/notification_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/providers/theme_provider.dart';
import 'package:uems_flutter_3/screens/home_screen.dart';
import 'package:uems_flutter_3/screens/profile_screen.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/notification_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';
import 'package:uems_flutter_3/widgets/theme_toggle_button.dart';

Future<ProviderContainer> _createAuthenticatedContainer() async {
  final authService = MockAuthService(networkDelay: Duration.zero);
  await authService.login(
    email: 'sokha.chan@num.edu.kh',
    password: 'password123',
  );
  final eventService = MockEventService(networkDelay: Duration.zero);
  final registrationService = MockRegistrationService(
    eventService: eventService,
    networkDelay: Duration.zero,
  );
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(authService),
      eventServiceProvider.overrideWithValue(eventService),
      registrationServiceProvider.overrideWithValue(registrationService),
      notificationServiceProvider.overrideWithValue(LocalNotificationService()),
    ],
  );
  await container.read(authProvider.future);
  await container.read(eventProvider.future);
  await container.read(registrationProvider.future);
  await container.read(notificationProvider.future);
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('theme provider persistence', () {
    test('defaults to light and persists/restores saved theme mode', () async {
      final firstContainer = ProviderContainer();
      addTearDown(firstContainer.dispose);

      expect(firstContainer.read(themeProvider), ThemeMode.light);

      await firstContainer.read(themeProvider.notifier).setThemeMode(ThemeMode.dark);
      expect(firstContainer.read(themeProvider), ThemeMode.dark);

      final secondContainer = ProviderContainer();
      addTearDown(secondContainer.dispose);
      secondContainer.read(themeProvider);
      await Future<void>.delayed(Duration.zero);

      expect(secondContainer.read(themeProvider), ThemeMode.dark);

      await secondContainer.read(themeProvider.notifier).setThemeMode(ThemeMode.light);
      final thirdContainer = ProviderContainer();
      addTearDown(thirdContainer.dispose);
      thirdContainer.read(themeProvider);
      await Future<void>.delayed(Duration.zero);

      expect(thirdContainer.read(themeProvider), ThemeMode.light);
    });

    test('toggleBrightness switches based on effective brightness and persists', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Default is light; toggling switches to dark.
      expect(container.read(themeProvider), ThemeMode.light);
      await container
          .read(themeProvider.notifier)
          .toggleBrightness(Brightness.light);
      expect(container.read(themeProvider), ThemeMode.dark);

      // From dark -> switches to light.
      await container
          .read(themeProvider.notifier)
          .toggleBrightness(Brightness.light);
      expect(container.read(themeProvider), ThemeMode.light);

      // Reset to system; with dark platform brightness -> switches to light.
      await container.read(themeProvider.notifier).setThemeMode(ThemeMode.system);
      await container
          .read(themeProvider.notifier)
          .toggleBrightness(Brightness.dark);
      expect(container.read(themeProvider), ThemeMode.light);

      // Verify persistence in a fresh container.
      final restoredContainer = ProviderContainer();
      addTearDown(restoredContainer.dispose);
      restoredContainer.read(themeProvider);
      await Future<void>.delayed(Duration.zero);
      expect(restoredContainer.read(themeProvider), ThemeMode.light);
    });
  });

  group('light and dark mode UI', () {
    testWidgets('configures exact Light and Dark theme colors on MyApp', (tester) async {
      final container = await _createAuthenticatedContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);

      final light = app.theme!;
      expect(light.colorScheme.primary, const Color(0xFF1E40AF));
      expect(light.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
      expect(light.colorScheme.secondary, const Color(0xFF475569));

      final dark = app.darkTheme!;
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0F172A));
      expect(dark.colorScheme.surface, const Color(0xFF1E293B));
      expect(dark.cardTheme.color, const Color(0xFF1E293B));
      expect(dark.colorScheme.primary, const Color(0xFF1E40AF));
      expect(dark.colorScheme.onSurface, const Color(0xFFF8FAFC));
      expect(dark.colorScheme.secondary, const Color(0xFF94A3B8));
      expect(dark.colorScheme.outline, const Color(0xFF334155));
    });

    testWidgets(
      'switches Light, Dark, and System Default immediately from ProfileScreen',
      (tester) async {
        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Profile tab.
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);

        // Scroll down ProfileScreen (uses ListView with eager children) so Appearance options are centered.
        final profileScrollable = find.descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        );
        await tester.drag(profileScrollable, const Offset(0, -350));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();

        expect(container.read(themeProvider), ThemeMode.dark);
        var materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(materialApp.themeMode, ThemeMode.dark);

        final homeContext = tester.element(find.byType(HomeScreen));
        expect(Theme.of(homeContext).brightness, Brightness.dark);
        expect(
          Theme.of(homeContext).scaffoldBackgroundColor,
          AppColors.darkBackground,
        );

        // Switch to Light immediately without restart.
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        expect(container.read(themeProvider), ThemeMode.light);
        materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(materialApp.themeMode, ThemeMode.light);
        expect(Theme.of(homeContext).brightness, Brightness.light);
        expect(Theme.of(homeContext).scaffoldBackgroundColor, AppColors.white);

        // Switch to System Default and verify it follows platformBrightness.
        await tester.tap(find.text('System Default'));
        await tester.pumpAndSettle();
        expect(container.read(themeProvider), ThemeMode.system);

        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await tester.pumpAndSettle();
        expect(Theme.of(homeContext).brightness, Brightness.dark);
      },
    );

    testWidgets(
      'renders all main tabs and notifications screen cleanly in dark mode',
      (tester) async {
        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);
        await container.read(themeProvider.notifier).setThemeMode(ThemeMode.dark);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final tab in ['Events', 'Registered', 'Profile', 'Home']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await tester.tap(find.byTooltip('Notifications'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AppBar toggle shows opposite-mode icon and switches Light/Dark immediately',
      (tester) async {
        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);
        await container.read(themeProvider.notifier).setThemeMode(ThemeMode.light);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final appBarFinder = find.byType(AppBar);
        final toggleFinder = find.descendant(
          of: appBarFinder,
          matching: find.byType(ThemeToggleButton),
        );
        expect(toggleFinder, findsOneWidget);

        // Light Mode active -> displays Moon icon to switch to Dark Mode.
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.dark_mode_outlined),
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('Switch to dark mode'), findsOneWidget);

        // Tapping switches immediately to Dark Mode and displays Sun icon.
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(container.read(themeProvider), ThemeMode.dark);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        final homeContext = tester.element(find.byType(HomeScreen));
        expect(Theme.of(homeContext).brightness, Brightness.dark);
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.light_mode_outlined),
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('Switch to light mode'), findsOneWidget);

        // Persisted across restart.
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('num_events_theme_mode_v1'), 'dark');

        // Tapping again from another tab switches back to Light Mode.
        await tester.tap(find.text('Events'));
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();

        expect(container.read(themeProvider), ThemeMode.light);
        expect(Theme.of(homeContext).brightness, Brightness.light);
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.dark_mode_outlined),
          ),
          findsOneWidget,
        );
        expect(prefs.getString('num_events_theme_mode_v1'), 'light');
      },
    );

    testWidgets(
      'AppBar toggle respects System Default brightness and syncs with Profile',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);
        await container
            .read(themeProvider.notifier)
            .setThemeMode(ThemeMode.system);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final toggleFinder = find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(ThemeToggleButton),
        );

        // System Default with light platform brightness -> Moon icon.
        expect(container.read(themeProvider), ThemeMode.system);
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.dark_mode_outlined),
          ),
          findsOneWidget,
        );

        // System switches to dark -> AppBar automatically displays Sun icon.
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.light_mode_outlined),
          ),
          findsOneWidget,
        );

        // Tapping while System Default is dark switches immediately to Light Mode.
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();
        expect(container.read(themeProvider), ThemeMode.light);
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.dark_mode_outlined),
          ),
          findsOneWidget,
        );

        // Navigate to Profile and confirm Appearance selector reflects Light
        // and still allows switching back to System Default.
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        final profileScrollable = find.descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        );
        await tester.drag(profileScrollable, const Offset(0, -350));
        await tester.pumpAndSettle();

        await tester.tap(find.text('System Default'));
        await tester.pumpAndSettle();
        expect(container.read(themeProvider), ThemeMode.system);
        expect(
          find.descendant(
            of: toggleFinder,
            matching: find.byIcon(Icons.light_mode_outlined),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AppBar with theme toggle and notification badge lays out cleanly on 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final tab in ['Events', 'Registered', 'Profile', 'Home']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
