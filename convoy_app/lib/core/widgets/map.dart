import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/api/api.dart';

class RouteStep {
  const RouteStep({
    required this.instruction,
    required this.meters,
    this.maneuver = '',
    this.x,
    this.y,
  });

  final String instruction;
  final int meters;
  final String maneuver;
  final double? x;
  final double? y;

  String get distance {
    if (meters <= 0) {
      return '';
    }
    if (meters < 1000) {
      return '$meters m';
    }
    return '${(meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0)} km';
  }
}

class RouteSummary {
  const RouteSummary({
    required this.distanceKm,
    required this.minutes,
    required this.step,
    this.steps = const [],
  });

  final int distanceKm;
  final int minutes;
  final String step;
  final List<RouteStep> steps;
}

// Real coordinates open Google Maps. Older 0–1 sample spots keep the drawing.
class Map extends StatelessWidget {
  const Map({
    super.key,
    this.route = const [],
    this.pins = const [],
    this.onRoute,
    this.road = const [],
    this.roadId = 0,
    this.driveCamera,
    this.driveToken = 0,
    this.onCameraMove,
    this.onCameraIdle,
    this.navigation = false,
    this.myLocation = false,
    this.here,
    this.google = false,
    this.padding = EdgeInsets.zero,
  });

  /// Travel order. Real spots use latitude as x and longitude as y.
  final List<Offset> route;
  final List<MapPin> pins;
  final ValueChanged<RouteSummary>? onRoute;

  /// Navigation draws this line itself, so the map does not request another route.
  final List<LatLng> road;

  /// Bumps when [road] is replaced, so the map draws the new line.
  final int roadId;
  final CameraPosition? driveCamera;

  /// Changes whenever navigation wants the camera to move, even back to the same spot.
  final int driveToken;
  final void Function(CameraPosition position, bool fromUser)? onCameraMove;
  final VoidCallback? onCameraIdle;
  final bool navigation;
  final bool myLocation;

  /// Where the user is standing. Used when this map is not showing a route.
  final LatLng? here;

  /// Open Google Maps even when there are no stops, so the user can see where they are.
  final bool google;
  final EdgeInsets padding;

  bool get _real {
    if (google || here != null) {
      return true;
    }
    for (final point in route) {
      if (point.dy.abs() > 2) {
        return true;
      }
    }
    for (final pin in pins) {
      if (pin.point.dy.abs() > 2) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_real) {
      return _LiveMap(
        route: route,
        pins: pins,
        onRoute: onRoute,
        road: road,
        roadId: roadId,
        driveCamera: driveCamera,
        driveToken: driveToken,
        onCameraMove: onCameraMove,
        onCameraIdle: onCameraIdle,
        navigation: navigation,
        myLocation: myLocation,
        here: here,
        padding: padding,
      );
    }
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
  const MapPin({
    required this.point,
    required this.child,
    this.label,
    this.onTap,
  });

  /// x is latitude and y is longitude. Sample spots still use 0 to 1.
  final Offset point;
  final Widget child;
  final String? label;
  final VoidCallback? onTap;
}

class _LiveMap extends StatefulWidget {
  const _LiveMap({
    required this.route,
    required this.pins,
    this.onRoute,
    this.road = const [],
    this.roadId = 0,
    this.driveCamera,
    this.driveToken = 0,
    this.onCameraMove,
    this.onCameraIdle,
    this.navigation = false,
    this.myLocation = false,
    this.here,
    this.padding = EdgeInsets.zero,
  });

  final List<Offset> route;
  final List<MapPin> pins;
  final ValueChanged<RouteSummary>? onRoute;
  final List<LatLng> road;
  final int roadId;
  final CameraPosition? driveCamera;
  final int driveToken;
  final void Function(CameraPosition position, bool fromUser)? onCameraMove;
  final VoidCallback? onCameraIdle;
  final bool navigation;
  final bool myLocation;
  final LatLng? here;
  final EdgeInsets padding;

  @override
  State<_LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<_LiveMap> {
  GoogleMapController? _map;
  List<LatLng> _road = [];
  List<Offset?> _spots = [];
  bool _programmatic = false;
  bool _fromUser = false;
  DateTime? _projected;

  @override
  void initState() {
    super.initState();
    if (!widget.navigation) {
      _load();
    }
  }

  @override
  void didUpdateWidget(_LiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.navigation &&
        (oldWidget.route.length != widget.route.length ||
            oldWidget.route.toString() != widget.route.toString())) {
      _load();
    }
    if (widget.navigation &&
        widget.driveToken != oldWidget.driveToken &&
        widget.driveCamera != null) {
      _programmatic = true;
      _fromUser = false;
      _map?.animateCamera(CameraUpdate.newCameraPosition(widget.driveCamera!));
    }
    if (_pinKey(widget.pins) != _pinKey(oldWidget.pins)) {
      _project();
    }
    final here = widget.here;
    if (!widget.navigation &&
        here != null &&
        here != oldWidget.here &&
        widget.route.length < 2) {
      _map?.animateCamera(CameraUpdate.newLatLngZoom(here, 15));
    }
  }

  String _pinKey(List<MapPin> pins) {
    return [
      for (final pin in pins) '${pin.point.dx},${pin.point.dy},${pin.label}',
    ].join('|');
  }

  Future<void> _load() async {
    if (widget.route.length < 2) {
      return;
    }
    try {
      final data = await Api.post('/api/routes', {
        'places': [
          for (final point in widget.route) {'x': point.dx, 'y': point.dy},
        ],
      });
      final road = (data['points'] as List? ?? [])
          .map((item) {
            final point = item as dynamic;
            return LatLng(
              (point['x'] as num).toDouble(),
              (point['y'] as num).toDouble(),
            );
          })
          .toList();
      if (!mounted) {
        return;
      }
      setState(() => _road = road);
      final steps = (data['steps'] as List? ?? []).map((item) {
        final step = item as dynamic;
        return RouteStep(
          instruction: step['instruction'] as String? ?? '',
          meters: (step['meters'] as num?)?.toInt() ?? 0,
          maneuver: step['maneuver'] as String? ?? '',
          x: (step['x'] as num?)?.toDouble(),
          y: (step['y'] as num?)?.toDouble(),
        );
      }).where((step) => step.instruction.isNotEmpty).toList();
      widget.onRoute?.call(
        RouteSummary(
          distanceKm: (data['distanceKm'] as num?)?.toInt() ?? 0,
          minutes: (data['minutes'] as num?)?.toInt() ?? 0,
          step: data['step'] as String? ?? '',
          steps: steps,
        ),
      );
    } on ApiException {
      // The straight line between stops stays on the map.
    }
  }

  List<LatLng> get _stops {
    return [
      for (final point in widget.route)
        if (point.dy.abs() > 2) LatLng(point.dx, point.dy),
    ];
  }

  Future<void> _project() async {
    final map = _map;
    if (!widget.navigation || map == null || !mounted) {
      return;
    }
    final spots = <Offset?>[];
    for (final pin in widget.pins) {
      if (pin.point.dy.abs() <= 2) {
        spots.add(null);
        continue;
      }
      try {
        final screen = await map.getScreenCoordinate(
          LatLng(pin.point.dx, pin.point.dy),
        );
        spots.add(Offset(screen.x.toDouble(), screen.y.toDouble()));
      } catch (_) {
        spots.add(null);
      }
    }
    if (mounted) {
      setState(() => _spots = spots);
    }
  }

  void _scheduleProject() {
    final now = DateTime.now();
    if (_projected != null && now.difference(_projected!).inMilliseconds < 80) {
      return;
    }
    _projected = now;
    _project();
  }

  @override
  Widget build(BuildContext context) {
    final stops = _stops;
    final line = widget.navigation
        ? widget.road
        : (_road.isNotEmpty ? _road : stops);
    final camera = widget.driveCamera ??
        (stops.isEmpty
            ? CameraPosition(
                target: widget.here ?? const LatLng(3.139, 101.687),
                zoom: widget.here == null
                    ? (widget.navigation ? 18 : 11)
                    : 15,
                tilt: widget.navigation ? 67 : 0,
              )
            : CameraPosition(
                target: stops.first,
                zoom: widget.navigation ? 18 : 12,
                tilt: widget.navigation ? 67 : 0,
              ));
    final map = GoogleMap(
      initialCameraPosition: camera,
      padding: widget.padding,
      myLocationEnabled: widget.myLocation,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: false,
      tiltGesturesEnabled: !widget.navigation,
      polylines: {
        if (line.length >= 2)
          Polyline(
            polylineId: PolylineId('route-${widget.roadId}'),
            points: line,
            color: const Color(0xFF3B82F6),
            width: 6,
          ),
      },
      markers: {
        if (!widget.navigation)
          for (var i = 0; i < widget.pins.length; i++)
            if (widget.pins[i].point.dy.abs() > 2)
              Marker(
                markerId: MarkerId('pin-$i'),
                position: LatLng(
                  widget.pins[i].point.dx,
                  widget.pins[i].point.dy,
                ),
                infoWindow: InfoWindow(title: widget.pins[i].label ?? ''),
                onTap: widget.pins[i].onTap,
              ),
      },
      onCameraMoveStarted: () {
        if (!_programmatic) {
          _fromUser = true;
        }
      },
      onCameraMove: (position) {
        widget.onCameraMove?.call(position, _fromUser && !_programmatic);
        if (widget.navigation) {
          _scheduleProject();
        }
      },
      onCameraIdle: () {
        _programmatic = false;
        _fromUser = false;
        widget.onCameraIdle?.call();
        if (widget.navigation) {
          _project();
        }
      },
      onMapCreated: (controller) {
        _map = controller;
        if (widget.navigation) {
          final drive = widget.driveCamera;
          if (drive != null) {
            _programmatic = true;
            controller.animateCamera(CameraUpdate.newCameraPosition(drive));
          }
          _project();
          return;
        }
        if (line.length < 2) {
          final here = widget.here;
          if (here != null) {
            controller.animateCamera(CameraUpdate.newLatLngZoom(here, 15));
          }
          return;
        }
        var south = line.first.latitude;
        var north = line.first.latitude;
        var west = line.first.longitude;
        var east = line.first.longitude;
        for (final point in line) {
          south = south < point.latitude ? south : point.latitude;
          north = north > point.latitude ? north : point.latitude;
          west = west < point.longitude ? west : point.longitude;
          east = east > point.longitude ? east : point.longitude;
        }
        if ((north - south).abs() < 0.0001 && (east - west).abs() < 0.0001) {
          return;
        }
        controller
            .moveCamera(
              CameraUpdate.newLatLngBounds(
                LatLngBounds(
                  southwest: LatLng(south, west),
                  northeast: LatLng(north, east),
                ),
                48,
              ),
            )
            .catchError((_) {});
      },
    );
    if (!widget.navigation) {
      return map;
    }
    return Stack(
      children: [
        Positioned.fill(child: map),
        for (var i = 0; i < widget.pins.length; i++)
          if (i < _spots.length && _spots[i] != null)
            Positioned(
              left: _spots[i]!.dx,
              top: _spots[i]!.dy,
              child: FractionalTranslation(
                translation: const Offset(-0.5, -0.35),
                child: widget.pins[i].child,
              ),
            ),
      ],
    );
  }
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
