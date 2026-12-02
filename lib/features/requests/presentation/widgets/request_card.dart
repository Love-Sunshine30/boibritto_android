import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../books/application/book_detail_controller.dart';
import '../../data/models/borrow_request.dart';
import 'request_status_x.dart';

/// One row for both Sent and Incoming — book cover (cache-first, no
/// network call) + title + the other party (where known — see
/// `otherPartyName`) + relative time + status, all in one scannable line.
class RequestCard extends ConsumerWidget {
  const RequestCard({
    super.key,
    required this.request,
    this.otherPartyName,
  });

  final BorrowRequest request;

  /// Incoming: always the requester's name (already on the model). Sent:
  /// null — the owner's name isn't on BorrowRequest, and fetching it per
  /// list row would mean one extra call per item; the detail screen does
  /// that single lookup instead, once, where it's cheap.
  final String? otherPartyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final book = ref.watch(bookDetailControllerProvider(request.bookId)).when(
          data: (b) => b,
          loading: () => null,
          error: (_, __) => null,
        );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(AppRoutes.requestDetail(request.id)),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 44,
                height: 60,
                child: book == null
                    ? Container(color: theme.colorScheme.surfaceContainerHighest)
                    : CachedNetworkImage(
                        imageUrl: book.coverUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: const Icon(Icons.menu_book, size: 18),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.bookTitle,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (otherPartyName != null)
                    Row(
                      children: [
                        AppAvatar(seed: request.requesterId.toString(), size: 16),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            otherPartyName!,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      _relativeTime(request.createdAt),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StatusPill(label: request.status.label, tone: request.status.tone),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}