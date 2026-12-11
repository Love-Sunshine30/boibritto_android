import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// DiceBear-backed avatar, deterministic per [seed] — no avatar field
/// exists in (or is needed in) the backend contract: the same seed always
/// renders the same image, nothing to store or upload. Swap [_style] to
/// try a different DiceBear set (https://www.dicebear.com/styles) — a
/// one-line change here, nothing else needs touching.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.seed, this.size = 40});

  final String seed;
  final double size;

  static const _style = 'sprouts';

  @override
  Widget build(BuildContext context) {
    final pixelSize = (size * 2).round(); // request @2x for crisp rendering
    final url = Uri.https('api.dicebear.com', '/10.x/$_style/png', {
      'seed': seed,
      'size': '$pixelSize',
    }).toString();

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => _fallback(context),
        errorWidget: (_, __, ___) => _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      color: scheme.surfaceContainerHighest,
      child: Icon(Icons.person_outline, size: size * 0.55, color: scheme.onSurfaceVariant),
    );
  }
}