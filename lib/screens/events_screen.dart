import 'dart:async';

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
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  AsyncValue<List<EventModel>>? _filteredEvents;
  int _requestToken = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  bool _hasActiveFilter(String category) =>
      _query.trim().isNotEmpty || category != EventCategory.all;

  Future<void> _runBackendSearch({required String category}) async {
    if (!_hasActiveFilter(category)) {
      if (mounted) {
        setState(() {
          _filteredEvents = null;
        });
      }
      return;
    }

    final token = ++_requestToken;
    setState(() {
      _filteredEvents = const AsyncLoading();
    });

    final result = await AsyncValue.guard(
      () => ref
          .read(eventProvider.notifier)
          .search(_query.trim(), category: category),
    );

    if (!mounted || token != _requestToken) return;
    setState(() {
      _filteredEvents = result;
    });
  }

  void _onSearchChanged(String value, String category) {
    setState(() {
      _query = value;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runBackendSearch(category: category);
    });
  }

  void _onCategorySelected(String category) {
    _debounce?.cancel();
    ref.read(selectedEventCategoryProvider.notifier).select(category);
    _runBackendSearch(category: category);
  }

  Future<void> _refresh(String category) async {
    if (_hasActiveFilter(category)) {
      await _runBackendSearch(category: category);
    } else {
      await ref.read(eventProvider.notifier).refresh();
    }
  }

  void _openEventDetails(int eventId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(eventId: eventId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = ref.watch(selectedEventCategoryProvider);
    ref.listen<String>(selectedEventCategoryProvider, (previous, next) {
      if (previous != next) {
        _runBackendSearch(category: next);
      }
    });

    final baseEvents = ref.watch(eventProvider);
    final activeEvents = _hasActiveFilter(category) && _filteredEvents != null
        ? _filteredEvents!
        : baseEvents;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search events',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _debounce?.cancel();
                        setState(() {
                          _query = '';
                        });
                        _runBackendSearch(category: category);
                      },
                    )
                  : null,
            ),
            onChanged: (value) => _onSearchChanged(value, category),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: EventCategory.browseFilters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final itemCategory = EventCategory.browseFilters[index];
              final isSelected = category == itemCategory;
              final scheme = Theme.of(context).colorScheme;

              return ChoiceChip(
                label: Text(itemCategory),
                selected: isSelected,
                selectedColor: scheme.primaryContainer,
                labelStyle: TextStyle(
                  color: isSelected
                      ? scheme.onPrimaryContainer
                      : scheme.secondary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => _onCategorySelected(itemCategory),
              );
            },
          ),
        ),
        Expanded(
          child: activeEvents.when(
            loading: () => const AppLoadingList(count: 5),
            error: (error, _) => RefreshIndicator(
              onRefresh: () => _refresh(category),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 60),
                  AppEmptyState(
                    title: 'Could not load events',
                    message: 'Pull down to try again.\n${error.toString()}',
                    icon: Icons.cloud_off_outlined,
                  ),
                ],
              ),
            ),
            data: (items) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${items.length} ${items.length == 1 ? 'event' : 'events'} found',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: items.isEmpty
                        ? RefreshIndicator(
                            onRefresh: () => _refresh(category),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 60),
                                AppEmptyState(
                                  title: 'No events found',
                                  message: 'Try another search or category.',
                                  icon: Icons.search_off,
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _refresh(category),
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                8,
                                20,
                                24,
                              ),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final event = items[index];
                                return EventCard(
                                  event: event,
                                  compact: true,
                                  onTap: () => _openEventDetails(event.id),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
