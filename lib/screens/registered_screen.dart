import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/event_provider.dart';
import '../providers/registration_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_card.dart';
import 'event_details_screen.dart';

class RegisteredScreen extends ConsumerWidget {
  const RegisteredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(registrationProvider);
    final events = ref.watch(eventProvider).value;
    final eventById = {
      if (events != null)
        for (final event in events) event.id: event,
    };

    return data.when(
      loading: () => const AppLoadingList(),
      error: (e, _) => RefreshIndicator(
        onRefresh: () => ref.read(registrationProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            AppEmptyState(
              title: 'Could not load registrations',
              message: 'Pull down to try again.\n${e.toString()}',
              icon: Icons.cloud_off_outlined,
            ),
          ],
        ),
      ),
      data: (registrations) {
        final shown = registrations.where((r) => !r.isCancelled).toList();
        if (shown.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.read(registrationProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                AppEmptyState(
                  title: 'No registrations yet',
                  message: 'Register for an event to see it here.',
                  icon: Icons.bookmark_border,
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(registrationProvider.notifier).refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: shown.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) {
              final registration = shown[index];
              final resolvedEvent =
                  eventById[registration.eventId] ?? registration.event;
              return _RegisteredEventItem(
                registration: registration,
                event: resolvedEvent,
              );
            },
          ),
        );
      },
    );
  }
}

class _RegisteredEventItem extends StatelessWidget {
  const _RegisteredEventItem({
    required this.registration,
    required this.event,
  });

  final RegistrationModel registration;
  final EventModel? event;

  @override
  Widget build(BuildContext context) {
    final targetEvent = event;
    if (targetEvent == null) return const SizedBox.shrink();

    final status = registration.effectiveStatus(targetEvent);

    return EventCard(
      event: targetEvent,
      compact: true,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventDetailsScreen(eventId: targetEvent.id),
        ),
      ),
      trailing: _StatusBadge(status: status),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (label, color) = switch (status) {
      RegistrationStatus.completed => (
        'Completed',
        isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue,
      ),
      RegistrationStatus.cancelled => (
        'Cancelled',
        isDark ? AppColors.darkDanger : AppColors.danger,
      ),
      _ => (
        'Upcoming',
        isDark ? AppColors.darkSuccess : AppColors.success,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
