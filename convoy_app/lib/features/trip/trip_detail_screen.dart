import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';
import 'package:convoy_app/features/trip/trip_screen.dart';

class TripDetailScreen extends StatelessWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    final trip = findTripById(tripId);
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: CupertinoIcons.map,
          title: 'Trip not found',
          message: 'This trip is not in the sample list.',
        ),
      );
    }

    final convoy = findConvoyById(trip.convoyId);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(trip.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          24,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(trip.destination, style: textTheme.headlineMedium),
              ),
              StatusIndicator(status: trip.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(trip.date, style: textTheme.bodyLarge),
          if (convoy != null) ...[
            const SizedBox(height: 4),
            Text('Convoy: ${convoy.name}', style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 20),
          const SectionHeader(title: 'Stops'),
          const SizedBox(height: 8),
          if (trip.stops.isEmpty)
            const Text('No stops added.')
          else
            for (var i = 0; i < trip.stops.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                title: Text(trip.stops[i]),
              ),
          if (convoy != null) ...[
            const SizedBox(height: 16),
            SecondaryButton(
              label: 'Open convoy',
              onPressed: () => context.push('/convoy/${convoy.id}'),
            ),
          ],
        ],
      ),
    );
  }
}
