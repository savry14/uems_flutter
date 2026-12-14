
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/event_model.dart';
import '../providers/event_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_card.dart';
import 'event_details_screen.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String _query = '';
  String _category = EventCategory.all;

  // Search and filter events
  List<EventModel> _filterEvents(List<EventModel> events) {
    final search = _query.trim().toLowerCase();

    return events.where((event) {
      final matchesCategory =
          _category == EventCategory.all ||
          event.category == _category;

      final matchesSearch =
          search.isEmpty ||
          event.title.toLowerCase().contains(search) ||
          event.location.toLowerCase().contains(search);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  // Open event details
  void _openEventDetails(int eventId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(
          eventId: eventId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventProvider);

    return events.when(
      // Loading state
      loading: () => const AppLoadingList(count: 5),

      // Error state
      error: (error, stackTrace) {
        return AppEmptyState(
          title: 'Could not load events',
          message: 'Pull down to try again.\n${error.toString()}',
          icon: Icons.cloud_off_outlined,
        );
      },

      // Success state
      data: (items) {
        final visibleEvents = _filterEvents(items);

        return Column(
          children: [
            // Search field
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                10,
                20,
                0,
              ),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search events or locations',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    _query = value;
                  });
                },
              ),
            ),

            const SizedBox(height: 12),

            // Category filters
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: EventCategory.browseFilters.length,
                separatorBuilder: (_, __) {
                  return const SizedBox(width: 8);
                },
                itemBuilder: (context, index) {
                  final category =
                      EventCategory.browseFilters[index];
                  final isSelected = _category == category;
                  final scheme = Theme.of(context).colorScheme;

                  return ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    selectedColor: scheme.primaryContainer,
                    labelStyle: TextStyle(
                      color: isSelected ? scheme.primary : scheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _category = category;
                      });
                    },
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${visibleEvents.length} ${visibleEvents.length == 1 ? 'event' : 'events'} found',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Events list
            Expanded(
              child: visibleEvents.isEmpty
                  ? const AppEmptyState(
                      title: 'No events found',
                      message: 'Try another search or category.',
                      icon: Icons.search_off,
                    )
                  : RefreshIndicator(
                      onRefresh: () {
                        return ref
                            .read(eventProvider.notifier)
                            .refresh();
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          24,
                        ),
                        itemCount: visibleEvents.length,
                        separatorBuilder: (_, __) {
                          return const SizedBox(height: 12);
                        },
                        itemBuilder: (context, index) {
                          final event = visibleEvents[index];

                          return EventCard(
                            event: event,
                            compact: true,
                            onTap: () {
                              _openEventDetails(event.id);
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
