import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../application/edit_profile_controller.dart';
import '../../application/own_profile_controller.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _whatsappController = TextEditingController();
  bool _prefilled = false;

  String? _nameError;
  String? _whatsappError;

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final whatsapp = _whatsappController.text.trim();

    setState(() {
      _nameError = name.isEmpty ? 'Enter your name' : null;
      _whatsappError = Validators.whatsapp(whatsapp);
    });
    if (_nameError != null || _whatsappError != null) return;

    final ok = await ref
        .read(editProfileControllerProvider.notifier)
        .submit(name: name, whatsappNumber: whatsapp);
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    } else if (mounted) {
      final message = ref.read(editProfileControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editProfileControllerProvider);

    // Prefill once from whatever's already loaded — EditProfileScreen is
    // only reachable from MyProfileScreen, so data is already in cache.
    ref.watch(ownProfileControllerProvider).whenData((profile) {
      if (!_prefilled) {
        _nameController.text = profile.user.name;
        _whatsappController.text = profile.user.whatsappNumber ?? '';
        _prefilled = true;
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Name',
                controller: _nameController,
                errorText: _nameError,
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'WhatsApp number',
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                errorText: _whatsappError,
                prefixIcon: Icons.chat_outlined,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(label: 'Save changes', loading: state.submitting, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}