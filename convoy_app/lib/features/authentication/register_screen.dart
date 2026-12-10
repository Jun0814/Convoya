import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/api/session_data.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    final username = _usernameController.text.trim().toLowerCase().replaceFirst(
      RegExp(r'^@'),
      '',
    );
    try {
      final data = await Api.post('/api/register', {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'username': username,
        'password': _passwordController.text,
      });
      Api.token = data['token'] as String;
      ref
          .read(authSessionProvider.notifier)
          .signIn(accountFrom(data['user'] as Map<String, dynamic>));
      await loadSession();
      if (!mounted) {
        return;
      }
      context.go('/home');
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            8,
            AppSpacing.page,
            24,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join the convoy',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your account is saved on the server.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full name',
                  hint: 'Aina Rahman',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (value) => Validators.requiredField(value, 'name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _usernameController,
                  label: 'Username',
                  hint: 'yourname',
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  validator: Validators.username,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your username stays the same after you create the account.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'you@email.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  onToggleObscure: () {
                    setState(() => _hidePassword = !_hidePassword);
                  },
                  validator: Validators.password,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _confirmController,
                  label: 'Confirm password',
                  obscureText: _hideConfirm,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  onToggleObscure: () {
                    setState(() => _hideConfirm = !_hideConfirm);
                  },
                  validator: (value) {
                    return Validators.confirmPassword(
                      value,
                      _passwordController.text,
                    );
                  },
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Create account',
                  isLoading: _isLoading,
                  onPressed: _register,
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Log in'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
