import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../models/category_model.dart';
import '../providers/inventory_provider.dart';

/// Soft elevated surface card matching the Stock Manager design language.
class ElevatedSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final VoidCallback? onTap;

  const ElevatedSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 16,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: c.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ),
      ),
    );
  }
}

/// Reusable field label matching the Register/Login form typography.
class AppFieldLabel extends StatelessWidget {
  final String text;

  const AppFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: c.textPrimary.withValues(alpha: 0.85),
      ),
    );
  }
}

/// Reusable elevated input field matching the user's exact Login/Register/AddProduct design.
class AppInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData prefixIcon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool obscureText;
  final Widget? suffixIcon;
  final int maxLines;
  final bool autofocus;
  final Color? fillColor;
  final void Function(String)? onFieldSubmitted;
  final String? Function(String?)? validator;

  const AppInputField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.suffixIcon,
    this.maxLines = 1,
    this.autofocus = false,
    this.fillColor,
    this.onFieldSubmitted,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final effectiveFill = fillColor ?? c.surface;

    return Container(
      decoration: BoxDecoration(
        color: effectiveFill,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        maxLines: maxLines,
        autofocus: autofocus,
        textAlignVertical: TextAlignVertical.center,
        onFieldSubmitted: onFieldSubmitted,
        validator: validator,
        style: TextStyle(fontSize: 14, color: c.textPrimary),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: c.textSecondary, fontSize: 14),
          prefixIcon: Icon(prefixIcon, size: 21, color: c.textSecondary),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: effectiveFill,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: c.border, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: c.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
        ),
      ),
    );
  }
}

/// Reusable primary filled button with loading indicator and optional icon/arrow.
class AppPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double height;
  final double borderRadius;

  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.leadingIcon,
    this.trailingIcon,
    this.height = 54,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: c.primaryLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          elevation: 2,
        ),
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 8),
                    Icon(trailingIcon, size: 19),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Shared card layout shell for Login and Register screens.
class AuthCardShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? topBanner;
  final List<Widget> formFields;
  final Widget submitButton;
  final String footerPrompt;
  final String footerActionLabel;
  final VoidCallback onFooterActionTap;
  final VoidCallback? onServerSettingsTap;

  const AuthCardShell({
    super.key,
    required this.title,
    required this.subtitle,
    this.topBanner,
    required this.formFields,
    required this.submitButton,
    required this.footerPrompt,
    required this.footerActionLabel,
    required this.onFooterActionTap,
    this.onServerSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 25,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 110,
                            height: 110,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: c.background,
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(
                              'assets/images/inventory_management_logo.png',
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: c.textPrimary,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: c.textSecondary,
                          ),
                        ),
                        if (topBanner != null) ...[
                          const SizedBox(height: 20),
                          topBanner!,
                        ],
                        const SizedBox(height: 28),
                        ...formFields,
                        const SizedBox(height: 28),
                        submitButton,
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: Divider(color: c.border)),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'OR',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: c.border)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              footerPrompt,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: onFooterActionTap,
                              child: Text(
                                footerActionLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: c.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onServerSettingsTap != null)
              Positioned(
                top: 8,
                right: 12,
                child: IconButton(
                  tooltip: 'API Server Settings',
                  onPressed: onServerSettingsTap,
                  icon: Icon(
                    Icons.dns_outlined,
                    color: c.textSecondary,
                    size: 22,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Reusable inline dialog to create a category without opening a separate screen.
/// Returns the newly created [Category] if available, or null if cancelled.
Future<Category?> showAddCategoryDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final created = await showDialog<Category?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _AddCategoryDialog(),
  );
  if (created != null && context.mounted) {
    await showResultPopup(
      context,
      isSuccess: true,
      title: 'Category Added',
      message: '"${created.name}" has been added.',
    );
  }
  return created;
}

class _AddCategoryDialog extends ConsumerStatefulWidget {
  const _AddCategoryDialog();

  @override
  ConsumerState<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends ConsumerState<_AddCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final name = _nameController.text.trim();
      final desc = _descriptionController.text.trim();
      await ref
          .read(categoriesProvider.notifier)
          .createCategory(name: name, description: desc);

      final updated = ref.read(categoriesProvider).value ?? const <Category>[];
      final created = updated
          .where((cat) => cat.name.trim().toLowerCase() == name.toLowerCase())
          .firstOrNull;

      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showResultPopup(
        context,
        isSuccess: false,
        title: 'Failed to Add Category',
        message: e.toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final existingCategories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return AlertDialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Add New Category',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppInputField(
              controller: _nameController,
              hintText: 'Category Name',
              prefixIcon: Icons.category_outlined,
              autofocus: true,
              fillColor: c.background,
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Enter category name';
                }
                final duplicate = existingCategories.any(
                  (cat) =>
                      cat.name.trim().toLowerCase() == trimmed.toLowerCase(),
                );
                if (duplicate) {
                  return 'Category "$trimmed" already exists';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            AppInputField(
              controller: _descriptionController,
              hintText: 'Description (Optional)',
              prefixIcon: Icons.description_outlined,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              fillColor: c.background,
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: c.textSecondary)),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Category'),
        ),
      ],
    );
  }
}

class QtyCircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool enabled;
  final double size;
  final VoidCallback onTap;

  const QtyCircleButton({
    super.key,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: enabled ? color : color.withValues(alpha: 0.35),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white, size: size * 0.64),
      ),
    );
  }
}

class ProductImageBox extends StatelessWidget {
  final String? imageUrl;
  final Map<String, String>? headers;
  final double size;
  final double borderRadius;

  const ProductImageBox({
    super.key,
    this.imageUrl,
    this.headers,
    this.size = 76,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.primaryLight,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.inventory_2_outlined,
        color: c.primary,
        size: size * 0.42,
      ),
    );

    if (imageUrl == null || imageUrl!.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        imageUrl!,
        headers: headers,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return fallback;
        },
      ),
    );
  }
}

class UserAvatarCircle extends StatelessWidget {
  final String name;
  final String? avatarPath;
  final double radius;

  const UserAvatarCircle({
    super.key,
    required this.name,
    this.avatarPath,
    this.radius = 36,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    if (avatarPath != null && avatarPath!.isNotEmpty) {
      final file = File(avatarPath!);
      if (file.existsSync()) {
        return CircleAvatar(radius: radius, backgroundImage: FileImage(file));
      }
    }

    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';
    return CircleAvatar(
      radius: radius,
      backgroundColor: c.blueSoft,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.75,
          fontWeight: FontWeight.w700,
          color: c.primary,
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ElevatedSurfaceCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 40, color: c.red),
              const SizedBox(height: 12),
              Text(
                'Connection Error',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable modal pop-up message for success and error feedback across the app.
Future<void> showResultPopup(
  BuildContext context, {
  required bool isSuccess,
  required String title,
  required String message,
  String buttonLabel = 'OK',
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final c = ctx.sm;
      final accent = isSuccess ? c.green : c.red;
      final softBg = isSuccess ? c.greenSoft : c.redSoft;
      final icon = isSuccess ? Icons.check_circle_rounded : Icons.error_rounded;

      return AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(color: softBg, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Icon(icon, color: accent, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: isSuccess ? c.primary : c.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<bool> showStockConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final c = context.sm;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
      ),
      content: Text(message, style: TextStyle(color: c.textSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Cancel', style: TextStyle(color: c.textSecondary)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: c.red,
            foregroundColor: Colors.white,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

Future<void> showServerConfigSheet(
  BuildContext context, {
  required String currentUrl,
  required Future<void> Function(String) onSave,
  required Future<void> Function() onTest,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ServerConfigSheet(
      currentUrl: currentUrl,
      onSave: onSave,
      onTest: onTest,
    ),
  );
}

class _ServerConfigSheet extends StatefulWidget {
  final String currentUrl;
  final Future<void> Function(String) onSave;
  final Future<void> Function() onTest;

  const _ServerConfigSheet({
    required this.currentUrl,
    required this.onSave,
    required this.onTest,
  });

  @override
  State<_ServerConfigSheet> createState() => _ServerConfigSheetState();
}

class _ServerConfigSheetState extends State<_ServerConfigSheet> {
  late final TextEditingController _controller;
  String? _feedback;
  bool? _ok;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(
        22,
        16,
        22,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'API Server Connection',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Android emulator uses http://10.0.2.2:8000/api. On a real phone, use your PC LAN IP.',
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              hintText: 'http://10.0.2.2:8000/api',
              filled: true,
              fillColor: c.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _ok == true ? c.greenSoft : c.redSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _feedback!,
                style: TextStyle(
                  fontSize: 12,
                  color: _ok == true ? c.green : c.red,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _testing
                      ? null
                      : () async {
                          setState(() {
                            _testing = true;
                            _feedback = null;
                          });
                          await widget.onSave(_controller.text);
                          try {
                            await widget.onTest();
                            if (!mounted) return;
                            setState(() {
                              _ok = true;
                              _feedback = 'Server connected successfully.';
                            });
                          } catch (e) {
                            if (!mounted) return;
                            setState(() {
                              _ok = false;
                              _feedback = e.toString();
                            });
                          } finally {
                            if (mounted) setState(() => _testing = false);
                          }
                        },
                  child: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Test'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    await widget.onSave(_controller.text);
                    if (!mounted) return;
                    Navigator.of(this.context).pop();
                  },
                  style: FilledButton.styleFrom(backgroundColor: c.primary),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
