import 'package:flutter/material.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';

class EventArtwork extends StatelessWidget {
  const EventArtwork({
    super.key,
    required this.event,
    this.height = 120,
    this.showOverlays = false,
  });

  final EventModel event;
  final double height;
  final bool showOverlays;

  @override
  Widget build(BuildContext context) {
    final icon = _iconFor(event.category);
    final cover = _coverImage(icon);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: showOverlays
            ? Stack(
                fit: StackFit.expand,
                children: [
                  cover,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.royalBlueDark.withValues(alpha: .2),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : cover,
      ),
    );
  }

  Widget _coverImage(IconData icon) {
    final fallback = _FallbackArtwork(
      icon: icon,
      category: event.category,
      height: height,
    );
    final image = event.image.trim();
    if (image.isEmpty) return fallback;
    return Image.network(
      image,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            fallback,
            const Center(child: CircularProgressIndicator()),
          ],
        );
      },
      errorBuilder: (_, _, _) => fallback,
    );
  }

  IconData _iconFor(String category) {
    return switch (category) {
      EventCategory.technology => Icons.code_rounded,
      EventCategory.education => Icons.menu_book_rounded,
      EventCategory.workshop => Icons.handyman_rounded,
      EventCategory.seminar => Icons.record_voice_over_rounded,
      EventCategory.sports || EventCategory.competition => Icons.emoji_events_rounded,
      EventCategory.career => Icons.work_outline_rounded,
      EventCategory.others || EventCategory.universityActivities => Icons.groups_rounded,
      _ => Icons.event_rounded,
    };
  }
}

class _FallbackArtwork extends StatelessWidget {
  const _FallbackArtwork({
    required this.icon,
    required this.category,
    required this.height,
  });
  final IconData icon;
  final String category;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = switch (category) {
      EventCategory.sports || EventCategory.competition => const [Color(0xFF1D4ED8), Color(0xFF0F766E)],
      EventCategory.seminar || EventCategory.career => const [Color(0xFF4338CA), Color(0xFF1E40AF)],
      EventCategory.workshop || EventCategory.technology => const [Color(0xFF2563EB), Color(0xFF0E7490)],
      _ => const [Color(0xFF1E40AF), Color(0xFF4F46E5)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            bottom: -20,
            child: Icon(icon, size: height * .88, color: AppColors.white.withValues(alpha: .18)),
          ),
          Positioned(
            left: 26,
            bottom: 20,
            child: Icon(icon, size: height * .3, color: AppColors.white.withValues(alpha: .9)),
          ),
        ],
      ),
    );
  }
}
