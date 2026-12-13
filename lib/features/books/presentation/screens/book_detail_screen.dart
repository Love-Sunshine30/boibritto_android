import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../../../requests/application/request_to_borrow_controller.dart';
import '../../application/book_detail_controller.dart';
import '../../application/book_form_controller.dart';

class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final int bookId;

  Future<void> _requestToBorrow(BuildContext context, WidgetRef ref) async {
    final messageController = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request to borrow'),
        content: TextField(
          controller: messageController,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Optional message to the owner'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Send')),
        ],
      ),
    );
    if (send != true || !context.mounted) return;

    final request = await ref
        .read(requestToBorrowControllerProvider.notifier)
        .submit(bookId, message: messageController.text.trim());

    if (!context.mounted) return;
    if (request != null) {
      context.push(AppRoutes.requestDetail(request.id));
    } else {
      final message = ref.read(requestToBorrowControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this listing?'),
        content: Text('"$title" will be permanently removed. This can\'t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref.read(bookFormControllerProvider.notifier).delete(bookId);
    if (!context.mounted) return;

    if (ok) {
      context.go(AppRoutes.books);
      messenger.showSnackBar(const SnackBar(content: Text('Listing deleted')));
    } else {
      final message = ref.read(bookFormControllerProvider).errorMessage;
      if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bookAsync = ref.watch(bookDetailControllerProvider(bookId));
    final ownProfile = ref.watch(ownProfileControllerProvider).when(
          data: (p) => p,
          loading: () => null,
          error: (_, __) => null,
        );
    final requestState = ref.watch(requestToBorrowControllerProvider);
    final deleting = ref.watch(bookFormControllerProvider).submitting;

    final loadedBook = bookAsync.when(
      data: (b) => b,
      loading: () => null,
      error: (_, __) => null,
    );
    final isOwner =
        loadedBook != null && ownProfile != null && ownProfile.user.id == loadedBook.ownerId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book'),
        actions: [
          if (isOwner)
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: deleting ? null : theme.colorScheme.error,
              ),
              tooltip: 'Delete listing',
              onPressed: deleting ? null : () => _confirmDelete(context, ref, loadedBook.title),
            ),
        ],
      ),
      body: bookAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Couldn't load this book: $err")),
        data: (book) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 104,
                      child: AspectRatio(
                        aspectRatio: 3 / 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: book.coverUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: theme.colorScheme.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: const Icon(Icons.menu_book, size: 32),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: theme.textTheme.titleLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text('by ${book.author}', style: theme.textTheme.bodyMedium),
                          if (book.genre.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              book.genre,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          StatusPill(
                            label: book.available ? 'Available' : 'On loan',
                            tone: book.available ? StatusTone.accepted : StatusTone.returned,
                            dot: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isOwner)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                          onPressed: () => context.push(AppRoutes.bookEdit(book.id)),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.forum_outlined, size: 18),
                          label: const Text('Discussion'),
                          onPressed: () => context.push(AppRoutes.bookForum(book.id)),
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (book.available)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: requestState.submitting
                            ? null
                            : () => _requestToBorrow(context, ref),
                        child: requestState.submitting
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Request to borrow'),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.forum_outlined, size: 18),
                      label: const Text('Discussion'),
                      onPressed: () => context.push(AppRoutes.bookForum(book.id)),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => context.push(AppRoutes.publicProfile(book.ownerId)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        AppAvatar(seed: book.ownerId.toString(), size: 36),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Listed by',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(book.ownerName, style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Divider(color: theme.colorScheme.outlineVariant),
                const SizedBox(height: AppSpacing.lg),
                Text('About this book', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(book.description, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
              ],
            ),
          );
        },
      ),
    );
  }
}