import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uems_flutter_3/models/event_model.dart';
import 'package:uems_flutter_3/widgets/event_artwork.dart';
import 'package:uems_flutter_3/widgets/event_card.dart';

void main() {
  final sampleEvent = EventModel(
    id: 2,
    title: 'AI & Data Science Seminar',
    category: EventCategory.career,
    description: 'Explore career pathways in applied AI and analytics.',
    image: 'assets/images/event_ai_career_seminar.png',
    date: DateTime.now().add(const Duration(days: 7)),
    startTime: '02:00 PM',
    endTime: '04:30 PM',
    location: 'NUM Main Auditorium',
    capacity: 150,
    registeredCount: 112,
    isFeatured: true,
  );

  for (final compact in [false, true]) {
    testWidgets(
      '${compact ? 'compact' : 'standard'} EventCard omits category badge and image overlays',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EventCard(
                event: sampleEvent,
                compact: compact,
                onTap: () {},
              ),
            ),
          ),
        );

        // Category badge must not appear anywhere on the card.
        expect(find.text(EventCategory.career), findsNothing);

        // EventArtwork renders clean image without overlay Stack/Positioned/DecoratedBox.
        final artworkFinder = find.byType(EventArtwork);
        expect(artworkFinder, findsOneWidget);
        expect(
          find.descendant(of: artworkFinder, matching: find.byType(Positioned)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: artworkFinder,
            matching: find.byType(DecoratedBox),
          ),
          findsNothing,
        );

        // Preserves rounded corners and image size.
        final clip = tester.widget<ClipRRect>(
          find.descendant(
            of: artworkFinder,
            matching: find.byType(ClipRRect),
          ),
        );
        expect(clip.borderRadius, BorderRadius.circular(18));

        final artworkSize = tester.getSize(artworkFinder);
        expect(artworkSize.height, compact ? 116 : 130);
        if (compact) {
          expect(artworkSize.width, 108);
        }

        // Keeps title, date, location, available spots, and navigation arrow.
        expect(find.text(sampleEvent.title), findsOneWidget);
        expect(
          find.text('${sampleEvent.shortDate} · ${sampleEvent.startTime}'),
          findsOneWidget,
        );
        expect(find.text(sampleEvent.location), findsOneWidget);
        expect(find.text('38 spots left'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
      },
    );
  }
}
