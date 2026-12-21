import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/event_model.dart';
import '../services/api_event_service.dart';
import '../services/event_service.dart';
import 'admin_stats_provider.dart';

final eventServiceProvider = Provider<EventService>((ref) => ApiEventService());

final eventProvider = AsyncNotifierProvider<EventController, List<EventModel>>(
  EventController.new,
);

final eventDetailsProvider = FutureProvider.autoDispose.family<EventModel, int>(
  (ref, eventId) => ref.read(eventServiceProvider).getEventDetails(eventId),
);

final selectedEventCategoryProvider =
    NotifierProvider<SelectedEventCategoryController, String>(
      SelectedEventCategoryController.new,
    );

class SelectedEventCategoryController extends Notifier<String> {
  @override
  String build() => EventCategory.all;

  void select(String category) {
    state = category;
  }
}

class EventController extends AsyncNotifier<List<EventModel>> {
  EventService get _service => ref.read(eventServiceProvider);

  @override
  Future<List<EventModel>> build() => _service.getEvents();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.getEvents);
  }

  Future<List<EventModel>> search(String query, {String? category}) {
    return _service.searchEvents(query, category: category);
  }

  Future<EventModel> details(int eventId) {
    return _service.getEventDetails(eventId);
  }

  Future<EventModel> createEvent({
    required String title,
    required String category,
    required String description,
    required String date,
    required String startTime,
    required String endTime,
    required String location,
    required int seats,
    PickedEventImage? image,
  }) async {
    final created = await _service.createEvent(
      title: title,
      category: category,
      description: description,
      date: date,
      startTime: startTime,
      endTime: endTime,
      location: location,
      seats: seats,
      image: image,
    );
    await refresh();
    ref.invalidate(adminStatsProvider);
    return created;
  }

  Future<EventModel> updateEvent({
    required int eventId,
    required String title,
    required String category,
    required String description,
    required String date,
    required String startTime,
    required String endTime,
    required String location,
    required int seats,
    PickedEventImage? image,
  }) async {
    final updated = await _service.updateEvent(
      eventId: eventId,
      title: title,
      category: category,
      description: description,
      date: date,
      startTime: startTime,
      endTime: endTime,
      location: location,
      seats: seats,
      image: image,
    );
    await refresh();
    ref.invalidate(eventDetailsProvider(eventId));
    ref.invalidate(adminStatsProvider);
    return updated;
  }

  Future<void> deleteEvent(int eventId) async {
    await _service.deleteEvent(eventId);
    await refresh();
    ref.invalidate(eventDetailsProvider(eventId));
    ref.invalidate(adminStatsProvider);
  }
}
