import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/activity_card.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../../books/presentation/widgets/book_grid_delegate.dart';
import '../../application/public_profile_controller.dart';
import '../widgets/activity_type_x.dart';

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.userId});
  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(publicProfileControllerProvider(userId));

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text("Couldn't load this profile: $err"),
          ),
        ),
        data: (profile) {
          final user = profile.user;
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(publicProfileControllerProvider(userId).notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Center(
                  child: Column(
                    children: [
                      AppAvatar(seed: user.id.toString(), size: 88),
                      const SizedBox(height: AppSpacing.md),
                      Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      _ActiveStatusChip(lastActiveAt: user.lastActiveAt),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Books', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                if (profile.books.isEmpty)
                  const Text('No books listed yet.')
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: bookGridDelegate,
                    itemCount: profile.books.length,
                    itemBuilder: (context, index) {
                      final book = profile.books[index];
                      return BookCard(
                        title: book.title,
                        author: book.author,
                        coverUrl: book.coverUrl,
                        ownerId: user.id,
                        ownerName: user.name,
                        available: book.available,
                        onTap: () => context.push(AppRoutes.bookDetail(book.id)),
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.xl),
                Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                if (profile.recentActivity.isEmpty)
                  const Text('Nothing yet.')
                else
                  for (final item in profile.recentActivity) ...[
                    ActivityCard(
                      icon: item.type.icon,
                      description: item.description,
                      timestamp: item.timestamp,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A clear green "Active now" pill within 15 minutes, a quiet neutral pill
/// with a relative time otherwise — the one place "active" status is
/// surfaced, made genuinely visible rather than small muted text.
///
/// NOTE: the green online-dot is a deliberate, named exception to the
/// "one accent color" rule — it's a near-universal convention (including
/// in WhatsApp, which this app already integrates with), not an
/// unconsidered color choice.
class _ActiveStatusChip extends StatelessWidget {
  const _ActiveStatusChip({required this.lastActiveAt});
  final DateTime? lastActiveAt;

  @override
  Widget build(BuildContext context) {
    if (lastActiveAt == null) return const SizedBox.shrink();

    final diff = DateTime.now().difference(lastActiveAt!);
    final isOnline = diff.inMinutes < 15;
    final scheme = Theme.of(context).colorScheme;
    final bg = isOnline ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final fg = isOnline ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: isOnline ? Colors.green : fg.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isOnline ? 'Active now' : 'Active ${_relativeTime(diff)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }

  String _relativeTime(Duration diff) {
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}