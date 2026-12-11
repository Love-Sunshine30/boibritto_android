import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/books_repository.dart';
import '../data/models/book.dart';

class BookFeedState {
  const BookFeedState({
    required this.books,
    required this.nextCursor,
    this.loadingMore = false,
    this.query = '',
    this.genre,
  });

  final List<Book> books;
  final DateTime? nextCursor;
  final bool loadingMore;
  final String query;
  final String? genre;

  bool get hasMore => nextCursor != null;

  BookFeedState copyWith({
    List<Book>? books,
    DateTime? Function()? nextCursor,
    bool? loadingMore,
    String? query,
    String? Function()? genre,
  }) {
    return BookFeedState(
      books: books ?? this.books,
      nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
      loadingMore: loadingMore ?? this.loadingMore,
      query: query ?? this.query,
      genre: genre != null ? genre() : this.genre,
    );
  }
}

/// Sentinel distinguishing "genre not passed" from "genre explicitly
/// cleared to null" — `??` alone can't tell those apart, which was the
/// actual bug: selecting "All" (genre: null) was silently falling back to
/// the previously-selected genre instead of clearing it.
const _unset = Object();

class BookFeedController extends AsyncNotifier<BookFeedState> {
  @override
  Future<BookFeedState> build() async {
    final page = await ref.read(booksRepositoryProvider).fetchFirstPage();
    return BookFeedState(books: page.books, nextCursor: page.nextCursor);
  }

  Future<void> search(String query) => _reload(query: query);

  Future<void> filterByGenre(String? genre) => _reload(genre: genre);

  Future<void> refresh() => _reload();

  Future<void> _reload({String? query, Object? genre = _unset}) async {
    final current = state.when(data: (s) => s, loading: () => null, error: (_, __) => null);
    final effectiveQuery = query ?? current?.query ?? '';
    final effectiveGenre = identical(genre, _unset) ? current?.genre : genre as String?;

    // ignore: invalid_use_of_internal_member
    state = const AsyncLoading<BookFeedState>().copyWithPrevious(state);
    state = await AsyncValue.guard(() async {
      final page = await ref.read(booksRepositoryProvider).fetchFirstPage(
            q: effectiveQuery.isEmpty ? null : effectiveQuery,
            genre: effectiveGenre,
          );
      return BookFeedState(
        books: page.books,
        nextCursor: page.nextCursor,
        query: effectiveQuery,
        genre: effectiveGenre,
      );
    });
  }

  Future<void> loadMore() async {
    final current = state.when(data: (s) => s, loading: () => null, error: (_, __) => null);
    if (current == null || !current.hasMore || current.loadingMore) return;

    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final page = await ref.read(booksRepositoryProvider).fetchNextPage(
            cursor: current.nextCursor!,
            q: current.query.isEmpty ? null : current.query,
            genre: current.genre,
          );
      state = AsyncData(
        current.copyWith(
          books: [...current.books, ...page.books],
          nextCursor: () => page.nextCursor,
          loadingMore: false,
        ),
      );
    } catch (_) {
      // Keep existing books on screen — don't blow away good data with an
      // error for a failed "load more" (architecture §8).
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }
}

final bookFeedControllerProvider =
    AsyncNotifierProvider<BookFeedController, BookFeedState>(BookFeedController.new);