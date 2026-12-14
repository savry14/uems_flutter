import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../providers/event_provider.dart';
import '../providers/registration_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_artwork.dart';
import 'event_registration_screen.dart';

class EventDetailsScreen extends ConsumerWidget {
  const EventDetailsScreen({super.key, required this.eventId});
  final int eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventProvider);
    return events.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppEmptyState(
          title: 'Event unavailable',
          message: e.toString(),
          icon: Icons.cloud_off_outlined,
        ),
      ),
      data: (items) {
        final event = items.where((item) => item.id == eventId).firstOrNull;
        if (event == null) {
          return const Scaffold(
            body: AppEmptyState(
              title: 'Event not found',
              message: 'This event may no longer be available.',
              icon: Icons.event_busy_outlined,
            ),
          );
        }
        final registrations = ref.watch(registrationProvider);
        final registered = ref.read(registrationProvider.notifier).isRegistered(event.id);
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
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
            children: [
              EventArtwork(event: event, height: 230),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(label: event.category, icon: Icons.local_offer_outlined),
                  if (registered) const _Pill(label: 'Registered', icon: Icons.check_circle_outline, selected: true),
                ],
              ),
              const SizedBox(height: 14),
              Text(event.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(event.description, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
              Text('Event information', style: Theme.of(context).textTheme.titleLarge),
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
          bottomSheet: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.lightGrayBorder)),
              ),
              child: registrations.isLoading
                  ? const Center(child: Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator()))
                  : ElevatedButton.icon(
                      onPressed: registered || unavailable
                          ? null
                          : () => _openRegistrationForm(context, event),
                      icon: Icon(registered ? Icons.check_rounded : unavailable ? Icons.block_outlined : Icons.how_to_reg_outlined),
                      label: Text(buttonLabel),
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
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon, this.selected = false});
  final String label;
  final IconData icon;
  final bool selected;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: selected ? AppColors.royalBlue : AppColors.lightBlue,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: selected ? AppColors.white : AppColors.royalBlue),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: selected ? AppColors.white : AppColors.royalBlue, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.subtitle, this.progress});
  final IconData icon;
  final String title;
  final String subtitle;
  final double? progress;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.white,
      border: Border.all(color: AppColors.lightGrayBorder),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.royalBlue, size: 20),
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
                  child: LinearProgressIndicator(value: progress, minHeight: 5, backgroundColor: AppColors.lightBlue),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
