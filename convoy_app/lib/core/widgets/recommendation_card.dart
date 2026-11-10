import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/app_card.dart';

class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    super.key,
    required this.name,
    required this.category,
    required this.rating,
    required this.distance,
    required this.reason,
    this.onTap,
  });

  final String name;
  final String category;
  final double rating;
  final String distance;
  final String reason;
  final VoidCallback? onTap;

  IconData get _icon {
    if (category == 'Restaurant') {
      return CupertinoIcons.bag_fill;
    }
    if (category == 'Fuel') {
      return CupertinoIcons.drop_fill;
    }
    if (category == 'Cafe') {
      return CupertinoIcons.flame_fill;
    }
    if (category == 'Rest stop') {
      return CupertinoIcons.bed_double_fill;
    }
    return CupertinoIcons.flag_fill;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(_icon, color: AppColors.textPrimary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$category  ·  $distance',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text(reason, style: textTheme.bodyLarge),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.star_fill,
                size: 14,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 3),
              Text(
                rating.toStringAsFixed(1),
                style: textTheme.titleSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
