import 'package:socket_io_client/socket_io_client.dart' as io;

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/features/event/event_data.dart';

// Shares one point on the demo map and listens for everyone else.
class LiveLocation {
  io.Socket? _socket;

  void watch({
    required String eventId,
    required void Function(List<LiveDriver> drivers) onUpdate,
  }) {
    final socket = io.io(
      Api.base,
      io.OptionBuilder()
          .setAuth({'token': Api.token})
          .disableAutoConnect()
          .build(),
    );
    socket
      ..onConnect((_) {
        socket.emit('join-event', eventId);
        socket.emit('location', {
          'eventId': eventId,
          'mapX': 0.46,
          'mapY': 0.62,
          'speedKmh': 72,
        });
      })
      ..on('locations', (data) {
        final drivers = <LiveDriver>[];
        for (final item in data as List) {
          final json = item as Map;
          drivers.add(
            LiveDriver(
              eventId: json['eventId'] as String,
              name: json['name'] as String,
              speedKmh: (json['speedKmh'] as num).toInt(),
              mapX: (json['mapX'] as num).toDouble(),
              mapY: (json['mapY'] as num).toDouble(),
            ),
          );
        }
        onUpdate(drivers);
      })
      ..connect();
    _socket = socket;
  }

  void stop() {
    _socket?.dispose();
    _socket = null;
  }
}
