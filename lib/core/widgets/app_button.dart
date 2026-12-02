import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AppButtonVariant { filled, tonal, text }

/// The only three button treatments in the app — see architecture §9.
/// `loading` crossfades the label into a small pulsing-dot indicator in
/// place, at the same button size — no spinner, no layout jump.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final onTap = loading ? null : onPressed;
    final child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.9, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: loading
          ? const _ButtonPulseDots(key: ValueKey('loading'))
          : Text(label, key: const ValueKey('label')),
    );

    return switch (variant) {
      AppButtonVariant.filled => FilledButton(onPressed: onTap, child: child),
      AppButtonVariant.tonal => FilledButton.tonal(onPressed: onTap, child: child),
      AppButtonVariant.text => TextButton(onPressed: onTap, child: child),
    };
  }
}

class _ButtonPulseDots extends StatefulWidget {
  const _ButtonPulseDots({super.key});

  @override
  State<_ButtonPulseDots> createState() => _ButtonPulseDotsState();
}

class _ButtonPulseDotsState extends State<_ButtonPulseDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // IconTheme is what FilledButton/FilledButton.tonal/TextButton already
    // set internally for their child's foreground color — reading it here
    // means these dots automatically match whichever variant is loading,
    // with zero per-variant color logic of our own.
    final color = IconTheme.of(context).color ?? Theme.of(context).colorScheme.onPrimary;

    return SizedBox(
      height: 18,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final phase = _controller.value * 2 * math.pi - (i * (math.pi / 2.2));
              final t = (math.sin(phase) + 1) / 2;
              final scale = 0.55 + 0.45 * t;
              final opacity = 0.45 + 0.55 * t;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: Opacity(
                  opacity: opacity,
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}