import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../application/thread_list_controller.dart';
import '../../application/thread_read_states_controller.dart';

class ThreadListScreen extends ConsumerWidget {
  const ThreadListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(threadListControllerProvider);
    final readStates = ref.watch(threadReadStatesProvider).when(
          data: (m) => m,
          loading: () => const <int, DateTime>{},
          error: (_, __) => const <int, DateTime>{},
        );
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
            onRefresh: () => ref.read(threadListControllerProvider.notifier).refresh(),
            child: ListView.separated(
              itemCount: threads.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                indent: 72,
                color: theme.colorScheme.outlineVariant,
              ),
              itemBuilder: (context, index) {
                final t = threads[index];
                final lastViewed = readStates[t.requestId];
                final isUnread = lastViewed == null || t.lastMessageAt.isAfter(lastViewed);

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
                  trailing: Text(
                    _relativeTime(t.lastMessageAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isUnread ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                      fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                    ),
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