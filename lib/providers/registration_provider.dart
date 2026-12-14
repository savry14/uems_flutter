import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/registration_model.dart';
import '../services/registration_service.dart';
import 'auth_provider.dart';
import 'event_provider.dart';

final registrationServiceProvider = Provider<RegistrationService>(
  (ref) => MockRegistrationService(
    eventService: ref.read(eventServiceProvider),
  ),
);

final registrationProvider =
    AsyncNotifierProvider<RegistrationController, List<RegistrationModel>>(
      RegistrationController.new,
    );

class RegistrationController extends AsyncNotifier<List<RegistrationModel>> {
  RegistrationService get _service => ref.read(registrationServiceProvider);

  @override
  Future<List<RegistrationModel>> build() async {
    final user = ref.watch(authProvider).value;
    return user == null ? [] : _service.getUserRegistrations(user.id);
  }

  Future<void> refresh() async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      state = const AsyncData([]);
      return;
    }

    state = await AsyncValue.guard(() => _service.getUserRegistrations(user.id));
  }

  Future<void> register({
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String major,
  }) async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      throw const RegistrationException('Please sign in first.');
    }

    final registration = await _service.registerForEvent(
      userId: user.id,
      eventId: eventId,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );
    state = AsyncData([registration, ...(state.value ?? [])]);
    await ref.read(eventProvider.notifier).refresh();
  }

  Future<void> cancel(int registrationId) async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      throw const RegistrationException('Please sign in first.');
    }

    final cancelled = await _service.cancelRegistration(
      registrationId: registrationId,
      userId: user.id,
    );
    state = AsyncData([
      for (final registration in state.value ?? [])
        registration.id == cancelled.id ? cancelled : registration,
    ]);
    await ref.read(eventProvider.notifier).refresh();
  }

  bool isRegistered(int eventId) {
    return (state.value ?? []).any(
      (registration) =>
          registration.eventId == eventId && !registration.isCancelled,
    );
  }
}
