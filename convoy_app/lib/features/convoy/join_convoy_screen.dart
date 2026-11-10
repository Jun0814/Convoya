import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

// A sample invite. The code is what the user types.
class InviteCode {
  const InviteCode({required this.code, required this.convoy});

  final String code;
  final Convoy convoy;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
const List<InviteCode> mockInviteCodes = [
  InviteCode(
    code: 'CAMERON',
    convoy: Convoy(
      id: 'c-cameron',
      name: 'Cameron Highlands Run',
      destination: 'Cameron Highlands',
      memberCount: 3,
      leader: 'Hafiz',
      status: 'Upcoming',
      tripDate: '29 Nov 2026',
    ),
  ),
];

// Join screen. For this demo, the code CAMERON adds a sample convoy.
class JoinConvoyScreen extends StatefulWidget {
  const JoinConvoyScreen({super.key});

  @override
  State<JoinConvoyScreen> createState() => _JoinConvoyScreenState();
}

class _JoinConvoyScreenState extends State<JoinConvoyScreen> {
  final _codeController = TextEditingController();
  String? _error;
  bool _isLoading = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  InviteCode? _findCode(String code) {
    for (final invite in mockInviteCodes) {
      if (invite.code == code) {
        return invite;
      }
    }
    return null;
  }

  bool _alreadyJoined(String convoyId) {
    for (final convoy in mockConvoys) {
      if (convoy.id == convoyId) {
        return true;
      }
    }
    return false;
  }

  Future<void> _join() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Enter an invite code.');
      return;
    }

    final invite = _findCode(code);
    if (invite == null) {
      setState(() => _error = 'Code not found. For this demo, try CAMERON.');
      return;
    }
    if (_alreadyJoined(invite.convoy.id)) {
      setState(() => _error = 'You already joined this convoy.');
      return;
    }

    setState(() {
      _error = null;
      _isLoading = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) {
      return;
    }
    mockConvoys.insert(0, invite.convoy);
    context.pop('joined');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join convoy')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter an invite code',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Ask the convoy leader for a code. Demo code: CAMERON.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _codeController,
                label: 'Invite code',
                hint: 'CAMERON',
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Join convoy',
                isLoading: _isLoading,
                onPressed: _join,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
