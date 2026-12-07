import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../../../profile/application/public_profile_controller.dart';
import '../../../requests/application/request_detail_controller.dart';
import '../../application/thread_detail_controller.dart';
import '../../application/thread_list_controller.dart';
import '../widgets/date_separator.dart';
import '../widgets/message_bubble.dart';
import '../../data/messages_repository.dart';

class ThreadDetailScreen extends ConsumerStatefulWidget {
  const ThreadDetailScreen({super.key, required this.requestId});
  final int requestId;

  @override
  ConsumerState<ThreadDetailScreen> createState() => _ThreadDetailScreenState();
}

class _ThreadDetailScreenState extends ConsumerState<ThreadDetailScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _markRead();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _markRead(); // final reset on leaving, so the list ends up consistent
    super.dispose();
  }

  void _markRead() {
    ref.read(threadListControllerProvider.notifier).markRead(widget.requestId);
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final composer = ref.read(composerControllerProvider(widget.requestId).notifier);
    _controller.clear();
    final ok = await composer.send(text);
    if (!ok && mounted) {
      final message = ref.read(composerControllerProvider(widget.requestId)).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  /// Reads straight off ThreadListController's already-cached list —
  /// avoids a second fetch when the thread list itself already has this
  /// request's otherParticipantId. Falls back to deriving it from
  /// BorrowRequest (owner/requester id) only if this specific thread
  /// hasn't been loaded into that list yet — e.g. arriving here directly
  /// from a push notification or a request's "Message" button before ever
  /// opening the Messages tab.
  int? _otherId(WidgetRef ref, int? myId) {
    final fromThreadList = ref.watch(threadListControllerProvider).when(
          data: (threads) {
            for (final t in threads) {
              if (t.requestId == widget.requestId) return t.otherParticipantId;
            }
            return null;
          },
          loading: () => null,
          error: (_, __) => null,
        );
    if (fromThreadList != null) return fromThreadList;
    if (myId == null) return null;

    return ref.watch(requestDetailControllerProvider(widget.requestId)).when(
          data: (r) => myId == r.ownerId ? r.requesterId : r.ownerId,
          loading: () => null,
          error: (_, __) => null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final messagesAsync = ref.watch(threadMessagesProvider(widget.requestId));
    final myId = ref.watch(ownProfileControllerProvider).when(
          data: (p) => p.user.id,
          loading: () => null,
          error: (_, __) => null,
        );

    ref.listen(threadMessagesProvider(widget.requestId), (previous, next) {
      final messages = next.value;
      if (messages == null || messages.isEmpty) return;
      if (messages.length == (previous?.value?.length ?? 0)) return;
      if (messages.last.senderId != myId) _markRead();
    });

    final composerState = ref.watch(composerControllerProvider(widget.requestId));
    final otherId = _otherId(ref, myId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: otherId == null
            ? const Text('Conversation')
            : Consumer(
                builder: (context, ref, _) {
                  final other = ref.watch(publicProfileControllerProvider(otherId)).when(
                        data: (p) => p,
                        loading: () => null,
                        error: (_, __) => null,
                      );
                  final isOnline = other?.user.lastActiveAt != null &&
                      DateTime.now().difference(other!.user.lastActiveAt!).inMinutes < 15;

                  return Row(
                    children: [
                      Stack(
                        children: [
                          AppAvatar(seed: otherId.toString(), size: 36),
                          if (isOnline)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: theme.colorScheme.surface, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              other?.user.name ?? 'Conversation',
                              style: const TextStyle(fontSize: 16),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (other != null)
                              Text(
                                isOnline ? 'Active now' : 'Offline',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isOnline
                                      ? Colors.green
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text("Couldn't load messages: $err")),
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      'Say hello.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final i = messages.length - 1 - index;
                    final message = messages[i];
                    final previous = i > 0 ? messages[i - 1] : null;
                    final isMine = message.senderId == myId;
                    final showDateSeparator =
                        previous == null || !_isSameDay(previous.createdAt, message.createdAt);

                    return Column(
                      children: [
                        if (showDateSeparator) DateSeparator(date: message.createdAt),
                        MessageBubble(message: message, isMine: isMine),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _controller,
                        maxLength: 2000,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Message',
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _SendButton(
                    enabled: _controller.text.trim().isNotEmpty && !composerState.sending,
                    sending: composerState.sending,
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.sending, required this.onPressed});
  final bool enabled;
  final bool sending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 44,
      height: 44,
      child: Material(
        color: enabled ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: sending
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : Icon(
                    Icons.arrow_upward,
                    size: 20,
                    color: enabled ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
                  ),
          ),
        ),
      ),
    );
  }
}