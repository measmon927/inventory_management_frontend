import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../main.dart';
import '../providers/auth_provider.dart';
import '../providers/core_providers.dart';
import '../providers/settings_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    ref.read(authProvider.notifier).clearSessionMessage();

    try {
      await ref
          .read(authProvider.notifier)
          .login(_emailController.text.trim(), _passwordController.text);
      final rootCtx = rootNavigatorKey.currentContext;
      if (rootCtx != null && rootCtx.mounted) {
        await showResultPopup(
          rootCtx,
          isSuccess: true,
          title: 'Login Successful',
          message: 'Welcome! You are now signed in.',
        );
      }
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Login Failed',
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
    final auth = ref.watch(authProvider);
    final apiUrl = ref.watch(settingsProvider.select((s) => s.apiBaseUrl));

    return Form(
      key: _formKey,
      child: AuthCardShell(
        title: 'Login!',
        subtitle: 'Login to continue managing your stock.',
        onServerSettingsTap: () => showServerConfigSheet(
          context,
          currentUrl: apiUrl,
          onSave: (url) =>
              ref.read(settingsProvider.notifier).setApiBaseUrl(url),
          onTest: () => ref.read(apiServiceProvider).testConnection(),
        ),
        topBanner: auth.sessionMessage != null
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: c.orangeSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.orange.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: c.orange, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        auth.sessionMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: c.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : null,
        formFields: [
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
            hintText: 'Enter your password',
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
            validator: (v) =>
                v == null || v.isEmpty ? 'Enter your password' : null,
          ),
        ],
        submitButton: AppPrimaryButton(
          label: 'Login',
          trailingIcon: Icons.arrow_forward_rounded,
          busy: _busy,
          onPressed: _submit,
        ),
        footerPrompt: "Don't have an account? ",
        footerActionLabel: 'Create Account',
        onFooterActionTap: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
        },
      ),
    );
  }
}
