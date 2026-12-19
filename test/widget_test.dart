import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/apps/my_app.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/services/auth_service.dart';

void main() {
  testWidgets('shows the NUM Events welcome experience', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(
            MockAuthService(networkDelay: Duration.zero),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NUM Events'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/num_campus_bg.jpg',
      ),
      findsOneWidget,
    );
    expect(find.text('Log in to continue'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });
}
