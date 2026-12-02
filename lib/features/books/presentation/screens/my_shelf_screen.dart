import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../widgets/book_card.dart';
import '../widgets/book_grid_delegate.dart';

class MyShelfScreen extends ConsumerWidget {
  const MyShelfScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(ownProfileControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My shelf')),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Couldn't load your books: $err")),
        data: (profile) {
          if (profile.books.isEmpty) {
            return const Center(child: Text("You haven't listed any books yet."));
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(ownProfileControllerProvider.notifier).refresh(),
            child: GridView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              gridDelegate: bookGridDelegate,
              itemCount: profile.books.length,
              itemBuilder: (context, index) {
                final book = profile.books[index];
                return BookCard(
                  title: book.title,
                  author: book.author,
                  coverUrl: book.coverUrl,
                  ownerId: profile.user.id,
                  ownerName: profile.user.name,
                  available: book.available,
                  onTap: () => context.push(AppRoutes.bookDetail(book.id)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}