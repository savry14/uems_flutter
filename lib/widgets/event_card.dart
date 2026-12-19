import 'package:flutter/material.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import 'event_artwork.dart';

class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.compact = false,
    this.trailing,
    this.footer,
  });

  final EventModel event;
  final VoidCallback onTap;
  final bool compact;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: compact ? _buildCompact(context) : _buildStandard(context),
      ),
    );
  }

  Widget _buildStandard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EventArtwork(event: event, height: 130, showOverlays: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetails(context, includeDescription: true),
              if (footer != null) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 8),
                footer!,
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 108,
                child: EventArtwork(
                  event: event,
                  height: 116,
                  showOverlays: false,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: _buildDetails(context)),
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            footer!,
          ],
        ],
      ),
    );
  }

  Widget _buildDetails(BuildContext context, {bool includeDescription = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentBlue = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final availability = event.isPast
        ? 'Completed'
        : event.isFull
        ? 'Full'
        : '${event.remainingSpots} spots left';
    final availabilityColor = event.isFull || event.isPast
        ? Theme.of(context).colorScheme.error
        : accentBlue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          event.title,
          maxLines: compact ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        _DetailLine(
          icon: Icons.calendar_today_outlined,
          text: '${event.shortDate} · ${event.startTime}',
        ),
        const SizedBox(height: 4),
        _DetailLine(
          icon: Icons.location_on_outlined,
          text: event.location,
        ),
        if (includeDescription) ...[
          const SizedBox(height: 9),
          Text(
            event.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _AvailabilityBadge(label: availability, color: availabilityColor),
              trailing ??
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: accentBlue,
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final smallStyle = Theme.of(context).textTheme.bodySmall;
    return Row(
      children: [
        Icon(icon, size: 15, color: smallStyle?.color),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: smallStyle,
          ),
        ),
      ],
    );
  }
}
