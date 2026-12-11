import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../application/auth_controller.dart';
import '../widgets/boibritto_wordmark.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _whatsappError;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final whatsapp = _whatsappController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    setState(() {
      _nameError = name.isEmpty ? 'Enter your name' : null;
      _emailError = email.isEmpty ? 'Enter your email' : null;
      _whatsappError = Validators.whatsapp(whatsapp);
      _passwordError = password.isEmpty ? 'Enter a password' : null;
      _confirmError = confirm.isEmpty
          ? 'Confirm your password'
          : (confirm != password ? "Passwords don't match" : null);
    });

    if ([_nameError, _emailError, _whatsappError, _passwordError, _confirmError]
        .any((e) => e != null)) {
      return;
    }

    final ok = await ref.read(authControllerProvider.notifier).register(
          name: name,
          email: email,
          password: password,
          whatsappNumber: whatsapp,
        );
    if (!ok && mounted) {
      final message = ref.read(authControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BoibrittoWordmark()),
                  const SizedBox(height: AppSpacing.xxl),
                  AppTextField(
                    label: 'Name',
                    controller: _nameController,
                    errorText: _nameError,
                    autofillHints: const [AutofillHints.name],
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Email',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    errorText: _emailError,
                    autofillHints: const [AutofillHints.email],
                    prefixIcon: Icons.mail_outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'WhatsApp number',
                    controller: _whatsappController,
                    keyboardType: TextInputType.phone,
                    errorText: _whatsappError,
                    prefixIcon: Icons.chat_outlined,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Password',
                    controller: _passwordController,
                    obscureText: true,
                    errorText: _passwordError,
                    autofillHints: const [AutofillHints.newPassword],
                    prefixIcon: Icons.lock_outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Confirm password',
                    controller: _confirmController,
                    obscureText: true,
                    errorText: _confirmError,
                    prefixIcon: Icons.lock_outline,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Create account',
                    loading: state.submitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}