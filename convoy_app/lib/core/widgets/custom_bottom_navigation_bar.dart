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
  _Tab(CupertinoIcons.car_detailed, 'Convoys'),
  _Tab(CupertinoIcons.map, 'Trips'),
  _Tab(CupertinoIcons.person, 'Profile'),
];

class CustomBottomNavigationBar extends StatefulWidget {
  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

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
            child: SizedBox(
              height: 64,
              child: AnimatedBuilder(
                animation: _slide,
                builder: (context, _) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return _BarBody(
                        width: constraints.maxWidth,
                        position: _position,
                        onTapIndex: _select,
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
    );
  }

  void _startDrag(double localX, double tabWidth) {
    const inset = 4.0;
    final left = inset + _position * tabWidth;
    final right = left + tabWidth - inset * 2;
    if (localX < left - 10 || localX > right + 10) {
      return;
    }
    _slide.stop();
    setState(() {
      _dragging = true;
      _dragPosition = _position;
      _grabOffset = localX - left;
    });
  }

  void _updateDrag(double localX, double tabWidth) {
    if (!_dragging) {
      return;
    }
    const inset = 4.0;
    final last = _tabs.length - 1;
    final left = (localX - _grabOffset).clamp(inset, inset + last * tabWidth);
    final next = (left - inset) / tabWidth;
    setState(() => _dragPosition = next);
    final index = next.round().clamp(0, last);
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

class _BarBody extends StatelessWidget {
  const _BarBody({
    required this.width,
    required this.position,
    required this.onTapIndex,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final double width;
  final double position;
  final ValueChanged<int> onTapIndex;
  final void Function(double localX, double tabWidth) onDragStart;
  final void Function(double localX, double tabWidth) onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final tabWidth = width / _tabs.length;
    const inset = 4.0;
    final shown = position.clamp(-0.06, _tabs.length - 1 + 0.06);
    final left = inset + shown * tabWidth;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final index = (details.localPosition.dx / tabWidth)
            .floor()
            .clamp(0, _tabs.length - 1);
        onTapIndex(index);
      },
      onHorizontalDragStart: (details) {
        onDragStart(details.localPosition.dx, tabWidth);
      },
      onHorizontalDragUpdate: (details) {
        onDragUpdate(details.localPosition.dx, tabWidth);
      },
      onHorizontalDragEnd: (_) => onDragEnd(),
      onHorizontalDragCancel: onDragEnd,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: 6,
            bottom: 6,
            width: tabWidth - inset * 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.circular(26),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: _NavLabel(
                    icon: _tabs[i].icon,
                    label: _tabs[i].label,
                    emphasis: (1 - (position - i).abs()).clamp(0.0, 1.0),
                  ),
                ),
            ],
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
