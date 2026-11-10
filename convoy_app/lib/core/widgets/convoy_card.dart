import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';

class ConvoyCard extends StatelessWidget {
  const ConvoyCard({
    super.key,
    required this.name,
    required this.destination,
    required this.memberCount,
    required this.leader,
    required this.status,
    required this.tripDate,
    this.onTap,
  });

  final String name;
  final String destination;
  final int memberCount;
  final String leader;
  final String status;
  final String tripDate;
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
                  name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusIndicator(status: status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                CupertinoIcons.location_solid,
                size: 16,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  destination,
                  style: textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$memberCount members  ·  Leader $leader',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(tripDate, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
