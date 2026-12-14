import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uems_flutter_3/apps/my_app.dart';

void main() {
  testWidgets('shows the NUM Events welcome experience', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('NUM Events'), findsNothing);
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
