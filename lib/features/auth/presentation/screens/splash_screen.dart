import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../profile/application/own_profile_controller.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(ownProfileControllerProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark green bleeds under the system bars — light icons read
      // correctly against it, and it matches the native splash's
      // background color so there's no visible seam at handoff.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/splash/splash.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
            profileAsync.maybeWhen(
              error: (err, _) {
                // "Signed out" is expected while auth is still resolving —
                // the router is about to redirect to /login. Not a real
                // error, so just keep showing the plain background.
                if (err is StateError) return const SizedBox.shrink();
                return _SplashErrorOverlay(error: err);
              },
              orElse: () => const _SplashLoadingOverlay(),
            ),
          ],
        ),
      ),
    );
  }
}

/// No spinner — three soft dots pulsing in a wave near the bottom, over
/// the full-bleed background image.
class _SplashLoadingOverlay extends StatefulWidget {
  const _SplashLoadingOverlay();

  @override
  State<_SplashLoadingOverlay> createState() => _SplashLoadingOverlayState();
}

class _SplashLoadingOverlayState extends State<_SplashLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, 0.82),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final phase = _controller.value * 2 * math.pi - (i * (math.pi / 2.5));
              final opacity = 0.4 + 0.6 * ((math.sin(phase) + 1) / 2);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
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

class _SplashErrorOverlay extends ConsumerWidget {
  const _SplashErrorOverlay({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(connectivityProvider).when(
      data: (connected) => !connected,
      loading: () => false,
      error: (_, __) => false,
    );
    final message = isOffline
        ? "You're offline, and there's nothing saved yet for this account."
        : "Couldn't load your account. Please try again.";

    return Container(
      color: Colors.black.withValues(alpha: 0.55),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(offset: Offset(0, (1 - value) * 12), child: child),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOffline ? Icons.wifi_off : Icons.error_outline,
                  size: 40,
                  color: Colors.white,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => ref.invalidate(ownProfileControllerProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}