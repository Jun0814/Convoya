import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/utils/ios_pickers.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/demo_map.dart';
import 'package:convoy_app/core/widgets/local_photo.dart';
import 'package:convoy_app/core/widgets/mode_switch.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/wizard_page.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/event/place_search.dart';
import 'package:convoy_app/features/notification/notification_data.dart';
import 'package:convoy_app/features/profile/garage.dart';
import 'package:convoy_app/features/profile/invite_picker.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _Stop {
  _Stop(this.place) : key = _next++;

  static int _next = 0;
  final int key;
  final MapPlace place;
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();

  int _step = 0;
  EventKind? _kind;
  late DateTime _start;
  late DateTime _end;
  MapPlace? _meetPlace;
  final List<_Stop> _stops = [];
  bool _isPublic = true;
  bool _openCapacity = true;
  int _capacity = 20;
  final List<String> _invites = [];
  String? _carId;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, now.day, now.hour + 2);
    _end = _start.add(const Duration(hours: 3));
    if (mockCars.isNotEmpty) {
      _carId = mockCars.first.id;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _isMeet => _kind == EventKind.carMeet;

  void _choose(EventKind kind) {
    setState(() {
      _kind = kind;
      _step = 1;
      _error = null;
    });
  }

  void _back() {
    setState(() {
      _step -= 1;
      _error = null;
    });
  }

  void _next() {
    final problem = _problemForStep();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _error = null;
      _step += 1;
      if (_carId == null && mockCars.isNotEmpty) {
        _carId = mockCars.first.id;
      }
    });
  }

  String? _problemForStep() {
    if (_step == 1 && _name.text.trim().isEmpty) {
      return 'Enter an event name.';
    }
    if (_step == 1 && _isMeet && !_end.isAfter(_start)) {
      return 'The end has to be after the start.';
    }
    if (_step == 2 && _isMeet && _meetPlace == null) {
      return 'Choose where everyone meets.';
    }
    if (_step == 2 && !_isMeet && _stops.length < 2) {
      return 'Add a start and an end.';
    }
    return null;
  }

  Future<void> _pickDate({required bool end}) async {
    final current = end ? _end : _start;
    final picked = await showIosDateSheet(
      context: context,
      initial: current,
      firstDate: dateOnly(DateTime.now()),
      lastDate: dateOnly(DateTime.now()).add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      final next = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
      if (end) {
        _end = next;
      } else {
        _start = next;
        if (!_end.isAfter(_start)) {
          _end = _start.add(const Duration(hours: 3));
        }
      }
    });
  }

  Future<void> _pickTime({required bool end}) async {
    final current = end ? _end : _start;
    final picked = await showIosTimeSheet(context: context, initial: current);
    if (picked == null) {
      return;
    }
    setState(() {
      final next = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
      if (end) {
        _end = next;
      } else {
        _start = next;
      }
    });
  }

  Future<void> _addStop() async {
    final place = await pickPlace(context);
    if (!mounted || place == null) {
      return;
    }
    setState(() {
      if (_isMeet) {
        _meetPlace = place;
      } else {
        _stops.add(_Stop(place));
      }
      _error = null;
    });
  }

  void _sameAsStart() {
    if (_stops.isEmpty) {
      return;
    }
    setState(() => _stops.add(_Stop(_stops.first.place)));
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final stop = _stops.removeAt(oldIndex);
      _stops.insert(newIndex, stop);
    });
  }

  Future<void> _save() async {
    final car = _carId == null ? null : findCarById(_carId!);
    if (car == null) {
      setState(() => _error = 'Choose the car you are driving.');
      return;
    }
    final kind = _kind;
    if (kind == null) {
      return;
    }

    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }

    final user = ref.read(authSessionProvider);
    final places = kind == EventKind.carMeet
        ? <MapPlace>[_meetPlace!]
        : _stops.map((stop) => stop.place).toList();
    final km = kind == EventKind.carMeet
        ? distanceFromCentre(places.first)
        : estimateKm(places).toDouble();
    final name = _name.text.trim();

    mockEvents.insert(
      0,
      AppEvent(
        id: const Uuid().v4(),
        kind: kind,
        name: name,
        description: _description.text.trim(),
        starts: _start,
        ends: kind == EventKind.carMeet ? _end : null,
        places: places,
        isPublic: _isPublic,
        hostedByMe: true,
        hostName: user?.name ?? 'You',
        inMyList: true,
        going: 1,
        distanceKm: km,
        capacity: _openCapacity ? null : _capacity,
        carLabel: car.title,
      ),
    );

    for (final username in _invites) {
      pushNotification(
        AppNotification(
          id: const Uuid().v4(),
          title: 'Invitation sent',
          message: '@$username was invited to $name.',
          timeAgo: 'Just now',
          isRead: false,
        ),
      );
    }
    context.pop('created-event');
  }

  @override
  Widget build(BuildContext context) {
    final username = ref.watch(authSessionProvider)?.username;
    final onReview = _step == 4;
    final hideButton = _step == 0;

    return WizardPage(
      title: _title,
      subtitle: _subtitle,
      step: _step + 1,
      stepCount: 5,
      onBack: _step == 0 ? null : _back,
      primaryLabel: hideButton
          ? null
          : (onReview ? 'Create event' : 'Continue'),
      onPrimary: onReview ? _save : _next,
      isLoading: _saving,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_step == 0) _typeChoices(),
          if (_step == 1) _details(),
          if (_step == 2) _places(),
          if (_step == 3) _who(username),
          if (_step == 4) _review(),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ],
      ),
    );
  }

  String get _title {
    switch (_step) {
      case 1:
        return _isMeet ? 'Car meet' : 'Drive';
      case 2:
        return _isMeet ? 'Choose location' : 'Choose roads';
      case 3:
        return 'Who can join?';
      case 4:
        return 'Review';
      default:
        return 'Create an event';
    }
  }

  String? get _subtitle {
    switch (_step) {
      case 0:
        return 'What kind of event are you organizing?';
      case 2:
        return _isMeet
            ? 'Set where everyone meets up.'
            : 'The first stop is the start. Add an end, and any pit stops in between.';
      case 3:
        return _isPublic
            ? 'Public events show on the map and in Browse.'
            : 'Private events stay off Browse. People you invite can still see them.';
      default:
        return null;
    }
  }

  Widget _typeChoices() {
    return Column(
      children: [
        _TypeCard(
          title: 'Car Meet',
          message: 'Gather at a spot. Show builds and catch up with the crew.',
          art: const _MeetArt(height: 72),
          onTap: () => _choose(EventKind.carMeet),
        ),
        const SizedBox(height: 12),
        _TypeCard(
          title: 'Drive',
          message:
              'Plan a route with stops. Roll out together and talk on the way.',
          art: const _DriveArt(height: 72),
          onTap: () => _choose(EventKind.drive),
        ),
      ],
    );
  }

  Widget _details() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: _name,
          label: 'Event name',
          hint: 'Sunset Espresso',
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: _description,
          label: 'Description',
          hint: 'What should people expect?',
          textCapitalization: TextCapitalization.sentences,
          maxLines: 4,
          maxLength: 300,
        ),
        const SizedBox(height: 8),
        Text(
          _isMeet ? 'Starts' : 'When',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _PickerButton(
                icon: CupertinoIcons.calendar,
                label: formatWeekdayDate(_start),
                onPressed: () => _pickDate(end: false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PickerButton(
                icon: CupertinoIcons.time,
                label: formatTime(_start),
                onPressed: () => _pickTime(end: false),
              ),
            ),
          ],
        ),
        if (_isMeet) ...[
          const SizedBox(height: 14),
          Text('Ends', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PickerButton(
                  icon: CupertinoIcons.calendar,
                  label: formatWeekdayDate(_end),
                  onPressed: () => _pickDate(end: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PickerButton(
                  icon: CupertinoIcons.time,
                  label: formatTime(_end),
                  onPressed: () => _pickTime(end: true),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _places() {
    final route = _isMeet
        ? (_meetPlace == null ? const <Offset>[] : [_meetPlace!.point])
        : _stops.map((stop) => stop.place.point).toList();
    final pins = <MapPin>[];
    if (_isMeet && _meetPlace != null) {
      pins.add(
        MapPin(
          point: _meetPlace!.point,
          child: const _NumberPin(number: '1'),
        ),
      );
    } else {
      for (var i = 0; i < _stops.length; i++) {
        pins.add(
          MapPin(
            point: _stops[i].place.point,
            child: _NumberPin(number: '${i + 1}'),
          ),
        );
      }
    }

    final km = _isMeet
        ? 0
        : estimateKm(_stops.map((stop) => stop.place).toList());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DemoMap(route: route, pins: pins),
                ),
                if (!_isMeet && _stops.length >= 2)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Row(
                      children: [
                        _StatPill(label: '${_stops.length} stops'),
                        const SizedBox(width: 6),
                        _StatPill(label: '$km km'),
                        const SizedBox(width: 6),
                        _StatPill(label: '${estimateMinutes(km)} min'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_isMeet)
          _meetPlace == null
              ? const Text('No location yet.')
              : _PlaceLine(place: _meetPlace!)
        else ...[
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: _stops.length,
            onReorderItem: _reorder,
            itemBuilder: (context, index) {
              final stop = _stops[index];
              return _StopTile(
                key: ValueKey(stop.key),
                index: index,
                count: _stops.length,
                place: stop.place,
                onRemove: () => setState(() => _stops.removeAt(index)),
              );
            },
          ),
          TextButton.icon(
            onPressed: _stops.isEmpty ? null : _sameAsStart,
            icon: const Icon(Icons.u_turn_left, size: 18),
            label: const Text('Same as start'),
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _addStop,
          icon: const Icon(CupertinoIcons.plus),
          label: Text(_isMeet ? 'Search for a location' : 'Add a stop'),
        ),
      ],
    );
  }

  Widget _who(String? username) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModeSwitch(
          options: const ['Public', 'Private'],
          selected: _isPublic ? 'Public' : 'Private',
          onSelected: (value) => setState(() => _isPublic = value == 'Public'),
        ),
        const SizedBox(height: 18),
        Text('Capacity', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              onPressed: _openCapacity || _capacity <= 2
                  ? null
                  : () => setState(() => _capacity -= 1),
              icon: const Icon(CupertinoIcons.minus),
            ),
            Text(_openCapacity ? 'No limit' : '$_capacity cars'),
            IconButton(
              onPressed: _openCapacity
                  ? null
                  : () => setState(() => _capacity += 1),
              icon: const Icon(CupertinoIcons.plus),
            ),
            const Spacer(),
            const Text('Open'),
            const SizedBox(width: 16),
            Switch.adaptive(
              value: _openCapacity,
              onChanged: (value) => setState(() => _openCapacity = value),
            ),
          ],
        ),
        Text(
          'Set a max number of cars, or leave it open.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Text('Invite friends', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          'Anyone you invite gets a notification to check out this event.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        InvitePicker(
          selected: _invites,
          excludeUsername: username,
          onChanged: (value) => setState(() {
            _invites
              ..clear()
              ..addAll(value);
          }),
        ),
      ],
    );
  }

  Widget _review() {
    final car = _carId == null ? null : findCarById(_carId!);
    final where = _isMeet
        ? (_meetPlace?.name ?? 'No location')
        : '${_stops.length} stops';
    final when = _isMeet
        ? '${formatDateTime(_start)} – ${formatTime(_end)}'
        : formatDateTime(_start);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReviewRow(icon: CupertinoIcons.flag, label: _name.text.trim()),
        _ReviewRow(
          icon: _isMeet ? CupertinoIcons.car_detailed : CupertinoIcons.map,
          label: _isMeet ? 'Car Meet' : 'Drive',
        ),
        _ReviewRow(icon: CupertinoIcons.calendar, label: when),
        _ReviewRow(icon: CupertinoIcons.location, label: where),
        _ReviewRow(
          icon: CupertinoIcons.person_2,
          label: _openCapacity ? 'No limit' : '$_capacity cars',
        ),
        const SizedBox(height: 16),
        Text('Your car', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        if (mockCars.isEmpty) ...[
          const Text('Add a car before you publish this event.'),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Add a car',
            onPressed: () async {
              await context.push('/cars/add');
              if (!mounted) {
                return;
              }
              setState(() {
                if (mockCars.isNotEmpty) {
                  _carId = mockCars.first.id;
                }
              });
            },
          ),
        ] else
          for (final item in mockCars)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CarChoice(
                car: item,
                selected: item.id == car?.id,
                onTap: () => setState(() {
                  _carId = item.id;
                  _error = null;
                }),
              ),
            ),
      ],
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.title,
    required this.message,
    required this.art,
    required this.onTap,
  });

  final String title;
  final String message;
  final Widget art;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF141414),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(width: 84, height: 72, child: art),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(CupertinoIcons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _PlaceLine extends StatelessWidget {
  const _PlaceLine({required this.place});

  final MapPlace place;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(place.name, style: Theme.of(context).textTheme.titleSmall),
        Text(place.address, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    super.key,
    required this.index,
    required this.count,
    required this.place,
    required this.onRemove,
  });

  final int index;
  final int count;
  final MapPlace place;
  final VoidCallback onRemove;

  String get _role {
    if (index == 0) {
      return 'START';
    }
    if (count > 1 && index == count - 1) {
      return 'END';
    }
    return 'PIT STOP';
  }

  @override
  Widget build(BuildContext context) {
    final start = _role == 'START';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(CupertinoIcons.line_horizontal_3, size: 18),
              ),
            ),
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white),
              ),
              child: Text('${index + 1}', style: const TextStyle(fontSize: 12)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    place.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: start ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white),
              ),
              child: Text(
                _role,
                style: TextStyle(
                  fontFamily: appFont,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: start ? Colors.black : Colors.white,
                ),
              ),
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(CupertinoIcons.xmark, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberPin extends StatelessWidget {
  const _NumberPin({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Text(
        number,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xE6000000),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: appFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}

class _CarChoice extends StatelessWidget {
  const _CarChoice({
    required this.car,
    required this.selected,
    required this.onTap,
  });

  final UserCar car;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? Colors.white : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: LocalPhoto(
                  path: car.photoPath,
                  fallback: const Icon(CupertinoIcons.car_detailed, size: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      car.variant,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeetArt extends StatelessWidget {
  const _MeetArt({this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const CustomPaint(
        painter: _MeetPainter(),
        child: SizedBox.expand(),
      ),
    );
  }
}

class _MeetPainter extends CustomPainter {
  const _MeetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x66FFFFFF);
    for (final radius in [16.0, 36.0, 58.0]) {
      if (radius < size.shortestSide / 2) {
        canvas.drawCircle(center, radius, ring);
      }
    }
    canvas.drawCircle(center, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DriveArt extends StatelessWidget {
  const _DriveArt({this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const CustomPaint(
        painter: _DrivePainter(),
        child: SizedBox.expand(),
      ),
    );
  }
}

class _DrivePainter extends CustomPainter {
  const _DrivePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      Offset(size.width * 0.22, size.height * 0.72),
      Offset(size.width * 0.48, size.height * 0.48),
      Offset(size.width * 0.76, size.height * 0.28),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(
        points[i],
        11,
        Paint()..color = const Color(0xFF111111),
      );
      canvas.drawCircle(
        points[i],
        11,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            fontFamily: appFont,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        points[i] - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
