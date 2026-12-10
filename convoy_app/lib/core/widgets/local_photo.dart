import 'dart:io';

import 'package:flutter/material.dart';

// Shows a Supabase photo URL, or a file still on the phone.
class LocalPhoto extends StatelessWidget {
  const LocalPhoto({
    super.key,
    required this.path,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  final String? path;
  final Widget fallback;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final filePath = path;
    if (filePath == null || filePath.isEmpty) {
      return Center(child: fallback);
    }

    return Image(
      image: filePath.startsWith('http')
          ? NetworkImage(filePath)
          : FileImage(File(filePath)),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => Center(child: fallback),
    );
  }
}
