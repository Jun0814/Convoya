import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/utils/pick_photo.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/mode_switch.dart';
import 'package:convoy_app/core/widgets/wizard_page.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/club/club_mark.dart';
import 'package:convoy_app/features/profile/invite_picker.dart';

class CreateClubScreen extends ConsumerStatefulWidget {
  const CreateClubScreen({super.key});

  @override
  ConsumerState<CreateClubScreen> createState() => _CreateClubScreenState();
}

class _CreateClubScreenState extends ConsumerState<CreateClubScreen> {
  final _formKey = GlobalKey<FormState>();
  final _handleController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _step = 0;
  bool _isPublic = true;
  bool _saving = false;
  String? _coverPath;
  final List<String> _invites = [];

  @override
  void dispose() {
    _handleController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateHandle(String? value) {
    final format = Validators.handle(value);
    if (format != null) {
      return format;
    }
    if (handleTaken(value ?? '')) {
      return 'That handle is taken.';
    }
    return null;
  }

  void _continueDetails() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    setState(() => _step = 1);
  }

  Future<void> _pickCover() async {
    final path = await pickPhoto(context);
    if (!mounted || path == null) {
      return;
    }
    setState(() => _coverPath = path);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }

    final user = ref.read(authSessionProvider);
    final handle = normalizeHandle(_handleController.text);
    final club = Club(
      id: const Uuid().v4(),
      handle: handle,
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      isPublic: _isPublic,
      ownerId: user?.id ?? 'local-user',
      ownerName: user?.name ?? 'You',
      isMember: true,
      memberCount: 1,
      meetCount: 0,
      memberNames: [user?.name ?? 'You'],
      coverPath: _coverPath,
    );
    mockClubs.insert(0, club);
    sendClubInvites(
      club: club,
      fromName: user?.name ?? 'You',
      usernames: _invites,
    );
    context.pop('created');
  }

  @override
  Widget build(BuildContext context) {
    final username = ref.watch(authSessionProvider)?.username;
    final handle = normalizeHandle(_handleController.text);
    final handleOk = Validators.handle(handle) == null && !handleTaken(handle);

    return WizardPage(
      title: _title,
      subtitle: _subtitle,
      step: _step + 1,
      stepCount: 3,
      onBack: _step == 0 ? null : () => setState(() => _step -= 1),
      primaryLabel: _primaryLabel,
      onPrimary: _step == 0
          ? _continueDetails
          : _step == 1
          ? () => setState(() => _step = 2)
          : _save,
      secondaryLabel: _step == 1 ? 'Skip' : null,
      onSecondary: _step == 1 ? () => setState(() => _step = 2) : null,
      isLoading: _saving,
      child: _step == 0
          ? _details(handleOk)
          : _step == 1
          ? _look()
          : InvitePicker(
              selected: _invites,
              excludeUsername: username,
              onChanged: (value) => setState(() {
                _invites
                  ..clear()
                  ..addAll(value);
              }),
            ),
    );
  }

  String get _title {
    if (_step == 1) {
      return 'Add a look';
    }
    if (_step == 2) {
      return 'Invite friends';
    }
    return 'Name your club';
  }

  String? get _subtitle {
    if (_step == 1) {
      return 'A cover photo helps your club stand out. It is optional.';
    }
    if (_step == 2) {
      return 'Anyone you pick gets an invitation they can accept or decline.';
    }
    return 'The handle is unique, like a username. People use it to find you.';
  }

  String get _primaryLabel {
    if (_step == 2) {
      return 'Create club';
    }
    if (_step == 1) {
      return 'Next';
    }
    return 'Continue';
  }

  Widget _details(bool handleOk) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomTextField(
            controller: _handleController,
            label: 'Handle',
            hint: 'convoya_club',
            prefixText: '@ ',
            autocorrect: false,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_@]')),
            ],
            validator: _validateHandle,
            onChanged: (_) => setState(() {}),
          ),
          if (handleOk) ...[
            const SizedBox(height: 8),
            Text(
              '@${normalizeHandle(_handleController.text)} is available',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textPrimary),
            ),
          ],
          const SizedBox(height: 14),
          CustomTextField(
            controller: _nameController,
            label: 'Club name',
            hint: 'Convoya',
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) => Validators.requiredField(value, 'club name'),
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _descriptionController,
            label: 'Description',
            hint: 'What is this club about?',
            textCapitalization: TextCapitalization.sentences,
            maxLines: 4,
            maxLength: 300,
          ),
          const SizedBox(height: 8),
          Text('Who can join?', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ModeSwitch(
            options: const ['Public', 'Private'],
            selected: _isPublic ? 'Public' : 'Private',
            onSelected: (value) =>
                setState(() => _isPublic = value == 'Public'),
          ),
          const SizedBox(height: 8),
          Text(
            _isPublic
                ? 'Anyone can find this club and join it.'
                : 'Only people you invite can join.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _look() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickCover,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                ClubCover(imagePath: _coverPath, height: 160),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_camera_outlined, color: Colors.white),
                        SizedBox(height: 6),
                        Text(
                          'Add cover photo',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
