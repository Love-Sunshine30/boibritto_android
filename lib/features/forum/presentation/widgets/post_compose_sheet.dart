import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// A deliberate "start a post" action, opened from the forum screen's FAB —
/// not a pinned chat-style input bar. Posting is something you choose to
/// do, not a text box that's always sitting open (that's the messages
/// feature's job).
Future<void> showPostComposeSheet(
  BuildContext context, {
  required Future<void> Function(String body) onSubmit,
}) {
  final controller = TextEditingController();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.lg,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: _ComposeSheetBody(controller: controller, onSubmit: onSubmit),
      );
    },
  );
}

class _ComposeSheetBody extends StatefulWidget {
  const _ComposeSheetBody({required this.controller, required this.onSubmit});
  final TextEditingController controller;
  final Future<void> Function(String body) onSubmit;

  @override
  State<_ComposeSheetBody> createState() => _ComposeSheetBodyState();
}

class _ComposeSheetBodyState extends State<_ComposeSheetBody> {
  bool _submitting = false;

  Future<void> _submit() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    await widget.onSubmit(text);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        Text('New post', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Share something about this book',
          controller: widget.controller,
          maxLines: 6,
          minLines: 3,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(label: 'Post', loading: _submitting, onPressed: _submit),
      ],
    );
  }
}