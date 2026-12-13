import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../requests/application/incoming_requests_controller.dart';
import '../../../requests/application/sent_requests_controller.dart';
import '../../application/thread_list_controller.dart';
import '../../application/visible_threads_provider.dart';

class ThreadListScreen extends ConsumerWidget {
  const ThreadListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(visibleThreadsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Couldn't load messages: $err")),
        data: (threads) {
          if (threads.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 40,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('No conversations yet', style: theme.textTheme.titleMedium),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            // Request lists refresh too, since they decide which threads
            // count as returned.
            onRefresh: () => Future.wait([
              ref.read(threadListControllerProvider.notifier).refresh(),
              ref.read(sentRequestsControllerProvider.notifier).refresh(),
              ref.read(incomingRequestsControllerProvider.notifier).refresh(),
            ]),
            child: ListView.separated(
              itemCount: threads.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                indent: 72,
                color: theme.colorScheme.outlineVariant,
              ),
              itemBuilder: (context, index) {
                final t = threads[index];
                final isUnread = t.unreadCount > 0;

                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
                  leading: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AppAvatar(seed: t.otherParticipantId.toString(), size: 48),
                      if (isUnread)
                        Positioned(
                          right: -1,
                          top: -1,
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.colorScheme.surface, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(
                    t.bookTitle,
                    style: TextStyle(fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${t.otherParticipantName ?? 'Someone'}: ${t.lastMessagePreview}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                      color:
                          isUnread ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _relativeTime(t.lastMessageAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isUnread
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      if (isUnread) ...[
                        const SizedBox(height: 4),
                        _UnreadBadge(count: t.unreadCount),
                      ],
                    ],
                  ),
                  onTap: () => context.push(AppRoutes.threadDetail(t.requestId)),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              count > 9 ? '9+' : '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}