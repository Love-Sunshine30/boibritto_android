import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';

/// The app's mark + name — Login and Register only. Forgot Password sits
/// one tap deeper and uses a plain title instead, so the mark doesn't
/// repeat on every auth-adjacent screen.
class BoibrittoWordmark extends StatelessWidget {
  const BoibrittoWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.menu_book_rounded, color: scheme.onPrimary, size: 26),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('Boibritto', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(
          'Share books. Borrow freely.',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}