import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../profile/application/own_profile_controller.dart';
import '../data/books_repository.dart';
import 'book_detail_controller.dart';
import 'book_feed_controller.dart';

class BookFormState {
  const BookFormState({this.submitting = false, this.errorMessage});
  final bool submitting;
  final String? errorMessage;

  BookFormState copyWith({bool? submitting, String? errorMessage}) {
    return BookFormState(
      submitting: submitting ?? this.submitting,
      errorMessage: errorMessage,
    );
  }
}

class BookFormController extends Notifier<BookFormState> {
  @override
  BookFormState build() => const BookFormState();

  Future<bool> create({
    required String title,
    required String author,
    String? genre,
    String? description,
    String? coverUrl,
  }) {
    return _run(() async {
      await ref.read(booksRepositoryProvider).create(
            title: title,
            author: author,
            genre: genre,
            description: description,
            coverUrl: coverUrl,
          );
      ref.invalidate(bookFeedControllerProvider);
      ref.invalidate(ownProfileControllerProvider);
    });
  }

  Future<bool> update(
    int bookId, {
    String? title,
    String? author,
    String? genre,
    String? description,
    String? coverUrl,
    bool? available,
  }) {
    return _run(() async {
      final changes = <String, dynamic>{
        if (title != null) 'title': title,
        if (author != null) 'author': author,
        if (genre != null) 'genre': genre,
        if (description != null) 'description': description,
        if (coverUrl != null) 'cover_url': coverUrl,
        if (available != null) 'available': available,
      };
      await ref.read(booksRepositoryProvider).update(bookId, changes);
      ref.invalidate(bookFeedControllerProvider);
      ref.invalidate(bookDetailControllerProvider(bookId));
      ref.invalidate(ownProfileControllerProvider);
    });
  }

  Future<bool> delete(int bookId) {
    return _run(() async {
      await ref.read(booksRepositoryProvider).delete(bookId);
      ref.invalidate(bookFeedControllerProvider);
      // The detail provider for this id is deliberately NOT invalidated:
      // BookDetailScreen is still mounted until the caller pops it, and a
      // refetch of a just-deleted book would flash a 404 on screen.
      //
      // refresh() (not invalidate) keeps My Shelf's current books on
      // screen until the fresh list arrives; fire-and-forget since the
      // delete itself has already succeeded.
      unawaited(ref.read(ownProfileControllerProvider.notifier).refresh());
    });
  }

  Future<bool> _run(Future<void> Function() action) async {
    state = state.copyWith(submitting: true, errorMessage: null);
    try {
      await action();
      state = state.copyWith(submitting: false);
      return true;
    } catch (e) {
      state = state.copyWith(submitting: false, errorMessage: _messageFor(e));
      return false;
    }
  }

  String _messageFor(Object error) {
    return switch (Failure.from(error)) {
      ValidationFailure(:final message) => message,
      ConflictFailure(:final message) => message,
      ForbiddenFailure() => "You don't have permission to do that.",
      NotFoundFailure() => 'This book no longer exists.',
      _ => 'Something went wrong. Please try again.',
    };
  }
}

final bookFormControllerProvider =
    NotifierProvider<BookFormController, BookFormState>(BookFormController.new);