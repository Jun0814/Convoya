import 'dart:io';

import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';

class ClubCover extends StatelessWidget {
  const ClubCover({super.key, this.imagePath, this.height = 120});

  final String? imagePath;
  final double height;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: path == null || path.isEmpty
          ? const CustomPaint(
              painter: _CoverPainter(),
              child: SizedBox.expand(),
            )
          : Image(
              image: path.startsWith('http')
                  ? NetworkImage(path)
                  : FileImage(File(path)),
              fit: BoxFit.cover,
              width: double.infinity,
              height: height,
              errorBuilder: (context, error, stackTrace) {
                return const CustomPaint(
                  painter: _CoverPainter(),
                  child: SizedBox.expand(),
                );
              },
            ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF141414),
    );
    final road = Paint()
      ..color = AppColors.mapRoad
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.2,
        size.width,
        size.height * 0.45,
      );
    canvas.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
