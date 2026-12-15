import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/map.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/walkie_button.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/event/live_location.dart';
import 'package:convoy_app/features/event/voice_channel.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

/// Remembers the stop for this drive while the app stays open. Leaving
/// navigation and opening it again continues from here.
class _StopMemory {
  static final List<String> _ids = [];
  static final List<int> _indexes = [];

  static int? read(String id) {
    final at = _ids.indexOf(id);
    if (at < 0) {
      return null;
    }
    return _indexes[at];
  }

  static void write(String id, int index) {
    final at = _ids.indexOf(id);
    if (at < 0) {
      _ids.add(id);
      _indexes.add(index);
      return;
    }
    _indexes[at] = index;
  }
}

class _NavigationScreenState extends State<NavigationScreen>
    with SingleTickerProviderStateMixin {
  static const _arriveMeters = 50.0;
  static const _offRouteMeters = 80.0;

  final _live = LiveLocation();
  final _voice = VoiceChannel();
  StreamSubscription<Position>? _gps;
  List<LiveDriver> _drivers = [];
  Offset? _me;
  List<LatLng> _road = [];
  List<RouteStep> _steps = [];
  int _step = 0;
  int? _target;
  int? _picked;
  int _from = 0;
  int? _roadFor;
  int _roadId = 0;
  bool _routing = false;
  DateTime? _reroutedAt;
  int? _held;
  int _km = 0;
  int _minutes = 0;
  int _routeToken = 0;
  late final AnimationController _stopsAnim;
  double _heading = 0;
  double _zoom = 18;
  bool _moving = false;
  bool _follow = true;
  bool _overview = false;
  bool _loading = true;
  String? _note;
  CameraPosition? _drive;
  int _driveToken = 0;
  CameraPosition? _seen;

  @override
  void initState() {
    super.initState();
    _from = _StopMemory.read(widget.eventId) ?? 0;
    _stopsAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _live.watch(
      eventId: widget.eventId,
      onUpdate: (drivers) {
        if (mounted) {
          setState(() => _drivers = drivers);
        }
      },
    );
    _startGps();
    _voice.join(widget.eventId).catchError((error) {
      if (mounted && _note == null) {
        setState(() {
          _note = error is ApiException ? error.message : 'Radio is unavailable.';
        });
      }
    });
  }

  @override
  void dispose() {
    _gps?.cancel();
    _stopsAnim.dispose();
    _live.stop();
    _voice.leave();
    super.dispose();
  }

  Future<void> _startGps() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    final allowed =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!allowed) {
      if (mounted) {
        setState(() {
          _loading = false;
          _note = 'Allow location to start navigation.';
        });
      }
      return;
    }
    try {
      final position = await Geolocator.getCurrentPosition();
      _onPosition(position);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _note = 'Turn on location to start navigation.';
        });
      }
      return;
    }
    _gps = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    ).listen(_onPosition);
  }

  void _onPosition(Position position) {
    final me = Offset(position.latitude, position.longitude);
    _me = me;
    _moving = position.speed > 1;
    _updateHeading(position, me);
    final event = findEventById(widget.eventId);
    _advanceStep();
    final speed = position.speed.isFinite && position.speed > 0
        ? (position.speed * 3.6).round()
        : 0;
    _live.send(me.dx, me.dy, speedKmh: speed);
    final next = event == null ? null : _desiredStop(event.places);
    if (next != null) {
      _StopMemory.write(widget.eventId, next);
    }
    setState(() {
      _loading = false;
      if (_follow) {
        _overview = false;
        _aim(_firstPerson(me, close: false));
      }
    });
    if (event == null || _routing) {
      return;
    }
    final loaded = _roadFor == -1 ? null : _roadFor;
    final offRoute = next != null && next == loaded && _leftTheRoad(me);
    final cooled =
        _reroutedAt == null ||
        DateTime.now().difference(_reroutedAt!) > const Duration(seconds: 30);
    final holding =
        _held != null &&
        next == _held &&
        _reroutedAt != null &&
        DateTime.now().difference(_reroutedAt!) < const Duration(seconds: 20);
    if (next != loaded && !holding) {
      _loadLeg(event.places, next);
    } else if (offRoute && cooled) {
      _reroutedAt = DateTime.now();
      _loadLeg(event.places, next);
    }
  }

  void _toggleStops() {
    if (_stopsAnim.status == AnimationStatus.forward ||
        _stopsAnim.status == AnimationStatus.completed) {
      _stopsAnim.reverse();
    } else {
      _stopsAnim.forward();
    }
  }

  void _chooseStop(int index) {
    final event = findEventById(widget.eventId);
    if (event == null || index < 0 || index >= event.places.length) {
      return;
    }
    _picked = index;
    _from = index;
    _StopMemory.write(widget.eventId, index);
    _stopsAnim.reverse();
    if (index == _roadFor && _road.isNotEmpty) {
      setState(() => _target = index);
      return;
    }
    _loadLeg(event.places, index);
  }

  void _updateHeading(Position position, Offset me) {
    if (_moving && position.heading >= 0) {
      _heading = position.heading;
      return;
    }
    final along = _bearingAlongRoad(me);
    if (along != null) {
      _heading = along;
    } else if (position.heading >= 0) {
      _heading = position.heading;
    }
  }

  void _aim(CameraPosition camera) {
    _drive = camera;
    _driveToken += 1;
  }

  CameraPosition _firstPerson(Offset me, {required bool close}) {
    final zoom = close ? 18.0 : (_zoom >= 15 ? _zoom : 18.0);
    return CameraPosition(
      target: LatLng(me.dx, me.dy),
      zoom: zoom,
      tilt: 67,
      bearing: _heading,
    );
  }

  void _onCamera(CameraPosition position, bool fromUser) {
    _zoom = position.zoom;
    _seen = position;
    if (!fromUser || !_follow) {
      return;
    }
    setState(() => _follow = false);
  }

  void _onIdle() {
    final seen = _seen;
    if (seen == null || _follow) {
      return;
    }
    if (seen.zoom < 15) {
      setState(() {
        _overview = true;
        if (seen.tilt > 1) {
          _aim(
            CameraPosition(
              target: seen.target,
              zoom: seen.zoom,
              bearing: seen.bearing,
              tilt: 0,
            ),
          );
        }
      });
    } else if (seen.tilt < 40) {
      setState(() {
        _overview = false;
        _aim(
          CameraPosition(
            target: seen.target,
            zoom: seen.zoom,
            bearing: seen.bearing,
            tilt: 67,
          ),
        );
      });
    }
  }

  void _locate() {
    final me = _me;
    if (me == null) {
      return;
    }
    setState(() {
      _follow = true;
      _overview = false;
      _note = null;
      _aim(_firstPerson(me, close: true));
    });
  }

  int? _desiredStop(List<MapPlace> places) {
    final me = _me;
    if (me == null) {
      return null;
    }
    final picked = _picked;
    if (picked != null &&
        picked >= 0 &&
        picked < places.length &&
        places[picked].isReal) {
      final place = places[picked];
      if (_meters(me.dx, me.dy, place.x, place.y) > _arriveMeters) {
        return picked;
      }
      _picked = null;
      _from = picked + 1;
    }
    for (var i = _from; i < places.length; i++) {
      final place = places[i];
      if (!place.isReal) {
        continue;
      }
      if (_meters(me.dx, me.dy, place.x, place.y) > _arriveMeters) {
        return i;
      }
      _from = i + 1;
    }
    return null;
  }

  /// True when the car has left the drawn line. Checked on GPS updates, and a
  /// new route is requested at most once every 30 seconds. 
  bool _leftTheRoad(Offset me) {
    if (!_moving || _road.length < 2) {
      return false;
    }
    for (final point in _road) {
      if (_meters(me.dx, me.dy, point.latitude, point.longitude) <=
          _offRouteMeters) {
        return false;
      }
    }
    return true;
  }

  void _advanceStep() {
    final me = _me;
    if (me == null) {
      return;
    }
    while (_step < _steps.length - 1) {
      final end = _steps[_step];
      final x = end.x;
      final y = end.y;
      if (x == null || y == null) {
        break;
      }
      if (_meters(me.dx, me.dy, x, y) > 40) {
        break;
      }
      _step += 1;
    }
  }

  Future<void> _loadLeg(List<MapPlace> places, int? target) async {
    final me = _me;
    final token = ++_routeToken;
    final previous = _roadFor;
    _routing = true;
    _roadFor = target ?? -1;
    if (me == null || target == null) {
      _routing = false;
      if (mounted && token == _routeToken) {
        setState(() {
          _target = null;
          _road = [];
          _roadId += 1;
          _steps = [];
          _note = me == null ? _note : 'You are at the last stop.';
        });
      }
      return;
    }
    final place = places[target];
    setState(() {
      _target = target;
      _note = null;
    });
    try {
      final data = await Api.post('/api/routes', {
        'places': [
          {'x': me.dx, 'y': me.dy},
          {'x': place.x, 'y': place.y},
        ],
      });
      if (!mounted || token != _routeToken) {
        return;
      }
      final road = (data['points'] as List? ?? [])
          .map((item) {
            final point = item as dynamic;
            return LatLng(
              (point['x'] as num).toDouble(),
              (point['y'] as num).toDouble(),
            );
          })
          .toList();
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
      setState(() {
        _road = road;
        _roadId += 1;
        _roadFor = target;
        _held = null;
        _steps = steps;
        _step = 0;
        _km = (data['distanceKm'] as num?)?.toInt() ?? 0;
        _minutes = (data['minutes'] as num?)?.toInt() ?? 0;
        if (!_moving) {
          final along = _bearingAlongRoad(me);
          if (along != null) {
            _heading = along;
          }
        }
        if (_follow) {
          _aim(_firstPerson(me, close: _zoom < 15));
        }
      });
    } catch (error) {
      if (mounted && token == _routeToken) {
        _roadFor = previous;
        _held = target;
        _reroutedAt = DateTime.now();
        setState(() {
          _note = error is ApiException
              ? error.message
              : 'Could not calculate the route.';
        });
      }
    } finally {
      if (token == _routeToken) {
        _routing = false;
      }
    }
  }

  double? _bearingAlongRoad(Offset me) {
    if (_road.length < 2) {
      return null;
    }
    var nearest = 0;
    var nearestMeters = double.infinity;
    for (var i = 0; i < _road.length; i++) {
      final point = _road[i];
      final meters = _meters(me.dx, me.dy, point.latitude, point.longitude);
      if (meters < nearestMeters) {
        nearestMeters = meters;
        nearest = i;
      }
    }
    var look = nearest;
    for (var i = nearest + 1; i < _road.length; i++) {
      look = i;
      final point = _road[i];
      final start = _road[nearest];
      if (_meters(
            start.latitude,
            start.longitude,
            point.latitude,
            point.longitude,
          ) >
          30) {
        break;
      }
    }
    if (look == nearest) {
      return null;
    }
    final next = _road[look];
    return _bearing(me.dx, me.dy, next.latitude, next.longitude);
  }

  double _bearing(double lat1, double lng1, double lat2, double lng2) {
    final phi1 = lat1 * math.pi / 180;
    final phi2 = lat2 * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final y = math.sin(dLng) * math.cos(phi2);
    final x =
        math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  double _meters(double lat1, double lng1, double lat2, double lng2) {
    const earth = 6371000.0;
    double rad(double degrees) => degrees * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earth * math.asin(math.sqrt(a));
  }

  String _formatMeters(double meters) {
    if (meters < 950) {
      final rounded = ((meters / 10).round() * 10).clamp(10, 990);
      return '$rounded m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String _maneuver(RouteStep step) {
    switch (step.maneuver) {
      case 'TURN_LEFT':
        return 'Turn left';
      case 'TURN_RIGHT':
        return 'Turn right';
      case 'TURN_SLIGHT_LEFT':
        return 'Slight left';
      case 'TURN_SLIGHT_RIGHT':
        return 'Slight right';
      case 'TURN_SHARP_LEFT':
        return 'Sharp left';
      case 'TURN_SHARP_RIGHT':
        return 'Sharp right';
      case 'UTURN_LEFT':
      case 'UTURN_RIGHT':
        return 'Make a U-turn';
      case 'ROUNDABOUT_LEFT':
      case 'ROUNDABOUT_RIGHT':
        return 'Roundabout';
      case 'FORK_LEFT':
        return 'Keep left';
      case 'FORK_RIGHT':
        return 'Keep right';
      case 'RAMP_LEFT':
        return 'Take the left ramp';
      case 'RAMP_RIGHT':
        return 'Take the right ramp';
      case 'MERGE':
        return 'Merge';
      case 'DEPART':
      case 'STRAIGHT':
      case 'NAME_CHANGE':
        return 'Continue';
      case '':
        break;
      default:
        return 'Continue';
    }
    final text = step.instruction.toLowerCase();
    if (text.contains('u-turn')) {
      return 'Make a U-turn';
    }
    if (text.contains('slight left')) {
      return 'Slight left';
    }
    if (text.contains('slight right')) {
      return 'Slight right';
    }
    if (text.contains('sharp left')) {
      return 'Sharp left';
    }
    if (text.contains('sharp right')) {
      return 'Sharp right';
    }
    if (text.contains('roundabout')) {
      return 'Roundabout';
    }
    if (text.contains('left')) {
      return 'Turn left';
    }
    if (text.contains('right')) {
      return 'Turn right';
    }
    return 'Continue';
  }

  @override
  Widget build(BuildContext context) {
    final event = findEventById(widget.eventId);
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.route_outlined,
          title: 'Event not found',
          message: 'This drive is not in the sample list.',
        ),
      );
    }

    final me = _me;
    final target = _target != null && _target! < event.places.length
        ? event.places[_target!]
        : null;
    final step = _steps.isEmpty
        ? null
        : _steps[_step.clamp(0, _steps.length - 1)];
    final distance = step == null || me == null
        ? ''
        : _formatMeters(
            step.x == null || step.y == null
                ? step.meters.toDouble()
                : _meters(me.dx, me.dy, step.x!, step.y!),
          );
    final maneuver = _note ??
        (_loading
            ? 'Finding your location…'
            : step == null
            ? (target == null ? '' : 'Continue')
            : _maneuver(step));
    final pins = <MapPin>[
      for (var i = 0; i < event.places.length; i++)
        if (event.places[i].isReal)
          MapPin(
            point: event.places[i].point,
            label: event.places[i].name,
            child: _StopPin(number: '${i + 1}', active: i == _target),
          ),
      for (final driver in _drivers)
        if (driver.mapY.abs() > 2 &&
            (me == null || _meters(me.dx, me.dy, driver.mapX, driver.mapY) > 25))
          MapPin(
            point: Offset(driver.mapX, driver.mapY),
            label: driver.name,
            child: _DriverPin(driver: driver),
          ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(title: Text(event.name)),
      body: Stack(
        children: [
          Positioned.fill(
            child: Map(
              navigation: true,
              road: _road,
              roadId: _roadId,
              pins: pins,
              driveCamera: _drive,
              driveToken: _driveToken,
              myLocation: me != null,
              padding: EdgeInsets.fromLTRB(
                0,
                _overview ? 16 : 120,
                0,
                _overview ? 16 : 210,
              ),
              onCameraMove: _onCamera,
              onCameraIdle: _onIdle,
            ),
          ),
          if (maneuver.isNotEmpty || event.places.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              top: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Banner(
                    distance: _note == null && !_loading ? distance : '',
                    title: maneuver,
                    detail: target == null
                        ? 'Choose a stop'
                        : '${target.name}  ·  $_km km  ·  $_minutes min',
                    onTap: _toggleStops,
                    iconTurns: _stopsAnim,
                  ),
                  SizeTransition(
                    sizeFactor: CurvedAnimation(
                      parent: _stopsAnim,
                      curve: Curves.easeOutCubic,
                    ),
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _StopChooser(
                        places: event.places,
                        current: _target,
                        onPick: _chooseStop,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _LocateButton(onPressed: me == null ? null : _locate),
                      const SizedBox(height: 10),
                      WalkieButton(onTalk: _voice.setTalking),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _DriverList(drivers: _drivers),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.distance,
    required this.title,
    required this.detail,
    required this.onTap,
    required this.iconTurns,
  });

  final String distance;
  final String title;
  final String detail;
  final VoidCallback onTap;
  final Animation<double> iconTurns;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF0000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (distance.isNotEmpty)
                        Text(
                          distance,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      Text(title, style: Theme.of(context).textTheme.titleSmall),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                RotationTransition(
                  turns: Tween<double>(begin: 0, end: 0.5).animate(iconTurns),
                  child: const Icon(Icons.expand_more, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StopChooser extends StatelessWidget {
  const _StopChooser({
    required this.places,
    required this.current,
    required this.onPick,
  });

  final List<MapPlace> places;
  final int? current;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final stops = <int>[
      for (var i = 0; i < places.length; i++)
        if (places[i].isReal) i,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF0000000),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 240),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: stops.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final placeIndex = stops[index];
            final place = places[placeIndex];
            final selected = placeIndex == current;
            return ListTile(
              dense: true,
              onTap: () => onPick(placeIndex),
              leading: _StopPin(
                number: '${placeIndex + 1}',
                active: selected,
              ),
              title: Text(
                place.name,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              trailing: selected
                  ? const Icon(Icons.check, color: Color(0xFF3B82F6), size: 18)
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xF0000000),
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      child: IconButton(
        onPressed: onPressed,
        icon: const Icon(Icons.my_location),
        color: Colors.white,
        tooltip: 'Locate me',
      ),
    );
  }
}

class _StopPin extends StatelessWidget {
  const _StopPin({required this.number, required this.active});

  final String number;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        shape: BoxShape.circle,
        border: Border.all(color: active ? const Color(0xFF3B82F6) : Colors.white),
      ),
      child: Text(
        number,
        style: const TextStyle(
          fontFamily: appFont,
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DriverPin extends StatelessWidget {
  const _DriverPin({required this.driver});

  final LiveDriver driver;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MemberAvatar(name: driver.name, radius: 16),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xE6000000),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '${driver.speedKmh} km/h',
            style: const TextStyle(
              fontFamily: appFont,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverList extends StatelessWidget {
  const _DriverList({required this.drivers});

  final List<LiveDriver> drivers;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF0000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              drivers.length == 1
                  ? '1 person navigating'
                  : '${drivers.length} people navigating',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            if (drivers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No one has started navigation yet.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else
              for (final driver in drivers)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      MemberAvatar(name: driver.name, radius: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          driver.name,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        '${driver.speedKmh} km/h',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
