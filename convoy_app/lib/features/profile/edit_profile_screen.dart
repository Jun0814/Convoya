import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/api/session_data.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/pick_photo.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final name = ref.read(authSessionProvider)?.name ?? '';
    _nameController = TextEditingController(text: name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final path = await pickPhoto(context);
    if (!mounted || path == null) {
      return;
    }
    final user = ref.read(authSessionProvider);
    if (user == null) {
      return;
    }
    await _saveProfile(name: user.name, photoPath: path);
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final user = ref.read(authSessionProvider);
    if (user == null) {
      return;
    }
    final saved = await _saveProfile(
      name: _nameController.text.trim(),
      photoPath: user.photoPath,
    );
    if (saved && mounted) {
      context.pop();
    }
  }

  Future<bool> _saveProfile({required String name, String? photoPath}) async {
    try {
      final data = await Api.patch('/api/me', {
        'name': name,
        'photoUrl': photoPath,
      });
      ref
          .read(authSessionProvider.notifier)
          .signIn(accountFrom(data['user'] as Map<String, dynamic>));
      return true;
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider);
    final email = user?.email ?? '';
    final username = user?.username ?? 'driver';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _changePhoto,
                    child: MemberAvatar(
                      name: user?.name ?? 'Driver',
                      radius: 36,
                      imagePath: user?.photoPath,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Tap to change photo',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full name',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Validators.requiredField(value, 'name'),
                ),
                const SizedBox(height: 14),
                Text(
                  'Username  @$username',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Your username can\'t be changed.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Email  $email',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Save', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
