import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../books/application/book_detail_controller.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../../application/forum_thread_controller.dart';
import '../../data/models/post.dart';
import '../widgets/post_compose_sheet.dart';
import '../widgets/post_tile.dart';

class BookForumScreen extends ConsumerStatefulWidget {
  const BookForumScreen({super.key, required this.bookId});
  final int bookId;

  @override
  ConsumerState<BookForumScreen> createState() => _BookForumScreenState();
}

class _BookForumScreenState extends ConsumerState<BookForumScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(forumThreadControllerProvider(widget.bookId).notifier).loadMore();
    }
  }

  void _openComposer() {
    showPostComposeSheet(
      context,
      onSubmit: (body) async {
        final failure =
            await ref.read(forumThreadControllerProvider(widget.bookId).notifier).createPost(body);
        if (failure != null && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Couldn't post — try again.")));
        }
      },
    );
  }

  Future<void> _handleEdit(Post post, String body) async {
    final failure = await ref
        .read(forumThreadControllerProvider(widget.bookId).notifier)
        .editPost(post.id, body);
    if (failure != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Couldn't save the edit — try again.")));
    }
  }

  Future<void> _handleDelete(Post post) async {
    final failure =
        await ref.read(forumThreadControllerProvider(widget.bookId).notifier).deletePost(post.id);
    if (failure != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Couldn't delete — try again.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(forumThreadControllerProvider(widget.bookId));
    final myId = ref.watch(ownProfileControllerProvider).when(
          data: (p) => p.user.id,
          loading: () => null,
          error: (_, __) => null,
        );
    final book = ref.watch(bookDetailControllerProvider(widget.bookId)).when(
          data: (b) => b,
          loading: () => null,
          error: (_, __) => null,
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              book?.title ?? 'Discussion',
              style: const TextStyle(fontSize: 17),
              overflow: TextOverflow.ellipsis,
            ),
            async.when(
              data: (thread) => Text(
                '${thread.posts.length} ${thread.posts.length == 1 ? 'post' : 'posts'}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openComposer,
        icon: const Icon(Icons.add),
        label: const Text('Post'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Couldn't load the discussion: $err")),
        data: (thread) {
          if (thread.posts.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.forum_outlined,
                      size: 40,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'No posts yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Be the first to say something about this book.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(forumThreadControllerProvider(widget.bookId).notifier).refresh(),
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                80, // clearance for the extended FAB
              ),
              itemCount: thread.posts.length + (thread.hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= thread.posts.length) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final post = thread.posts[index];
                return PostTile(
                  post: post,
                  isOwnPost: myId != null && myId == post.userId,
                  onEdit: (body) => _handleEdit(post, body),
                  onDelete: () => _handleDelete(post),
                );
              },
            ),
          );
        },
      ),
    );
  }
}