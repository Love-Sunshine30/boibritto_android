import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../profile/application/own_profile_controller.dart';
import '../../application/book_feed_controller.dart';
import '../widgets/book_card.dart';
import '../widgets/book_genres.dart';
import '../widgets/book_grid_delegate.dart';

class BookFeedScreen extends ConsumerStatefulWidget {
  const BookFeedScreen({super.key});

  @override
  ConsumerState<BookFeedScreen> createState() => _BookFeedScreenState();
}

class _BookFeedScreenState extends ConsumerState<BookFeedScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(bookFeedControllerProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(bookFeedControllerProvider.notifier).search(value);
    });
  }

  String _sectionTitle(BookFeedState state) {
    if (state.query.isNotEmpty) return '"${state.query}" results';
    if (state.genre != null) return '${state.genre} books';
    return 'All books';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedAsync = ref.watch(bookFeedControllerProvider);
    final selectedGenre = feedAsync.when(
      data: (s) => s.genre,
      loading: () => null,
      error: (_, __) => null,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(bookFeedControllerProvider.notifier).refresh(),
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Boibritto', style: theme.textTheme.headlineMedium),
                            Text(
                              'Discover books to borrow',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final userId = ref.watch(ownProfileControllerProvider).when(
                                data: (p) => p.user.id.toString(),
                                loading: () => null,
                                error: (_, __) => null,
                              );
                          return InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: () => context.push(AppRoutes.myProfile),
                            child: userId == null
                                ? const CircleAvatar(radius: 28, child: Icon(Icons.person_outline))
                                : AppAvatar(seed: userId, size: 56),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
                sliver: SliverToBoxAdapter(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search books or authors',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHigh,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: kBookGenres.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final genre = index == 0 ? 'All' : kBookGenres[index - 1];
                        final selected = (selectedGenre ?? 'All') == genre;
                        return FilterChip(
                          label: Text(genre),
                          selected: selected,
                          onSelected: (_) => ref
                              .read(bookFeedControllerProvider.notifier)
                              .filterByGenre(genre == 'All' ? null : genre),
                        );
                      },
                    ),
                  ),
                ),
              ),
              feedAsync.when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => SliverFillRemaining(
                  child: Center(child: Text("Couldn't load books: $err")),
                ),
                data: (feedState) {
                  if (feedState.books.isEmpty) {
                    return const SliverFillRemaining(
                      child: Center(child: Text('No books match your search yet.')),
                    );
                  }
                  return SliverMainAxisGroup(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_sectionTitle(feedState), style: theme.textTheme.titleLarge),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            '${feedState.books.length} book${feedState.books.length == 1 ? '' : 's'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.xl,
                        ),
                        sliver: SliverGrid(
                          gridDelegate: bookGridDelegate,
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final book = feedState.books[index];
                              return BookCard(
                                title: book.title,
                                author: book.author,
                                coverUrl: book.coverUrl,
                                ownerId: book.ownerId,
                                ownerName: book.ownerName,
                                available: book.available,
                                onTap: () => context.push(AppRoutes.bookDetail(book.id)),
                              );
                            },
                            childCount: feedState.books.length,
                          ),
                        ),
                      ),
                      if (feedState.hasMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: AppSpacing.xl),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}