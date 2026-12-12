import 'dart:math';
import 'dart:ui';

import 'package:convoy_app/core/api/api.dart';

enum EventKind { carMeet, drive }

class MapPlace {
  const MapPlace({
    required this.name,
    required this.address,
    required this.x,
    required this.y,
  });

  final String name;
  final String address;

  // Latitude and longitude.
  final double x;
  final double y;

  bool get isReal => y.abs() > 2;

  Offset get point => Offset(x, y);
}

class EventJoiner {
  EventJoiner({required this.name, required this.carLabel, this.userId});

  final String name;
  final String carLabel;
  final String? userId;
}

class AppEvent {
  AppEvent({
    required this.id,
    required this.kind,
    required this.name,
    required this.description,
    required this.starts,
    required List<MapPlace> places,
    required this.isPublic,
    required this.hostedByMe,
    required this.hostName,
    required this.inMyList,
    required this.going,
    required this.distanceKm,
    this.ends,
    this.capacity,
    this.carLabel,
    this.myCarLabel,
    this.started = false,
    List<EventJoiner>? joiners,
  }) : places = List<MapPlace>.from(places),
       joiners = List<EventJoiner>.from(joiners ?? const []);

  final String id;
  final EventKind kind;
  final String name;
  final String description;
  final DateTime starts;
  final DateTime? ends;
  final List<MapPlace> places;
  final bool isPublic;
  final bool hostedByMe;
  final String hostName;
  bool inMyList;
  int going;
  double distanceKm;

  // Null means the meet has no car limit.
  final int? capacity;
  final String? carLabel;

  // The car the signed-in person chose when they joined.
  String? myCarLabel;

  // People who joined, other than the host.
  final List<EventJoiner> joiners;

  // The host flips this on. Joiners can navigate only after that.
  bool started;

  String get kindLabel => kind == EventKind.carMeet ? 'Car Meet' : 'Drive';

  String get whereLabel {
    if (places.isEmpty) {
      return 'Location not set';
    }
    if (kind == EventKind.drive) {
      final count = places.length;
      return count == 1 ? '1 stop' : '$count stops';
    }
    return places.first.name;
  }

  String get status {
    final now = DateTime.now();
    final end = ends ?? starts.add(const Duration(hours: 3));
    if (now.isBefore(starts)) {
      return 'Upcoming';
    }
    if (now.isAfter(end)) {
      return 'Completed';
    }
    return 'Active';
  }

  // Drives pin the destination. Meets pin the gathering spot.
  MapPlace? get pinPlace {
    if (places.isEmpty) {
      return null;
    }
    if (kind == EventKind.drive) {
      return places.last;
    }
    return places.first;
  }
}

const MapPlace placeCurrent = MapPlace(
  name: 'Kuala Lumpur',
  address: 'City centre, Kuala Lumpur',
  x: 3.1390,
  y: 101.6869,
);

final List<AppEvent> dataEvents = [];

AppEvent _eventFrom(Map<String, dynamic> json) {
  final kind = json['kind'] == 'car_meet' ? EventKind.carMeet : EventKind.drive;
  final places = (json['places'] as List).map((item) {
    final place = item as Map<String, dynamic>;
    return MapPlace(
      name: place['name'] as String,
      address: place['address'] as String? ?? '',
      x: (place['x'] as num).toDouble(),
      y: (place['y'] as num).toDouble(),
    );
  }).toList();
  return AppEvent(
    id: json['id'] as String,
    kind: kind,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    starts: DateTime.parse(json['starts'] as String).toLocal(),
    ends: json['ends'] == null
        ? null
        : DateTime.parse(json['ends'] as String).toLocal(),
    places: places,
    isPublic: json['isPublic'] as bool,
    hostedByMe: json['hostedByMe'] as bool,
    hostName: json['hostName'] as String,
    inMyList: json['inMyList'] as bool,
    going: json['going'] as int,
    distanceKm: (json['distanceKm'] as num).toDouble(),
    capacity: json['capacity'] as int?,
    carLabel: json['carLabel'] as String?,
    myCarLabel: json['myCarLabel'] as String?,
    started: json['started'] as bool? ?? false,
    joiners: (json['joiners'] as List).map((item) {
      final joiner = item as Map<String, dynamic>;
      return EventJoiner(
        userId: joiner['userId'] as String?,
        name: joiner['name'] as String,
        carLabel: joiner['carLabel'] as String,
      );
    }).toList(),
  );
}

Future<void> reloadEvents() async {
  final data = await Api.get('/api/events');
  final events = (data['events'] as List)
      .map((item) => _eventFrom(item as Map<String, dynamic>))
      .toList();
  dataEvents
    ..clear()
    ..addAll(events);
}

Future<String?> createEvent({
  required String kind,
  required String name,
  required String description,
  required DateTime starts,
  DateTime? ends,
  required bool isPublic,
  required String carId,
  required double distanceKm,
  int? capacity,
  required List<MapPlace> places,
  List<String> invites = const [],
}) async {
  try {
    await Api.post('/api/events', {
      'kind': kind,
      'name': name,
      'description': description,
      'startsAt': starts.toUtc().toIso8601String(),
      'endsAt': ends?.toUtc().toIso8601String(),
      'isPublic': isPublic,
      'carId': carId,
      'distanceKm': distanceKm,
      'capacity': capacity,
      'places': [
        for (final place in places)
          {
            'name': place.name,
            'address': place.address,
            'x': place.x,
            'y': place.y,
          },
      ],
      'invites': invites,
    });
    await reloadEvents();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

AppEvent? findEventById(String id) {
  for (final event in dataEvents) {
    if (event.id == id) {
      return event;
    }
  }
  return null;
}

List<AppEvent> myEvents() {
  final events = <AppEvent>[];
  for (final event in dataEvents) {
    if (event.inMyList) {
      events.add(event);
    }
  }
  events.sort((a, b) => a.starts.compareTo(b.starts));
  return events;
}

Future<String?> joinEvent(AppEvent event, {required String carId}) async {
  return _eventCall(() => Api.post('/api/events/${event.id}/join', {'carId': carId}));
}

Future<String?> leaveEvent(AppEvent event) async {
  return _eventCall(() => Api.post('/api/events/${event.id}/leave'));
}

Future<String?> removeJoiner(AppEvent event, EventJoiner joiner) async {
  final userId = joiner.userId;
  if (userId == null) {
    return 'Cannot remove this driver.';
  }
  return _eventCall(
    () => Api.delete('/api/events/${event.id}/participants/$userId'),
  );
}

Future<String?> stopEvent(AppEvent event) async {
  return _eventCall(() => Api.post('/api/events/${event.id}/stop'));
}

Future<bool> addStop(AppEvent event, MapPlace place) async {
  if (event.kind != EventKind.drive || event.places.length < 2) {
    return false;
  }
  if (event.places.any((stop) => stop.name == place.name)) {
    return false;
  }
  try {
    await Api.post('/api/events/${event.id}/stops', {
      'name': place.name,
      'address': place.address,
      'x': place.x,
      'y': place.y,
    });
    await reloadEvents();
    return true;
  } on ApiException {
    return false;
  }
}

Future<String?> deleteEvent(String id) async {
  return _eventCall(() => Api.delete('/api/events/$id'));
}

Future<String?> _eventCall(Future<Map<String, dynamic>> Function() call) async {
  try {
    await call();
    await reloadEvents();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

class LiveDriver {
  LiveDriver({
    required this.eventId,
    required this.name,
    required this.speedKmh,
    required this.mapX,
    required this.mapY,
  });

  final String eventId;
  final String name;
  final int speedKmh;
  final double mapX;
  final double mapY;
}

Future<String?> startEvent(AppEvent event) async {
  return _eventCall(() => Api.post('/api/events/${event.id}/start'));
}

int estimateKm(List<MapPlace> places) {
  if (places.length < 2) {
    return 0;
  }
  final real = places.any((place) => place.isReal);
  var km = 0.0;
  for (var i = 1; i < places.length; i++) {
    if (real) {
      km += _kmBetween(places[i - 1], places[i]);
    } else {
      final dx = places[i].x - places[i - 1].x;
      final dy = places[i].y - places[i - 1].y;
      km += sqrt(dx * dx + dy * dy) * 160;
    }
  }
  return km.round();
}

double _kmBetween(MapPlace from, MapPlace to) {
  const earth = 6371.0;
  double rad(double degrees) => degrees * pi / 180;
  final dLat = rad(to.x - from.x);
  final dLng = rad(to.y - from.y);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(rad(from.x)) * cos(rad(to.x)) * pow(sin(dLng / 2), 2);
  return 2 * earth * asin(sqrt(h));
}

int estimateMinutes(int km) {
  if (km <= 0) {
    return 0;
  }
  return (km * 1.35).round();
}

double distanceFromCentre(MapPlace place) {
  if (place.isReal) {
    return _kmBetween(
      place,
      const MapPlace(name: 'KL', address: '', x: 3.1390, y: 101.6869),
    );
  }
  const centreX = 0.47;
  const centreY = 0.50;
  final dx = place.x - centreX;
  final dy = place.y - centreY;
  return sqrt(dx * dx + dy * dy) * 42;
}
