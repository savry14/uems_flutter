import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/event_model.dart';
import '../services/event_service.dart';

final eventServiceProvider = Provider<EventService>((ref) => MockEventService());

final eventProvider = AsyncNotifierProvider<EventController, List<EventModel>>(
  EventController.new,
);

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
}
