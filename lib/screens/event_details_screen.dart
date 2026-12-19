import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/event_provider.dart';
import '../providers/registration_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_artwork.dart';
import 'event_registration_screen.dart';

class EventDetailsScreen extends ConsumerStatefulWidget {
  const EventDetailsScreen({super.key, required this.eventId});
  final int eventId;

  @override
  ConsumerState<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends ConsumerState<EventDetailsScreen> {
  bool _cancelling = false;

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailsProvider(widget.eventId));
    return eventAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Event details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppEmptyState(
                title: 'Event unavailable',
                message: e.toString(),
                icon: Icons.cloud_off_outlined,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(eventDetailsProvider(widget.eventId)),
                  child: const Text('Try again'),
                ),
              ),
            ],
          ),
        ),
      ),
      data: (event) {
        final registrations = ref.watch(registrationProvider);
        final activeRegistration = ref
            .read(registrationProvider.notifier)
            .activeRegistrationForEvent(event.id);
        final registered = activeRegistration != null;
        final canCancel =
            activeRegistration != null && activeRegistration.canCancel(event);
        final unavailable = event.isFull || event.isPast;
        final buttonLabel = registered
            ? 'You are registered'
            : event.isPast
            ? 'Event completed'
            : event.isFull
            ? 'Event is full'
            : 'Register for event';

        return Scaffold(
          appBar: AppBar(title: const Text('Event details')),
          body: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(eventDetailsProvider(widget.eventId));
              await ref.read(eventDetailsProvider(widget.eventId).future);
            },
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                canCancel ? 180 : 120,
              ),
              children: [
                EventArtwork(event: event, height: 230),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Pill(
                      label: event.category,
                      icon: Icons.local_offer_outlined,
                    ),
                    if (registered)
                      const _Pill(
                        label: 'Registered',
                        icon: Icons.check_circle_outline,
                        selected: true,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  event.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  event.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                Text(
                  'Event information',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _InfoCard(
                  icon: Icons.calendar_month_outlined,
                  title: event.formattedDate,
                  subtitle: event.timeRange,
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  icon: Icons.location_on_outlined,
                  title: event.location,
                  subtitle: 'University event venue',
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  icon: Icons.groups_2_outlined,
                  title: '${event.remainingSpots} places available',
                  subtitle: event.capacityText,
                  progress: event.occupancyRatio,
                ),
              ],
            ),
          ),
          bottomSheet: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
              ),
              child: registrations.isLoading || _cancelling
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton.icon(
                          onPressed: registered || unavailable
                              ? null
                              : () => _openRegistrationForm(context, event),
                          icon: Icon(
                            registered
                                ? Icons.check_rounded
                                : unavailable
                                ? Icons.block_outlined
                                : Icons.how_to_reg_outlined,
                          ),
                          label: Text(buttonLabel),
                        ),
                        if (canCancel) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                              side: BorderSide(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            onPressed: () => _confirmCancelRegistration(
                              context,
                              event,
                              activeRegistration,
                            ),
                            icon: const Icon(Icons.cancel_outlined),
                            label: const Text('Cancel registration'),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openRegistrationForm(
    BuildContext context,
    EventModel event,
  ) async {
    final registered = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EventRegistrationScreen(event: event),
      ),
    );
    if (registered == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('You are registered! See you there.'),
        ),
      );
    }
  }

  Future<void> _confirmCancelRegistration(
    BuildContext context,
    EventModel event,
    RegistrationModel registration,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel registration?'),
        content: Text(
          'Are you sure you want to cancel your spot for "${event.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep spot'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel registration'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      await ref.read(registrationProvider.notifier).cancel(registration.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration cancelled successfully.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() => _cancelling = false);
      }
    }
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon, this.selected = false});
  final String label;
  final IconData icon;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? scheme.primary : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.progress,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final double? progress;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                if (progress != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: scheme.primaryContainer,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
