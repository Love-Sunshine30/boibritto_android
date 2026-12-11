import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../application/book_detail_controller.dart';
import '../../application/book_form_controller.dart';
import '../../data/models/book.dart';
import '../widgets/book_genres.dart';

class BookFormScreen extends ConsumerStatefulWidget {
  const BookFormScreen({super.key, this.editBookId});

  /// Null = create mode; non-null = editing that book.
  final int? editBookId;

  @override
  ConsumerState<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends ConsumerState<BookFormScreen> {
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _coverUrlController = TextEditingController();
  String? _selectedGenre;
  bool _prefilled = false;

  bool get isEditing => widget.editBookId != null;

  @override
  void initState() {
    super.initState();
    _coverUrlController.addListener(() => setState(() {})); // live preview
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _descriptionController.dispose();
    _coverUrlController.dispose();
    super.dispose();
  }

  void _prefillIfNeeded(Book book) {
    if (_prefilled) return;
    _titleController.text = book.title;
    _authorController.text = book.author;
    _descriptionController.text = book.description;
    _coverUrlController.text = book.coverUrl;
    _selectedGenre = kBookGenres.contains(book.genre) ? book.genre : null;
    _prefilled = true;
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final author = _authorController.text.trim();
    if (title.isEmpty || author.isEmpty) return;

    final controller = ref.read(bookFormControllerProvider.notifier);
    final ok = isEditing
        ? await controller.update(
            widget.editBookId!,
            title: title,
            author: author,
            genre: _selectedGenre,
            description: _descriptionController.text.trim(),
            coverUrl: _coverUrlController.text.trim(),
          )
        : await controller.create(
            title: title,
            author: author,
            genre: _selectedGenre,
            description: _descriptionController.text.trim().isEmpty
                ? null
                : _descriptionController.text.trim(),
            coverUrl: _coverUrlController.text.trim().isEmpty
                ? null
                : _coverUrlController.text.trim(),
          );

    if (ok && mounted) {
      context.pop();
    } else if (mounted) {
      final message = ref.read(bookFormControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookFormControllerProvider);

    if (isEditing) {
      ref.watch(bookDetailControllerProvider(widget.editBookId!)).whenData(_prefillIfNeeded);
    }

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit listing' : 'List a book')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: _coverUrlController.text.trim().isEmpty
                      ? Container(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_outlined,
                            size: 40,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: _coverUrlController.text.trim(),
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 40,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(label: 'Cover image URL', controller: _coverUrlController),
              const SizedBox(height: AppSpacing.md),
              AppTextField(label: 'Title', controller: _titleController),
              const SizedBox(height: AppSpacing.md),
              AppTextField(label: 'Author', controller: _authorController),
              const SizedBox(height: AppSpacing.md),
              Text('Genre', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: kBookGenres.map((genre) {
                  return ChoiceChip(
                    label: Text(genre),
                    selected: _selectedGenre == genre,
                    onSelected: (selected) =>
                        setState(() => _selectedGenre = selected ? genre : null),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Description',
                controller: _descriptionController,
                minLines: 3,
                maxLines: 6,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: isEditing ? 'Save changes' : 'List book',
                loading: state.submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}