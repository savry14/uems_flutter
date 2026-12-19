import '../models/event_model.dart';

/// Exception thrown by event data operations.
class EventException implements Exception {
  const EventException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for university event retrieval and filtering operations.
///
/// Ready to be implemented against Laravel REST endpoints (`/api/events`).
abstract interface class EventService {
  Future<List<EventModel>> getEvents();

  Future<List<EventModel>> getFeaturedEvents();

  Future<List<EventModel>> searchEvents(
    String query, {
    String? category,
  });

  Future<List<EventModel>> filterByCategory(String category);

  Future<EventModel> getEventDetails(int eventId);

  Future<EventModel> createEvent({
    required String title,
    required String category,
    required String description,
    required String date,
    required String startTime,
    required String endTime,
    required String location,
    required int seats,
    String? imagePath,
  });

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
    String? imagePath,
  });

  Future<void> deleteEvent(int eventId);

  /// Updates the registered count locally in mock mode when registrations change.
  Future<void> adjustRegisteredCount(int eventId, int delta);
}

/// In-memory mock implementation of [EventService].
class MockEventService implements EventService {
  MockEventService({
    this.networkDelay = const Duration(milliseconds: 220),
  }) : _events = _createSeedEvents();

  final Duration networkDelay;
  final List<EventModel> _events;

  static List<EventModel> _createSeedEvents() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      EventModel(
        id: 1,
        title: 'Flutter & Mobile App Innovation Workshop',
        category: EventCategory.technology,
        description:
            'Build cross-platform mobile experiences from scratch with hands-on mentorship from senior computer science fellows and industry engineers. Bring your laptop with Flutter installed to collaborate on campus utility prototypes.',
        image: 'assets/images/event_flutter_workshop.png',
        date: today.add(const Duration(days: 4)),
        startTime: '09:00 AM',
        endTime: '12:00 PM',
        location: 'Innovation Lab 302, Building A',
        capacity: 50,
        registeredCount: 38,
        isFeatured: true,
      ),
      EventModel(
        id: 2,
        title: 'AI & Data Science Career Seminar',
        category: EventCategory.career,
        description:
            'Explore career pathways in applied artificial intelligence, business analytics, and ethical machine learning. Features keynote talks from alumni leaders and a live Q&A panel on internship readiness.',
        image: 'assets/images/event_ai_career_seminar.png',
        date: today.add(const Duration(days: 7)),
        startTime: '02:00 PM',
        endTime: '04:30 PM',
        location: 'NUM Main Auditorium',
        capacity: 150,
        registeredCount: 112,
        isFeatured: true,
      ),
      EventModel(
        id: 3,
        title: 'NUM Inter-Faculty Basketball Cup',
        category: EventCategory.competition,
        description:
            'Cheer on faculty teams competing in the annual university basketball championship. Spectators and student athletes are welcome for opening ceremonies, halftime challenges, and trophy awards.',
        image: 'assets/images/event_basketball_cup.png',
        date: today.add(const Duration(days: 10)),
        startTime: '03:30 PM',
        endTime: '06:30 PM',
        location: 'NUM Sports Complex Court 1',
        capacity: 80,
        registeredCount: 64,
        isFeatured: true,
      ),
      EventModel(
        id: 4,
        title: 'UI/UX Design Thinking Bootcamp',
        category: EventCategory.workshop,
        description:
            'Master wireframing, visual hierarchy, and mobile usability testing in an intensive afternoon design sprint tailored for student product teams.',
        image: 'assets/images/event_uiux_bootcamp.png',
        date: today.add(const Duration(days: 14)),
        startTime: '01:00 PM',
        endTime: '05:00 PM',
        location: 'Design Studio 204',
        capacity: 40,
        registeredCount: 40,
        isFeatured: false,
      ),
      EventModel(
        id: 5,
        title: 'Entrepreneurship & Startup Pitch Night',
        category: EventCategory.universityActivities,
        description:
            'Student founders present early-stage ventures to campus mentors and local investors. Network with peers across business, IT, and finance faculties over refreshments.',
        image: 'assets/images/event_pitch_night.png',
        date: today.add(const Duration(days: 17)),
        startTime: '05:30 PM',
        endTime: '08:00 PM',
        location: 'Grand Hall B',
        capacity: 120,
        registeredCount: 89,
        isFeatured: true,
      ),
      EventModel(
        id: 6,
        title: 'Cybersecurity & Cloud Essentials',
        category: EventCategory.seminar,
        description:
            'Learn practical cloud architecture security, identity protection, and modern DevSecOps practices from certified security architects.',
        image: 'assets/images/event_cybersecurity.png',
        date: today.add(const Duration(days: 21)),
        startTime: '09:30 AM',
        endTime: '11:30 AM',
        location: 'Conference Room 101',
        capacity: 90,
        registeredCount: 54,
        isFeatured: false,
      ),
      EventModel(
        id: 7,
        title: 'Campus Badminton Open Tournament',
        category: EventCategory.competition,
        description:
            'Singles and doubles brackets open for all NUM students. Equipment loans are available at the sports desk 30 minutes before warm-up.',
        image: 'assets/images/event_badminton_open.png',
        date: today.add(const Duration(days: 24)),
        startTime: '08:00 AM',
        endTime: '01:00 PM',
        location: 'Indoor Arena, Hall C',
        capacity: 32,
        registeredCount: 19,
        isFeatured: false,
      ),
      EventModel(
        id: 8,
        title: 'Annual University Cultural & Career Fair',
        category: EventCategory.universityActivities,
        description:
            'Celebrate student clubs, cultural performances, and employer booths from 35+ partner organizations offering internships and graduate fellowships.',
        image: 'assets/images/event_cultural_career_fair.png',
        date: today.add(const Duration(days: 29)),
        startTime: '08:30 AM',
        endTime: '04:00 PM',
        location: 'Central Campus Plaza',
        capacity: 300,
        registeredCount: 215,
        isFeatured: false,
      ),
      EventModel(
        id: 9,
        title: 'Academic Writing & Research Seminar',
        category: EventCategory.education,
        description:
            'Structured guidance on thesis proposals, citation standards, and quantitative research methodologies for undergraduate and master students.',
        image: 'assets/images/event_research_seminar.png',
        date: today.subtract(const Duration(days: 6)),
        startTime: '10:00 AM',
        endTime: '12:00 PM',
        location: 'Library Seminar Hall',
        capacity: 70,
        registeredCount: 63,
        isFeatured: false,
      ),
      EventModel(
        id: 10,
        title: 'Python Data Visualization Workshop',
        category: EventCategory.workshop,
        description:
            'Interactive lab session covering clean data storytelling, exploratory charts, and reproducible notebooks for university coursework.',
        image: 'assets/images/event_python_visualization.png',
        date: today.subtract(const Duration(days: 15)),
        startTime: '01:30 PM',
        endTime: '04:30 PM',
        location: 'Computer Lab 201',
        capacity: 45,
        registeredCount: 42,
        isFeatured: false,
      ),
    ];
  }

  Future<void> _simulateDelay() async {
    if (networkDelay > Duration.zero) {
      await Future<void>.delayed(networkDelay);
    }
  }

  @override
  Future<List<EventModel>> getEvents() async {
    await _simulateDelay();
    return List<EventModel>.unmodifiable(_events);
  }

  @override
  Future<List<EventModel>> getFeaturedEvents() async {
    await _simulateDelay();
    return List<EventModel>.unmodifiable(
      _events.where((event) => event.isFeatured && !event.isPast),
    );
  }

  @override
  Future<List<EventModel>> searchEvents(
    String query, {
    String? category,
  }) async {
    await _simulateDelay();
    final normalizedQuery = query.trim().toLowerCase();
    final normalizedCategory = category?.trim();

    return List<EventModel>.unmodifiable(
      _events.where((event) {
        final matchesCategory = normalizedCategory == null ||
            normalizedCategory.isEmpty ||
            normalizedCategory == EventCategory.all ||
            event.category.toLowerCase() == normalizedCategory.toLowerCase();
        final matchesQuery = normalizedQuery.isEmpty ||
            event.title.toLowerCase().contains(normalizedQuery) ||
            event.location.toLowerCase().contains(normalizedQuery) ||
            event.category.toLowerCase().contains(normalizedQuery);
        return matchesCategory && matchesQuery;
      }),
    );
  }

  @override
  Future<List<EventModel>> filterByCategory(String category) async {
    return searchEvents('', category: category);
  }

  @override
  Future<EventModel> getEventDetails(int eventId) async {
    await _simulateDelay();
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) {
      throw const EventException('Requested event could not be found.');
    }
    return _events[index];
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
    String? imagePath,
  }) async {
    await _simulateDelay();
    final nextId = _events.isEmpty
        ? 1
        : _events.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
    final event = EventModel(
      id: nextId,
      title: title.trim(),
      category: category,
      description: description.trim(),
      image: imagePath ?? '',
      date: DateTime.tryParse(date) ?? DateTime.now(),
      startTime: startTime,
      endTime: endTime,
      location: location.trim(),
      capacity: seats,
      registeredCount: 0,
      isUpcoming: true,
    );
    _events.add(event);
    return event;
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
    String? imagePath,
  }) async {
    await _simulateDelay();
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) {
      throw const EventException('Requested event could not be found.');
    }
    final existing = _events[index];
    final updated = existing.copyWith(
      title: title.trim(),
      category: category,
      description: description.trim(),
      image: imagePath ?? existing.image,
      date: DateTime.tryParse(date) ?? existing.date,
      startTime: startTime,
      endTime: endTime,
      location: location.trim(),
      capacity: seats,
    );
    _events[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteEvent(int eventId) async {
    await _simulateDelay();
    final before = _events.length;
    _events.removeWhere((event) => event.id == eventId);
    if (_events.length == before) {
      throw const EventException('Requested event could not be found.');
    }
  }

  @override
  Future<void> adjustRegisteredCount(int eventId, int delta) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) return;
    final current = _events[index];
    final nextCount = (current.registeredCount + delta).clamp(
      0,
      current.capacity,
    );
    _events[index] = current.copyWith(registeredCount: nextCount);
  }
}
