import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';

// A dark city map drawn in the app.
// Google Maps tiles are added in a later phase, when there is an API key.
class DemoMap extends StatelessWidget {
  const DemoMap({super.key, this.route = const [], this.pins = const []});

  /// Points from 0 to 1, in travel order. An empty list draws only the city.
  final List<Offset> route;
  final List<MapPin> pins;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _CityMapPainter(route: route)),
            ),
            for (final pin in pins)
              Positioned(
                left: pin.point.dx * constraints.maxWidth,
                top: pin.point.dy * constraints.maxHeight,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -0.35),
                  child: pin.child,
                ),
              ),
          ],
        );
      },
    );
  }
}

class MapPin {
  const MapPin({required this.point, required this.child});

  /// x and y are fractions of the map, from 0 to 1.
  final Offset point;
  final Widget child;
}

class _CityMapPainter extends CustomPainter {
  const _CityMapPainter({required this.route});

  final List<Offset> route;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF050505),
    );

    final block = Paint()..color = const Color(0xFF121212);
    final blocks = <Rect>[
      const Rect.fromLTWH(0.08, 0.12, 0.16, 0.10),
      const Rect.fromLTWH(0.62, 0.16, 0.22, 0.12),
      const Rect.fromLTWH(0.18, 0.38, 0.20, 0.14),
      const Rect.fromLTWH(0.55, 0.48, 0.18, 0.16),
      const Rect.fromLTWH(0.12, 0.68, 0.24, 0.12),
      const Rect.fromLTWH(0.70, 0.70, 0.18, 0.14),
    ];
    for (final rect in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left * size.width,
            rect.top * size.height,
            rect.width * size.width,
            rect.height * size.height,
          ),
          const Radius.circular(6),
        ),
        block,
      );
    }

    final local = Paint()
      ..color = const Color(0xFF3A3A3C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final highway = Paint()
      ..color = const Color(0xFF636366)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    _stroke(canvas, size, highway, const [
      Offset(0.02, 0.28),
      Offset(0.30, 0.24),
      Offset(0.48, 0.36),
      Offset(0.72, 0.22),
      Offset(0.98, 0.18),
    ]);
    _stroke(canvas, size, highway, const [
      Offset(0.0, 0.62),
      Offset(0.22, 0.55),
      Offset(0.46, 0.60),
      Offset(0.70, 0.48),
      Offset(1.0, 0.52),
    ]);
    _stroke(canvas, size, local, const [
      Offset(0.18, 0.0),
      Offset(0.22, 0.30),
      Offset(0.16, 0.58),
      Offset(0.28, 1.0),
    ]);
    _stroke(canvas, size, local, const [
      Offset(0.42, 0.0),
      Offset(0.40, 0.32),
      Offset(0.50, 0.70),
      Offset(0.44, 1.0),
    ]);
    _stroke(canvas, size, local, const [
      Offset(0.68, 0.05),
      Offset(0.62, 0.40),
      Offset(0.74, 0.78),
      Offset(0.66, 1.0),
    ]);
    _stroke(canvas, size, local, const [
      Offset(0.0, 0.42),
      Offset(0.36, 0.46),
      Offset(0.58, 0.40),
      Offset(1.0, 0.36),
    ]);

    if (route.length >= 2) {
      final path = Path();
      final first = route.first;
      path.moveTo(first.dx * size.width, first.dy * size.height);
      for (var i = 1; i < route.length; i++) {
        path.lineTo(route[i].dx * size.width, route[i].dy * size.height);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }

    _label(canvas, size, 'Gombak', 0.62, 0.10);
    _label(canvas, size, 'Kuala Lumpur', 0.46, 0.34, emphasize: true);
    _label(canvas, size, 'Ampang', 0.78, 0.40);
    _label(canvas, size, 'Petaling Jaya', 0.22, 0.58);
    _label(canvas, size, 'Cheras', 0.62, 0.66);
    _label(canvas, size, 'Kajang', 0.40, 0.84);
  }

  void _stroke(Canvas canvas, Size size, Paint paint, List<Offset> points) {
    final path = Path();
    path.moveTo(points.first.dx * size.width, points.first.dy * size.height);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx * size.width, points[i].dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  void _label(
    Canvas canvas,
    Size size,
    String text,
    double x,
    double y, {
    bool emphasize = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: appFont,
          color: emphasize ? const Color(0xFFD1D1D6) : const Color(0xFF8E8E93),
          fontSize: emphasize ? 16 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(x * size.width - painter.width / 2, y * size.height),
    );
  }

  @override
  bool shouldRepaint(covariant _CityMapPainter oldDelegate) {
    if (oldDelegate.route.length != route.length) {
      return true;
    }
    for (var i = 0; i < route.length; i++) {
      if (oldDelegate.route[i] != route[i]) {
        return true;
      }
    }
    return false;
  }
}
