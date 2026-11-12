import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/physics.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';

class _Tab {
  const _Tab(this.icon, this.label);

  final IconData icon;
  final String label;
}

const List<_Tab> _tabs = [
  _Tab(CupertinoIcons.house, 'Home'),
  _Tab(CupertinoIcons.person_3, 'Clubs'),
  _Tab(CupertinoIcons.map, 'Maps'),
  _Tab(CupertinoIcons.person, 'Profile'),
];

class CustomBottomNavigationBar extends StatefulWidget {
  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onJune,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onJune;

  @override
  State<CustomBottomNavigationBar> createState() =>
      _CustomBottomNavigationBarState();
}

class _CustomBottomNavigationBarState extends State<CustomBottomNavigationBar>
    with SingleTickerProviderStateMixin {
  static const SpringDescription _spring = SpringDescription(
    mass: 0.7,
    stiffness: 340,
    damping: 24,
  );

  late final AnimationController _slide;
  double _from = 0;
  double _to = 0;
  bool _dragging = false;
  double _dragPosition = 0;
  double _grabOffset = 0;

  double get _position {
    if (_dragging) {
      return _dragPosition;
    }
    return lerpDouble(_from, _to, _slide.value) ?? _to;
  }

  @override
  void initState() {
    super.initState();
    _from = widget.currentIndex.toDouble();
    _to = _from;
    _slide = AnimationController.unbounded(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(CustomBottomNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_dragging) {
      return;
    }
    final target = widget.currentIndex.toDouble();
    if ((_to - target).abs() < 0.001) {
      return;
    }
    _animateTo(target);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _from = _position;
    _to = target;
    _slide.value = 0;
    _slide.animateWith(SpringSimulation(_spring, 0, 1, 0));
  }

  void _select(int index) {
    final next = index.clamp(0, _tabs.length - 1);
    if (next != widget.currentIndex) {
      widget.onTap(next);
    }
    _animateTo(next.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        bottomInset > 0 ? bottomInset + 6 : 12,
      ),
      child: SizedBox(
        height: 64,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xE61C1C1E),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    child: AnimatedBuilder(
                      animation: _slide,
                      builder: (context, _) {
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            return _BarBody(
                              width: constraints.maxWidth,
                              position: _position,
                              onTapIndex: _select,
                              onJune: widget.onJune,
                              onDragStart: _startDrag,
                              onDragUpdate: _updateDrag,
                              onDragEnd: _endDrag,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            _JuneButton(onTap: widget.onJune),
          ],
        ),
      ),
    );
  }

  void _startDrag(double localX, double slotWidth) {
    final slot = (localX / slotWidth).floor();
    if (slot == _juneSlot) {
      return;
    }
    _slide.stop();
    setState(() {
      _dragging = true;
      _dragPosition = _position;
      _grabOffset = localX - _visualSlot(_position) * slotWidth;
    });
  }

  void _updateDrag(double localX, double slotWidth) {
    if (!_dragging) {
      return;
    }
    final visualLeft = (localX - _grabOffset).clamp(0.0, 4 * slotWidth);
    final slot = visualLeft / slotWidth;
    final next = slot <= 1
        ? slot
        : slot >= 3
        ? slot - 1
        : 1 + (slot - 1) / 2;
    setState(() => _dragPosition = next.clamp(0.0, 3.0));
    final index = _dragPosition.round().clamp(0, _tabs.length - 1);
    if (index != widget.currentIndex) {
      widget.onTap(index);
    }
  }

  void _endDrag() {
    if (!_dragging) {
      return;
    }
    final landed = _dragPosition;
    final index = landed.round().clamp(0, _tabs.length - 1);
    _dragging = false;
    _from = landed;
    _to = landed;
    _slide.value = 1;
    if (index != widget.currentIndex) {
      widget.onTap(index);
    }
    _animateTo(index.toDouble());
  }
}

const int _slots = 5;
const int _juneSlot = 2;
const Color _razerGreen = Color.fromARGB(255, 255, 255, 255);

// Tab indexes are 0 Home, 1 Clubs, 2 Maps, 3 Profile.
// June sits in visual slot 2, so Maps and Profile are one slot to the right.
// This stays smooth at 1. A hard jump there hid the highlight under June.
double _visualSlot(double index) {
  if (index <= 1) {
    return index;
  }
  if (index <= 2) {
    return 1 + (index - 1) * 2;
  }
  return index + 1;
}

class _BarBody extends StatelessWidget {
  const _BarBody({
    required this.width,
    required this.position,
    required this.onTapIndex,
    required this.onJune,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final double width;
  final double position;
  final ValueChanged<int> onTapIndex;
  final VoidCallback onJune;
  final void Function(double localX, double slotWidth) onDragStart;
  final void Function(double localX, double slotWidth) onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final slotWidth = width / _slots;
    const inset = 4.0;
    final shown = _visualSlot(position).clamp(0.0, (_slots - 1).toDouble());
    final left = inset + shown * slotWidth;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final slot = (details.localPosition.dx / slotWidth).floor().clamp(
          0,
          _slots - 1,
        );
        if (slot == _juneSlot) {
          onJune();
          return;
        }
        onTapIndex(slot < _juneSlot ? slot : slot - 1);
      },
      onHorizontalDragStart: (details) {
        onDragStart(details.localPosition.dx, slotWidth);
      },
      onHorizontalDragUpdate: (details) {
        onDragUpdate(details.localPosition.dx, slotWidth);
      },
      onHorizontalDragEnd: (_) => onDragEnd(),
      onHorizontalDragCancel: onDragEnd,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: 6,
            bottom: 6,
            width: slotWidth - inset * 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.circular(26),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < _tabs.length; i++) ...[
                if (i == _juneSlot) SizedBox(width: slotWidth),
                SizedBox(
                  width: slotWidth,
                  child: _NavLabel(
                    icon: _tabs[i].icon,
                    label: _tabs[i].label,
                    emphasis: (1 - (position - i).abs()).clamp(0.0, 1.0),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _JuneButton extends StatelessWidget {
  const _JuneButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF101010),
              border: Border.all(color: _razerGreen, width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromARGB(153, 255, 255, 255),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.sparkles, color: _razerGreen, size: 22),
                SizedBox(height: 1),
                Text(
                  'June',
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _razerGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  const _NavLabel({
    required this.icon,
    required this.label,
    required this.emphasis,
  });

  final IconData icon;
  final String label;
  final double emphasis;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(
      AppColors.textSecondary,
      AppColors.textPrimary,
      emphasis,
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: appFont,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            color: color,
          ),
        ),
      ],
    );
  }
}
