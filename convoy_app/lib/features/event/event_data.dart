import 'dart:math';
import 'dart:ui';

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

  // Fractions of the demo map, from 0 to 1.
  final double x;
  final double y;

  Offset get point => Offset(x, y);
}

class EventJoiner {
  EventJoiner({required this.name, required this.carLabel});

  final String name;
  final String carLabel;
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
  name: 'Current location',
  address: 'Kuala Lumpur',
  x: 0.47,
  y: 0.48,
);

const MapPlace placeTeknologi = MapPlace(
  name: 'Jalan Teknologi 2',
  address: 'Jalan Teknologi 2, Kuala Lumpur',
  x: 0.46,
  y: 0.62,
);

const MapPlace placeGenting = MapPlace(
  name: 'Genting Highlands',
  address: 'Genting Highlands, Pahang, Malaysia',
  x: 0.70,
  y: 0.16,
);

const MapPlace placeGentingOutlets = MapPlace(
  name: 'Genting Highlands Premium Outlets',
  address: 'KM13, 69000 Genting Highlands, Pahang',
  x: 0.66,
  y: 0.20,
);

const MapPlace placeGentingSempah = MapPlace(
  name: 'Genting Sempah',
  address: 'Genting Sempah, Bentong, Pahang',
  x: 0.62,
  y: 0.24,
);

const MapPlace placeGentingSky = MapPlace(
  name: 'Genting SkyWorlds Hotel',
  address: 'Genting Highlands, Pahang, Malaysia',
  x: 0.74,
  y: 0.18,
);

const MapPlace placeUtar = MapPlace(
  name: 'Universiti Tunku Abdul Rahman',
  address: 'Jalan Sungai Long, Kajang',
  x: 0.56,
  y: 0.44,
);

const MapPlace placeWilayah = MapPlace(
  name: 'Masjid Wilayah',
  address: 'Jalan Duta, Kuala Lumpur',
  x: 0.36,
  y: 0.32,
);

const MapPlace placeDuta = MapPlace(
  name: 'Jalan Duta',
  address: 'Jalan Duta, Kuala Lumpur',
  x: 0.30,
  y: 0.40,
);

const MapPlace placeTandang = MapPlace(
  name: 'Lorong Tandang',
  address: 'Lorong Tandang B, Petaling Jaya',
  x: 0.26,
  y: 0.56,
);

const MapPlace placeP10 = MapPlace(
  name: 'Jalan P10/18',
  address: 'Taman Perindustrian, Selangor',
  x: 0.32,
  y: 0.74,
);

const MapPlace placeKlcc = MapPlace(
  name: 'KLCC',
  address: 'Kuala Lumpur City Centre',
  x: 0.52,
  y: 0.38,
);

const MapPlace placeBatuCaves = MapPlace(
  name: 'Batu Caves',
  address: 'Gombak, Selangor',
  x: 0.50,
  y: 0.14,
);

const List<MapPlace> samplePlaces = [
  placeTeknologi,
  placeGenting,
  placeGentingOutlets,
  placeGentingSempah,
  placeGentingSky,
  placeUtar,
  placeWilayah,
  placeDuta,
  placeTandang,
  placeP10,
  placeKlcc,
  placeBatuCaves,
];

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<AppEvent> mockEvents = [
  AppEvent(
    id: 'e-sunset',
    kind: EventKind.carMeet,
    name: 'Sunset Espresso',
    description: 'Coffee and cars before the light goes.',
    starts: DateTime(2026, 11, 14, 19),
    ends: DateTime(2026, 11, 14, 22),
    places: const [placeTeknologi],
    isPublic: true,
    hostedByMe: true,
    hostName: 'You',
    inMyList: true,
    going: 18,
    distanceKm: 11,
    carLabel: 'Honda Accord',
    joiners: [
      EventJoiner(name: 'Aina Rahman', carLabel: 'Honda Civic'),
      EventJoiner(name: 'Daniel Tan', carLabel: 'Toyota 86'),
      EventJoiner(name: 'Hafiz', carLabel: 'BMW 320i'),
    ],
  ),
  AppEvent(
    id: 'e-genting',
    kind: EventKind.drive,
    name: 'Genting Night Run',
    description: 'Night run up to Genting, with one pit stop.',
    starts: DateTime(2026, 11, 16, 1, 45),
    places: const [placeTeknologi, placeUtar, placeGenting],
    isPublic: true,
    hostedByMe: true,
    hostName: 'You',
    inMyList: true,
    going: 6,
    distanceKm: 86,
    carLabel: 'Honda Accord',
    joiners: [
      EventJoiner(name: 'Aina Rahman', carLabel: 'Honda Civic'),
      EventJoiner(name: 'Sarah Ong', carLabel: 'Mazda 3'),
    ],
  ),
  AppEvent(
    id: 'e-mosque',
    kind: EventKind.drive,
    name: 'Roll To Mosque',
    description: 'Short morning roll to Masjid Wilayah.',
    starts: DateTime(2026, 11, 29, 4, 30),
    places: const [placeDuta, placeWilayah],
    isPublic: true,
    hostedByMe: false,
    hostName: 'Hafiz',
    inMyList: false,
    going: 7,
    distanceKm: 3.9,
  ),
  AppEvent(
    id: 'e-night',
    kind: EventKind.carMeet,
    name: 'Night Meet',
    description: 'Late cars and a quiet lot in Petaling Jaya.',
    starts: DateTime(2026, 11, 21, 21),
    ends: DateTime(2026, 11, 21, 23, 30),
    places: const [placeTandang],
    isPublic: true,
    hostedByMe: false,
    hostName: 'Daniel Tan',
    inMyList: false,
    going: 7,
    distanceKm: 8.3,
  ),
  AppEvent(
    id: 'e-badhp',
    kind: EventKind.carMeet,
    name: 'Bad Hp Cars',
    description: 'Morning meet before the shops open.',
    starts: DateTime(2026, 11, 14, 11),
    ends: DateTime(2026, 11, 14, 14),
    places: const [placeP10],
    isPublic: true,
    hostedByMe: false,
    hostName: 'Mei Ling',
    inMyList: false,
    going: 3,
    distanceKm: 11,
  ),
];

AppEvent? findEventById(String id) {
  for (final event in mockEvents) {
    if (event.id == id) {
      return event;
    }
  }
  return null;
}

List<AppEvent> myEvents() {
  final events = <AppEvent>[];
  for (final event in mockEvents) {
    if (event.inMyList) {
      events.add(event);
    }
  }
  events.sort((a, b) => a.starts.compareTo(b.starts));
  return events;
}

void joinEvent(AppEvent event, {required String carLabel}) {
  if (event.inMyList) {
    return;
  }
  event.inMyList = true;
  event.going = event.going + 1;
  event.myCarLabel = carLabel;
  event.joiners.add(EventJoiner(name: 'You', carLabel: carLabel));
}

void leaveEvent(AppEvent event) {
  if (!event.inMyList || event.hostedByMe) {
    return;
  }
  event.inMyList = false;
  event.myCarLabel = null;
  event.joiners.removeWhere((joiner) => joiner.name == 'You');
  if (event.going > 0) {
    event.going = event.going - 1;
  }
  mockLiveDrivers.removeWhere(
    (driver) => driver.eventId == event.id && driver.name == 'You',
  );
}

void removeJoiner(AppEvent event, EventJoiner joiner) {
  final removed = event.joiners.remove(joiner);
  if (!removed) {
    return;
  }
  if (event.going > 1) {
    event.going = event.going - 1;
  }
  mockLiveDrivers.removeWhere(
    (driver) => driver.eventId == event.id && driver.name == joiner.name,
  );
}

void stopEvent(AppEvent event) {
  event.started = false;
  mockLiveDrivers.removeWhere((driver) => driver.eventId == event.id);
}

// Inserts a stop before the destination and refreshes the distance.
bool addStop(AppEvent event, MapPlace place) {
  if (event.kind != EventKind.drive || event.places.length < 2) {
    return false;
  }
  if (event.places.any((stop) => stop.name == place.name)) {
    return false;
  }
  event.places.insert(event.places.length - 1, place);
  event.distanceKm = estimateKm(event.places).toDouble();
  return true;
}

List<MapPlace> suggestStops(AppEvent event) {
  if (event.places.length < 2) {
    return const [];
  }
  final used = event.places.map((place) => place.name).toSet();
  final start = event.places.first;
  final end = event.places.last;
  final midX = (start.x + end.x) / 2;
  final midY = (start.y + end.y) / 2;
  final candidates = samplePlaces
      .where((place) => !used.contains(place.name))
      .toList();
  candidates.sort((a, b) {
    final aScore = _near(a, midX, midY);
    final bScore = _near(b, midX, midY);
    return aScore.compareTo(bScore);
  });
  if (candidates.length <= 3) {
    return candidates;
  }
  return candidates.sublist(0, 3);
}

double _near(MapPlace place, double x, double y) {
  final dx = place.x - x;
  final dy = place.y - y;
  return dx * dx + dy * dy;
}

void deleteEvent(String id) {
  mockEvents.removeWhere((event) => event.id == id);
  mockLiveDrivers.removeWhere((driver) => driver.eventId == id);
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

final List<LiveDriver> mockLiveDrivers = [];

List<LiveDriver> driversFor(String eventId) {
  return mockLiveDrivers.where((driver) => driver.eventId == eventId).toList();
}

bool isNavigating(String eventId, String name) {
  return driversFor(eventId).any((driver) => driver.name == name);
}

void startEvent(AppEvent event) {
  if (event.started) {
    return;
  }
  event.started = true;
  mockLiveDrivers.addAll([
    LiveDriver(
      eventId: event.id,
      name: 'Aina Rahman',
      speedKmh: 78,
      mapX: 0.38,
      mapY: 0.46,
    ),
    LiveDriver(
      eventId: event.id,
      name: 'Daniel Tan',
      speedKmh: 64,
      mapX: 0.58,
      mapY: 0.55,
    ),
    LiveDriver(
      eventId: event.id,
      name: 'Hafiz',
      speedKmh: 71,
      mapX: 0.50,
      mapY: 0.34,
    ),
  ]);
}

void startNavigation(AppEvent event, String name) {
  if (!event.started || isNavigating(event.id, name)) {
    return;
  }
  mockLiveDrivers.add(
    LiveDriver(
      eventId: event.id,
      name: name,
      speedKmh: 72,
      mapX: 0.46,
      mapY: 0.62,
    ),
  );
}

int estimateKm(List<MapPlace> places) {
  if (places.length < 2) {
    return 0;
  }
  var km = 0.0;
  for (var i = 1; i < places.length; i++) {
    final dx = places[i].x - places[i - 1].x;
    final dy = places[i].y - places[i - 1].y;
    km += sqrt(dx * dx + dy * dy) * 160;
  }
  return km.round();
}

int estimateMinutes(int km) {
  if (km <= 0) {
    return 0;
  }
  return (km * 1.35).round();
}

double distanceFromCentre(MapPlace place) {
  const centreX = 0.47;
  const centreY = 0.50;
  final dx = place.x - centreX;
  final dy = place.y - centreY;
  return sqrt(dx * dx + dy * dy) * 42;
}
