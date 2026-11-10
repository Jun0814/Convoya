import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';

class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.name,
    required this.destination,
    required this.date,
    required this.status,
    required this.stopCount,
    this.convoyName,
    this.onTap,
  });

  final String name;
  final String destination;
  final String date;
  final String status;
  final int stopCount;
  final String? convoyName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stopLabel = stopCount == 1 ? '1 stop' : '$stopCount stops';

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
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                CupertinoIcons.map_pin,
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
          const SizedBox(height: 6),
          Text('$date  ·  $stopLabel', style: textTheme.bodyMedium),
          if (convoyName != null) ...[
            const SizedBox(height: 2),
            Text(convoyName!, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
