import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/convoy/convoy_detail_screen.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

// Push-to-talk screen. Holding the button only changes the display.
// Real voice (WebRTC) is added in a later phase.
class WalkieTalkieScreen extends StatefulWidget {
  const WalkieTalkieScreen({super.key, required this.convoyId});

  final String convoyId;

  @override
  State<WalkieTalkieScreen> createState() => _WalkieTalkieScreenState();
}

class _WalkieTalkieScreenState extends State<WalkieTalkieScreen> {
  bool _isTalking = false;

  @override
  Widget build(BuildContext context) {
    final convoy = findConvoyById(widget.convoyId);
    if (convoy == null) {
      return const Scaffold(
        body: EmptyState(
          icon: CupertinoIcons.mic,
          title: 'Convoy not found',
          message: 'This convoy is not in the sample list.',
        ),
      );
    }

    final members = membersForConvoy(convoy.id);

    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(
        backgroundColor: AppColors.mapBackground,
        foregroundColor: Colors.white,
        title: const Text('Walkie-talkie'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Text(
            convoy.name,
            style: const TextStyle(color: Colors.white70),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _isTalking ? 'You are speaking' : 'Hold to talk',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTapDown: (_) => setState(() => _isTalking = true),
                  onTapUp: (_) => setState(() => _isTalking = false),
                  onTapCancel: () => setState(() => _isTalking = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: _isTalking ? 168 : 148,
                    height: _isTalking ? 168 : 148,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isTalking ? AppColors.primarySoft : AppColors.primaryDeep,
                      border: Border.all(
                        color: _isTalking ? AppColors.border : AppColors.primaryDeep,
                      ),
                    ),
                    child: Icon(
                      CupertinoIcons.mic_fill,
                      color: _isTalking ? AppColors.textPrimary : Colors.black,
                      size: 48,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 230,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.mapSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: members.isEmpty
                ? const Center(
                    child: Text(
                      'No members to call yet.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : ListView.builder(
                    itemCount: members.length,
                    itemBuilder: (context, index) {
                      final member = members[index];
                      return ListTile(
                        leading: MemberAvatar(name: member.name, radius: 18),
                        title: Text(
                          member.name,
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          _isTalking ? 'Listening' : member.role,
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
