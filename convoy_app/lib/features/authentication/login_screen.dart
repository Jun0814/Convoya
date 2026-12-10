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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = await Api.post('/api/login', {
        'email': _emailController.text.trim(),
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            32,
            AppSpacing.page,
            24,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 100),
                Text(
                  'Convoya',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text('Log in', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 28),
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
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  onToggleObscure: () {
                    setState(() => _hidePassword = !_hidePassword);
                  },
                  validator: Validators.password,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Log in',
                  isLoading: _isLoading,
                  onPressed: _login,
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('New here?'),
                    TextButton(
                      onPressed: () => context.push('/register'),
                      child: const Text('Create an account'),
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
