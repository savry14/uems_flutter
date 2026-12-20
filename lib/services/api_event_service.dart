import '../models/event_model.dart';
import 'api_client.dart';
import 'event_service.dart';

/// REST API implementation of [EventService] backed by Laravel (`/api/events`).
class ApiEventService implements EventService {
  ApiEventService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  static const int _pageSize = 50;

  @override
  Future<List<EventModel>> getEvents() async {
    try {
      final eventsFuture = _fetchPagedEvents();
      final featuredIdsFuture = _fetchFeaturedIdsSafely();
      final results = await Future.wait<Object>([
        eventsFuture,
        featuredIdsFuture,
      ]);

      final events = results[0] as List<EventModel>;
      final featuredIds = results[1] as Set<int>;
      if (featuredIds.isEmpty) {
        return List<EventModel>.unmodifiable(events);
      }

      return List<EventModel>.unmodifiable(
        events.map(
          (event) => featuredIds.contains(event.id)
              ? event.copyWith(isFeatured: true)
              : event,
        ),
      );
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
  Future<List<EventModel>> getFeaturedEvents() async {
    try {
      final response = await _apiClient.get('/events/featured');
      final rawList = _extractEventList(response);
      return List<EventModel>.unmodifiable(
        rawList.map(
          (json) => EventModel.fromJson(json).copyWith(isFeatured: true),
        ),
      );
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
  Future<List<EventModel>> searchEvents(
    String query, {
    String? category,
  }) async {
    try {
      final events = await _fetchPagedEvents(
        search: query,
        category: category,
      );
      return List<EventModel>.unmodifiable(events);
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
  Future<List<EventModel>> filterByCategory(String category) {
    return searchEvents('', category: category);
  }

  @override
  Future<EventModel> getEventDetails(int eventId) async {
    try {
      final response = await _apiClient.get('/events/$eventId');
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const EventException('Invalid event details response.');
      }
      return EventModel.fromJson(data);
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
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
    try {
      final Map<String, dynamic> response;
      if (image != null && image.bytes.isNotEmpty) {
        response = await _apiClient.postMultipart(
          '/events',
          fields: {
            'title': title.trim(),
            'category': category,
            'description': description.trim(),
            'date': date.trim(),
            'start_time': startTime.trim(),
            'end_time': endTime.trim(),
            'location': location.trim(),
            'seats': '$seats',
          },
          fileField: 'image',
          fileBytes: image.bytes,
          fileName: image.fileName,
        );
      } else {
        response = await _apiClient.post(
          '/events',
          body: {
            'title': title.trim(),
            'category': category,
            'description': description.trim(),
            'date': date.trim(),
            'start_time': startTime.trim(),
            'end_time': endTime.trim(),
            'location': location.trim(),
            'seats': seats,
          },
        );
      }

      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const EventException('Invalid create event response.');
      }
      return EventModel.fromJson(data);
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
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
    try {
      final Map<String, dynamic> response;
      if (image != null && image.bytes.isNotEmpty) {
        response = await _apiClient.postMultipart(
          '/events/$eventId',
          fields: {
            // PHP only parses multipart request bodies for POST requests.
            // Laravel honours this standard method override before route
            // matching, so a resource PUT route still receives the uploaded
            // file through $request->file('image').
            '_method': 'PUT',
            'title': title.trim(),
            'category': category,
            'description': description.trim(),
            'date': date.trim(),
            'start_time': startTime.trim(),
            'end_time': endTime.trim(),
            'location': location.trim(),
            'seats': '$seats',
          },
          fileField: 'image',
          fileBytes: image.bytes,
          fileName: image.fileName,
        );
      } else {
        response = await _apiClient.put(
          '/events/$eventId',
          body: {
            'title': title.trim(),
            'category': category,
            'description': description.trim(),
            'date': date.trim(),
            'start_time': startTime.trim(),
            'end_time': endTime.trim(),
            'location': location.trim(),
            'seats': seats,
          },
        );
      }

      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const EventException('Invalid update event response.');
      }
      return EventModel.fromJson(data);
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
  Future<void> deleteEvent(int eventId) async {
    try {
      await _apiClient.delete('/events/$eventId');
    } on ApiException catch (error) {
      throw EventException(error.message);
    }
  }

  @override
  Future<void> adjustRegisteredCount(int eventId, int delta) async {
    // Counts are maintained by PostgreSQL and refreshed from the API.
  }

  Future<Set<int>> _fetchFeaturedIdsSafely() async {
    try {
      final featured = await getFeaturedEvents();
      return featured.map((event) => event.id).toSet();
    } catch (_) {
      return const <int>{};
    }
  }

  Future<List<EventModel>> _fetchPagedEvents({
    String? search,
    String? category,
  }) async {
    final trimmedSearch = search?.trim() ?? '';
    final trimmedCategory = category?.trim() ?? '';

    final collected = <EventModel>[];
    var currentPage = 1;
    var lastPage = 1;

    do {
      final queryParams = <String, String>{
        'per_page': '$_pageSize',
        'page': '$currentPage',
        if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
        if (trimmedCategory.isNotEmpty && trimmedCategory != EventCategory.all)
          'category': trimmedCategory,
      };

      final response = await _apiClient.get(
        '/events',
        queryParameters: queryParams,
      );
      final rawList = _extractEventList(response);
      collected.addAll(rawList.map(EventModel.fromJson));

      lastPage = _extractLastPage(response);
      currentPage++;
    } while (currentPage <= lastPage);

    return collected;
  }

  List<Map<String, dynamic>> _extractEventList(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const EventException('Invalid events payload from server.');
    }
    final events = data['events'];
    if (events is! List) {
      throw const EventException('Invalid events list from server.');
    }
    return events
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  int _extractLastPage(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final pagination = data['pagination'];
      if (pagination is Map<String, dynamic>) {
        final rawLastPage = pagination['last_page'];
        if (rawLastPage is int && rawLastPage >= 1) return rawLastPage;
        if (rawLastPage is num && rawLastPage.toInt() >= 1) {
          return rawLastPage.toInt();
        }
      }
    }
    return 1;
  }
}
