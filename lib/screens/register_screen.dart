import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/stockroom_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).register(
            username: _usernameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: true,
          title: 'Registration Successful',
          message:
              'Your account has been created. Please login with your email and password.',
        );
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Registration Failed',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;

    return Form(
      key: _formKey,
      child: AuthCardShell(
        title: 'Create Account',
        subtitle: 'Create an account to manage your stock easily.',
        formFields: [
          const AppFieldLabel('Username'),
          const SizedBox(height: 9),
          AppInputField(
            controller: _usernameController,
            hintText: 'Enter your username',
            prefixIcon: Icons.person_outline_rounded,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter a username' : null,
          ),
          const SizedBox(height: 20),
          const AppFieldLabel('Email Address'),
          const SizedBox(height: 9),
          AppInputField(
            controller: _emailController,
            hintText: 'Enter your email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Enter your email';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          const AppFieldLabel('Password'),
          const SizedBox(height: 9),
          AppInputField(
            controller: _passwordController,
            hintText: 'Create a password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _hidePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: c.textSecondary,
              ),
            ),
            validator: (v) => v == null || v.length < 8
                ? 'Password must be at least 8 characters'
                : null,
          ),
        ],
        submitButton: AppPrimaryButton(
          label: 'Create Account',
          trailingIcon: Icons.arrow_forward_rounded,
          busy: _busy,
          onPressed: _submit,
        ),
        footerPrompt: 'Already have an account? ',
        footerActionLabel: 'Login',
        onFooterActionTap: () => Navigator.of(context).pop(),
      ),
    );
  }
}
