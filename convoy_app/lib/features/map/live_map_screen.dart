import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/convoy/convoy_detail_screen.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

// Dark map screen. The dots are sample positions from mockMembers.
// Google Maps is added in a later phase.
class LiveMapScreen extends StatelessWidget {
  const LiveMapScreen({super.key, required this.convoyId});

  final String convoyId;

  @override
  Widget build(BuildContext context) {
    final convoy = findConvoyById(convoyId);
    if (convoy == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.map_outlined,
          title: 'Convoy not found',
          message: 'This convoy is not in the sample list.',
        ),
      );
    }

    final members = membersForConvoy(convoy.id);
    final note = convoy.status == 'Active'
        ? 'Sample positions for this demo. Real GPS comes later.'
        : 'This convoy is ${convoy.status.toLowerCase()}. Positions below are sample data.';

    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(
        backgroundColor: AppColors.mapBackground,
        foregroundColor: Colors.white,
        title: Text(convoy.name),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 320,
            child: members.isEmpty
                ? const Center(
                    child: Text(
                      'No sample locations yet.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          const Positioned.fill(
                            child: CustomPaint(painter: _DemoMapPainter()),
                          ),
                          for (final member in members)
                            Positioned(
                              left: 8 + member.mapX * (constraints.maxWidth - 72),
                              top: 8 + member.mapY * (constraints.maxHeight - 64),
                              child: _MapPin(member: member),
                            ),
                        ],
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              12,
              AppSpacing.page,
              4,
            ),
            child: Text(note, style: const TextStyle(color: Colors.white70)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
                final speed = member.isOnline && member.speedKmh > 0
                    ? '${member.speedKmh} km/h'
                    : 'Stopped';
                return ListTile(
                  leading: MemberAvatar(name: member.name, radius: 18),
                  title: Text(
                    member.name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    '${member.role}  ·  $speed',
                    style: const TextStyle(color: Colors.white70),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.member});

  final ConvoyMember member;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MemberAvatar(name: member.name, radius: 16),
        const SizedBox(height: 2),
        Text(
          member.speedKmh > 0 ? '${member.speedKmh} KM/H' : '0 KM/H',
          style: const TextStyle(
            fontFamily: appFont,
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

// Draws one pale road line so the dark area feels like a map.
class _DemoMapPainter extends CustomPainter {
  const _DemoMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = AppColors.mapBackground;
    canvas.drawRect(Offset.zero & size, background);

    final road = Paint()
      ..color = AppColors.mapRoad
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.82)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.45,
        size.width * 0.88,
        size.height * 0.16,
      );
    canvas.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
