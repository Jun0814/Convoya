import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/local_photo.dart';

// Grey circle with the person's initials, for example "Aina Rahman" -> "AR".
// Pass [imagePath] after the user picks a profile photo.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    this.radius = 20,
    this.imagePath,
  });

  final String name;
  final double radius;
  final String? imagePath;

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: LocalPhoto(
        path: imagePath,
        fallback: Text(
          _initials,
          style: TextStyle(
            fontFamily: appFont,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: radius * 0.68,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }
}
