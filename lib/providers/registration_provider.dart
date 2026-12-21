import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/registration_model.dart';
import '../services/api_registration_service.dart';
import '../services/registration_service.dart';
import 'admin_stats_provider.dart';
import 'auth_provider.dart';
import 'event_provider.dart';

final registrationServiceProvider = Provider<RegistrationService>(
  (ref) => ApiRegistrationService(
    eventService: ref.read(eventServiceProvider),
  ),
);

final registrationProvider =
    AsyncNotifierProvider<RegistrationController, List<RegistrationModel>>(
      RegistrationController.new,
    );

final allRegistrationsProvider =
    AsyncNotifierProvider<AllRegistrationsController, List<RegistrationModel>>(
      AllRegistrationsController.new,
    );

final registrationDetailsProvider =
    FutureProvider.autoDispose.family<RegistrationModel, int>(
      (ref, registrationId) => ref
          .read(registrationServiceProvider)
          .getRegistrationDetails(registrationId),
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

    state = const AsyncLoading();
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
    final existing = state.value ?? const [];
    state = AsyncData([
      registration,
      ...existing.where((item) => item.id != registration.id),
    ]);
    await ref.read(eventProvider.notifier).refresh();
    ref.invalidate(eventDetailsProvider(eventId));
    ref.invalidate(allRegistrationsProvider);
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
    ref.invalidate(eventDetailsProvider(cancelled.eventId));
    ref.invalidate(allRegistrationsProvider);
  }

  RegistrationModel? activeRegistrationForEvent(int eventId) {
    for (final registration in state.value ?? const <RegistrationModel>[]) {
      if (registration.eventId == eventId && !registration.isCancelled) {
        return registration;
      }
    }
    return null;
  }

  bool isRegistered(int eventId) {
    return activeRegistrationForEvent(eventId) != null;
  }
}

class AllRegistrationsController extends AsyncNotifier<List<RegistrationModel>> {
  RegistrationService get _service => ref.read(registrationServiceProvider);

  @override
  Future<List<RegistrationModel>> build() async {
    final user = ref.watch(authProvider).value;
    if (user == null || !user.isAdmin) {
      return const [];
    }
    return _service.getAllRegistrations();
  }

  Future<void> refresh({String? status, String? search}) async {
    final user = ref.read(authProvider).value;
    if (user == null || !user.isAdmin) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _service.getAllRegistrations(status: status, search: search),
    );
  }

  Future<RegistrationModel> createRegistration({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
  }) async {
    final created = await _service.createRegistration(
      userId: userId,
      eventId: eventId,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );
    await _syncRelatedProviders(created.eventId);
    return created;
  }

  Future<RegistrationModel> updateRegistration({
    required int registrationId,
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
    String? status,
  }) async {
    final updated = await _service.updateRegistration(
      registrationId: registrationId,
      userId: userId,
      eventId: eventId,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
      status: status,
    );
    ref.invalidate(registrationDetailsProvider(registrationId));
    await _syncRelatedProviders(updated.eventId);
    return updated;
  }

  Future<RegistrationModel> cancelRegistration({
    required int registrationId,
    required int userId,
  }) async {
    final cancelled = await _service.cancelRegistration(
      registrationId: registrationId,
      userId: userId,
    );
    ref.invalidate(registrationDetailsProvider(registrationId));
    await _syncRelatedProviders(cancelled.eventId);
    return cancelled;
  }

  Future<void> deleteRegistration(int registrationId, {int? eventId}) async {
    await _service.deleteRegistration(registrationId);
    ref.invalidate(registrationDetailsProvider(registrationId));
    await _syncRelatedProviders(eventId);
  }

  Future<void> _syncRelatedProviders(int? eventId) async {
    await refresh();
    await ref.read(registrationProvider.notifier).refresh();
    await ref.read(eventProvider.notifier).refresh();
    ref.invalidate(adminStatsProvider);
    if (eventId != null) {
      ref.invalidate(eventDetailsProvider(eventId));
    }
  }
}
