import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/dismiss_keyboard.dart';
import 'package:convoy_app/features/event/event_data.dart';

// Local replies for the trip planner. A later phase sends the same chat to Gemini.
Future<void> showJuneChat(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF000000),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) {
      return const FractionallySizedBox(heightFactor: 0.92, child: _JuneChat());
    },
  );
}

class _JuneChat extends StatefulWidget {
  const _JuneChat();

  @override
  State<_JuneChat> createState() => _JuneChatState();
}

class _JuneChatState extends State<_JuneChat> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Msg>[
    _Msg.june(
      'I\'m June. Ask me how the app works, or ask me to suggest a stop for a drive.',
    ),
  ];

  @override
  void dispose() {
    dismissKeyboard();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty) {
      return;
    }
    _input.clear();
    setState(() => _messages.add(_Msg.user(text)));
    _jump();
    final reply = _replyFor(text);
    if (reply != null) {
      setState(() => _messages.add(reply));
      _jump();
      return;
    }
    await _ask(text);
  }

  Future<void> _pickEvent(AppEvent event) async {
    setState(() => _messages.add(_Msg.user(event.name)));
    if (event.kind != EventKind.drive || event.places.length < 2) {
      setState(() {
        _messages.add(
          _Msg.june(
            '${event.name} is a car meet, so it has one gathering spot. Pick a drive if you want a stop added to the route.',
          ),
        );
      });
      _jump();
      return;
    }
    await _ask('Suggest a few stops along this drive.', event: event);
  }

  Future<void> _ask(String message, {AppEvent? event}) async {
    final thinking = _Msg.june('One moment.');
    setState(() => _messages.add(thinking));
    _jump();
    try {
      final data = await Api.post('/api/june', {
        'message': message,
        'places': event == null
            ? const <String>[]
            : [for (final place in event.places) place.name],
      });
      final stops = (data['places'] as List? ?? []).map((item) {
        final json = item as Map<String, dynamic>;
        return MapPlace(
          name: json['name'] as String,
          address: json['address'] as String? ?? '',
          x: (json['x'] as num).toDouble(),
          y: (json['y'] as num).toDouble(),
        );
      }).toList();
      final reply = _Msg.june(
        data['reply'] as String? ?? 'Here are a few places.',
        event: event,
        stops: stops.isEmpty ? null : stops,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        final index = _messages.indexOf(thinking);
        if (index >= 0) {
          _messages[index] = reply;
        } else {
          _messages.add(reply);
        }
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        final index = _messages.indexOf(thinking);
        final reply = _Msg.june(error.message);
        if (index >= 0) {
          _messages[index] = reply;
        }
      });
    }
    _jump();
  }

  Future<void> _addStop(_Msg message, MapPlace place) async {
    final event = message.event;
    if (event == null) {
      return;
    }
    final added = await addStop(event, place);
    if (!mounted) {
      return;
    }
    setState(() {
      if (added) {
        message.added.add(place.name);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? '${place.name} added to ${event.name}'
              : '${place.name} is already on ${event.name}',
        ),
      ),
    );
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  _Msg? _replyFor(String text) {
    final q = text.toLowerCase();
    if (q.contains('stop') ||
        (q.contains('suggest') &&
            (q.contains('trip') ||
                q.contains('drive') ||
                q.contains('place') ||
                q.contains('route')))) {
      final events = myEvents();
      if (events.isEmpty) {
        return _Msg.june(
          'You haven\'t joined an event yet. Create a drive from Maps, then ask me again.',
        );
      }
      return _Msg.june('Which event should I add a stop to?', events: events);
    }
    if (q.contains('club') && q.contains('creat')) {
      return _Msg.june(
        'Open Clubs and tap the plus. Choose a unique handle, a name, and a cover, then invite friends. A public club can be joined by anyone. A private club is invite only.',
      );
    }
    if (q.contains('club') && (q.contains('join') || q.contains('browse'))) {
      return _Msg.june(
        'Open Clubs and switch to Browse. A public club joins straight away. A private club needs an invite, which you accept from Notifications.',
      );
    }
    if (q.contains('start') && q.contains('event')) {
      return _Msg.june(
        'Open an event you host and tap Start event. After that, anyone who joined can start navigation and see the others who have started, with location and speed.',
      );
    }
    if (q.contains('join') && q.contains('event')) {
      return _Msg.june(
        'On Maps, switch to Browse and open an event. Tap Join event and choose the car you are taking.',
      );
    }
    if ((q.contains('creat') || q.contains('make') || q.contains('plan')) &&
        (q.contains('event') || q.contains('meet') || q.contains('drive'))) {
      return _Msg.june(
        'Open Maps and tap Create. Choose Car Meet or Drive, then add the name, time, and place or route. On the last step, pick the car you are taking.',
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const _JuneMark(size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'June',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Trip planner',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                children: [
                  for (final message in _messages) ...[
                    _Bubble(message: message),
                    if (message.events != null)
                      for (final event in message.events!)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _EventChoice(
                            event: event,
                            onTap: () => _pickEvent(event),
                          ),
                        ),
                    if (message.stops != null)
                      for (final place in message.stops!)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _StopCard(
                            place: place,
                            note: message.event == null
                                ? place.address
                                : 'Between ${message.event!.places.first.name} and ${message.event!.places.last.name}',
                            added: message.added.contains(place.name),
                            onAdd: () => _addStop(message, place),
                          ),
                        ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final prompt in const [
                    'Create a club',
                    'Join a club',
                    'Create an event',
                    'Join an event',
                    'Start an event',
                    'Suggest a stop',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(prompt),
                        onPressed: () => _send(prompt),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onTapOutside: (_) => dismissKeyboard(),
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask June...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _send,
                    icon: const Icon(CupertinoIcons.arrow_up_circle_fill),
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

class _Msg {
  _Msg.june(this.text, {this.events, this.event, this.stops}) : fromJune = true;

  _Msg.user(this.text)
    : fromJune = false,
      events = null,
      event = null,
      stops = null;

  final bool fromJune;
  final String text;
  final List<AppEvent>? events;
  final AppEvent? event;
  final List<MapPlace>? stops;
  final Set<String> added = {};
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final _Msg message;

  @override
  Widget build(BuildContext context) {
    final mine = !message.fromJune;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mine ? Colors.white : const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              message.text,
              style: TextStyle(
                fontFamily: appFont,
                fontSize: 15,
                height: 1.35,
                color: mine ? Colors.black : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EventChoice extends StatelessWidget {
  const _EventChoice({required this.event, required this.onTap});

  final AppEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.name, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${event.kindLabel}  ·  ${formatWeekdayDate(event.starts)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({
    required this.place,
    required this.note,
    required this.added,
    required this.onAdd,
  });

  final MapPlace place;
  final String note;
  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(CupertinoIcons.map_pin_ellipse),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  place.address,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 4),
                Text(note, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          IconButton(
            onPressed: added ? null : onAdd,
            icon: Icon(added ? CupertinoIcons.checkmark : CupertinoIcons.add),
          ),
        ],
      ),
    );
  }
}

class _JuneMark extends StatelessWidget {
  const _JuneMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF141414),
        border: Border.all(color: const Color.fromARGB(255, 255, 255, 255)),
      ),
      child: Icon(
        CupertinoIcons.sparkles,
        size: size * 0.46,
        color: const Color.fromARGB(255, 255, 255, 255),
      ),
    );
  }
}
