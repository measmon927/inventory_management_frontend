import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/stockroom_widgets.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  String? _avatarPath;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _usernameController = TextEditingController(text: user?.name ?? '');
    _avatarPath = user?.avatarPath;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _avatarPath = picked.path);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).updateProfile(
            name: _usernameController.text.trim(),
            avatarPath: _avatarPath,
          );
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: true,
          title: 'Profile Updated',
          message: 'Your profile has been updated successfully.',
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
          title: 'Update Failed',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final user = ref.watch(authProvider.select((s) => s.user));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Edit Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  UserAvatarCircle(
                    name: _usernameController.text.isNotEmpty
                        ? _usernameController.text
                        : (user?.name ?? 'User'),
                    avatarPath: _avatarPath,
                    radius: 56,
                  ),
                  GestureDetector(
                    onTap: _pickAvatar,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const AppFieldLabel('Username'),
              const SizedBox(height: 9),
              AppInputField(
                controller: _usernameController,
                hintText: 'Username',
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.done,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a username' : null,
              ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: 'Save Changes',
                leadingIcon: Icons.save_rounded,
                busy: _busy,
                borderRadius: 16,
                height: 52,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
