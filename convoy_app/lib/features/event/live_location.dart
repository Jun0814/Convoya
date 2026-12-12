import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/features/event/event_data.dart';

// Shares one point and listens for everyone else on this drive.
class LiveLocation {
  io.Socket? _socket;
  Timer? _poll;
  String? _eventId;
  double? _latitude;
  double? _longitude;
  int _speedKmh = 0;
  DateTime? _sentAt;
  void Function(List<LiveDriver> drivers)? _onUpdate;

  void watch({
    required String eventId,
    required void Function(List<LiveDriver> drivers) onUpdate,
    double? latitude,
    double? longitude,
  }) {
    _eventId = eventId;
    _onUpdate = onUpdate;
    _latitude = latitude;
    _longitude = longitude;
    final socket = io.io(
      Api.base,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': Api.token})
          .disableAutoConnect()
          .build(),
    );
    socket
      ..onConnect((_) {
        socket.emit('join-event', eventId);
        _emit(force: true);
      })
      ..on('locations', _apply);
    _socket = socket;
    socket.connect();
    _pull();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) {
      _pull();
      _post();
    });
  }

  void send(double latitude, double longitude, {int speedKmh = 0}) {
    _latitude = latitude;
    _longitude = longitude;
    _speedKmh = speedKmh;
    _emit(force: false);
    _post();
  }

  Future<void> _pull() async {
    final eventId = _eventId;
    if (eventId == null) {
      return;
    }
    try {
      _apply(await Api.get('/api/events/$eventId/locations'));
    } on ApiException {
      // The next poll tries again.
    }
  }

  Future<void> _post() async {
    final eventId = _eventId;
    final latitude = _latitude;
    final longitude = _longitude;
    if (eventId == null || latitude == null || longitude == null) {
      return;
    }
    final now = DateTime.now();
    if (_sentAt != null && now.difference(_sentAt!).inSeconds < 3) {
      return;
    }
    _sentAt = now;
    try {
      _apply(
        await Api.post('/api/events/$eventId/location', {
          'mapX': latitude,
          'mapY': longitude,
          'speedKmh': _speedKmh,
        }),
      );
    } on ApiException {
      _sentAt = null;
    }
  }

  void _emit({required bool force}) {
    final socket = _socket;
    final eventId = _eventId;
    final latitude = _latitude;
    final longitude = _longitude;
    if (socket == null ||
        eventId == null ||
        latitude == null ||
        longitude == null ||
        !socket.connected) {
      return;
    }
    if (!force && _sentAt != null && DateTime.now().difference(_sentAt!).inSeconds < 3) {
      return;
    }
    socket.emit('location', {
      'eventId': eventId,
      'mapX': latitude,
      'mapY': longitude,
      'speedKmh': _speedKmh,
    });
  }

  void _apply(dynamic data) {
    final raw = data is Map ? data['drivers'] : data;
    if (raw is! List) {
      return;
    }
    final drivers = <LiveDriver>[];
    for (final item in raw) {
      if (item is! Map) {
        continue;
      }
      final speed = item['speedKmh'];
      final x = item['mapX'];
      final y = item['mapY'];
      if (x is! num || y is! num) {
        continue;
      }
      drivers.add(
        LiveDriver(
          eventId: '${item['eventId']}',
          name: '${item['name']}',
          speedKmh: speed is num ? speed.toInt() : int.tryParse('$speed') ?? 0,
          mapX: x.toDouble(),
          mapY: y.toDouble(),
        ),
      );
    }
    _onUpdate?.call(drivers);
  }

  void stop() {
    _poll?.cancel();
    _socket?.dispose();
    _socket = null;
    _onUpdate = null;
  }
}
