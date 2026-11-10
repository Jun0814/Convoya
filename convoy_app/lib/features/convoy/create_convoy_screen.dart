import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

class CreateConvoyScreen extends ConsumerStatefulWidget {
  const CreateConvoyScreen({super.key});

  @override
  ConsumerState<CreateConvoyScreen> createState() => _CreateConvoyScreenState();
}

class _CreateConvoyScreenState extends ConsumerState<CreateConvoyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _destinationController = TextEditingController();
  DateTime _date = dateOnly(DateTime.now().add(const Duration(days: 7)));
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: dateOnly(DateTime.now()),
      lastDate: dateOnly(DateTime.now()).add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) {
      return;
    }

    final user = ref.read(authSessionProvider);
    mockConvoys.insert(
      0,
      Convoy(
        id: const Uuid().v4(),
        name: _nameController.text.trim(),
        destination: _destinationController.text.trim(),
        memberCount: 1,
        leader: user?.name ?? 'You',
        status: 'Upcoming',
        tripDate: formatDate(_date),
      ),
    );
    context.pop('created');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create convoy')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Start a group',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'You will be the leader. Other people can join later with a code.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _nameController,
                  label: 'Convoy name',
                  hint: 'Weekend Drive',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => Validators.requiredField(value, 'convoy name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _destinationController,
                  label: 'Destination',
                  hint: 'Melaka',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  validator: (value) => Validators.requiredField(value, 'destination'),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(CupertinoIcons.calendar),
                  label: Text(formatDate(_date)),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Create convoy',
                  isLoading: _isLoading,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
