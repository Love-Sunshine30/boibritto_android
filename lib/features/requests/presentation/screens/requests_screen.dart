import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../application/incoming_requests_controller.dart';
import '../../application/sent_requests_controller.dart';
import '../../data/models/borrow_request.dart';
import '../widgets/request_card.dart';

/// Rejected and returned requests are finished business — hidden from
/// both lists. They stay cached, so a push notification that points at
/// one can still open its detail screen.
List<BorrowRequest> _activeOnly(List<BorrowRequest> requests) {
  return requests
      .where((r) => r.status != RequestStatus.rejected && r.status != RequestStatus.returned)
      .toList();
}

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Requests'),
          bottom: const TabBar(tabs: [Tab(text: 'Sent'), Tab(text: 'Incoming')]),
        ),
        body: const TabBarView(children: [_SentTab(), _IncomingTab()]),
      ),
    );
  }
}

class _SentTab extends ConsumerWidget {
  const _SentTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sentRequestsControllerProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text("Couldn't load requests: $err")),
      data: (all) {
        final requests = _activeOnly(all);
        if (requests.isEmpty) {
          return const _EmptyState(
            icon: Icons.outbox_outlined,
            title: 'No active requests',
            subtitle: "Books you've asked to borrow will show up here.",
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(sentRequestsControllerProvider.notifier).refresh(),
          child: _RequestListView(requests: requests),
        );
      },
    );
  }
}

class _IncomingTab extends ConsumerWidget {
  const _IncomingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(incomingRequestsControllerProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text("Couldn't load requests: $err")),
      data: (all) {
        final requests = _activeOnly(all);
        if (requests.isEmpty) {
          return const _EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No active requests',
            subtitle: 'Requests for your books will show up here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(incomingRequestsControllerProvider.notifier).refresh(),
          child: _RequestListView(requests: requests, showRequester: true),
        );
      },
    );
  }
}

class _RequestListView extends StatelessWidget {
  const _RequestListView({required this.requests, this.showRequester = false});
  final List<BorrowRequest> requests;
  final bool showRequester;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final r = requests[index];
        return RequestCard(
          request: r,
          otherPartyName: showRequester ? r.requesterName : null,
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}