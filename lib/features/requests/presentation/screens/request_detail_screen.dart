import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../books/application/book_detail_controller.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../../../profile/application/public_profile_controller.dart';
import '../../application/request_action_controller.dart';
import '../../application/request_detail_controller.dart';
import '../../data/models/borrow_request.dart';
import '../widgets/request_status_x.dart';

class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.requestId});
  final int requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestAsync = ref.watch(requestDetailControllerProvider(requestId));
    final myId = ref.watch(ownProfileControllerProvider).when(
          data: (p) => p.user.id,
          loading: () => null,
          error: (_, __) => null,
        );
    final actionState = ref.watch(requestActionControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Request')),
      body: requestAsync.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Couldn't load this request: $err")),
        data: (request) {
          final isOwner = myId != null && myId == request.ownerId;
          final isRequester = myId != null && myId == request.requesterId;
          final canMessage =
              request.status != RequestStatus.pending && request.status != RequestStatus.rejected && request.status != RequestStatus.returned;
          final book = ref.watch(bookDetailControllerProvider(request.bookId)).when(
                data: (b) => b,
                loading: () => null,
                error: (_, __) => null,
              );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Compact header — same pattern as BookDetailScreen, so
                // actions are reachable without scrolling.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 56,
                        height: 76,
                        child: book == null
                            ? Container(color: theme.colorScheme.surfaceContainerHighest)
                            : CachedNetworkImage(
                                imageUrl: book.coverUrl,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.menu_book, size: 20),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(request.bookTitle, style: theme.textTheme.titleLarge),
                          const SizedBox(height: AppSpacing.sm),
                          StatusPill(label: request.status.label, tone: request.status.tone),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _ActionArea(
                  request: request,
                  isOwner: isOwner,
                  isRequester: isRequester,
                  submitting: actionState.submitting,
                ),
                const SizedBox(height: AppSpacing.lg),
                _OtherPartyRow(
                  request: request,
                  isOwner: isOwner,
                  canMessage: canMessage,
                ),
                if (request.message.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Text(request.message, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OtherPartyRow extends ConsumerWidget {
  const _OtherPartyRow({required this.request, required this.isOwner, required this.canMessage});
  final BorrowRequest request;
  final bool isOwner;
  final bool canMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Owner's view: requester name is already on the model, no fetch
    // needed. Requester's view: only ownerId is on the model — fetch
    // their public profile once, here, for the name (reusing the same
    // provider PublicProfileScreen itself uses).
    final int otherId = isOwner ? request.requesterId : request.ownerId;
    final String fallbackLabel = isOwner ? request.requesterName : 'Owner';
    final String name = isOwner
        ? request.requesterName
        : ref.watch(publicProfileControllerProvider(request.ownerId)).when(
              data: (p) => p.user.name,
              loading: () => fallbackLabel,
              error: (_, __) => fallbackLabel,
            );

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push(AppRoutes.publicProfile(otherId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            AppAvatar(seed: otherId.toString(), size: 36),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOwner ? 'Requested by' : 'Owner',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  Text(name, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            if (canMessage)
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline),
                tooltip: 'Message',
                onPressed: () => context.push(AppRoutes.threadDetail(request.id)),
              )
            else
              Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _ActionArea extends ConsumerWidget {
  const _ActionArea({
    required this.request,
    required this.isOwner,
    required this.isRequester,
    required this.submitting,
  });

  final BorrowRequest request;
  final bool isOwner;
  final bool isRequester;
  final bool submitting;

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted) {
      final message = ref.read(requestActionControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(requestActionControllerProvider.notifier);

    if (request.status == RequestStatus.pending && isOwner) {
      return Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Reject',
              variant: AppButtonVariant.tonal,
              loading: submitting,
              onPressed: () => _handle(context, ref, () => notifier.reject(request.id)),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppButton(
              label: 'Accept',
              loading: submitting,
              onPressed: () => _handle(context, ref, () => notifier.accept(request.id)),
            ),
          ),
        ],
      );
    }

    if (request.status == RequestStatus.accepted) {
      final myConfirmed = isOwner ? request.ownerConfirmed : request.borrowerConfirmed;
      if (myConfirmed) {
        return Chip(
          avatar: const Icon(Icons.hourglass_empty, size: 16),
          label: const Text('Waiting on the other side to confirm'),
        );
      }
      if (isOwner || isRequester) {
        return SizedBox(
          width: double.infinity,
          child: AppButton(
            label: isOwner ? "I've handed it over" : "I've received it",
            loading: submitting,
            onPressed: () => _handle(context, ref, () => notifier.confirmHandoff(request.id)),
          ),
        );
      }
    }

    if (request.status == RequestStatus.active && isOwner) {
      return SizedBox(
        width: double.infinity,
        child: AppButton(
          label: 'Mark as returned',
          loading: submitting,
          onPressed: () => _handle(context, ref, () => notifier.markReturned(request.id)),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}