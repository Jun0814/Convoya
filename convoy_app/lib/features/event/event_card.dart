import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';
import 'package:convoy_app/features/event/event_data.dart';

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.onTap});

  final AppEvent event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusIndicator(status: event.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(event.kindLabel, style: textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(
            '${event.whereLabel}  ·  ${event.distanceKm.toStringAsFixed(event.distanceKm < 10 ? 1 : 0)} km',
            style: textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(formatWeekdayDate(event.starts), style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

// Small distance label. Whole kilometres drop the decimal.
String formatKm(double km) {
  if (km < 10) {
    return '${km.toStringAsFixed(1)} km';
  }
  return '${km.round()} km';
}

class KindChip extends StatelessWidget {
  const KindChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
