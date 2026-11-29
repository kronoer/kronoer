import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/books/book_choice_tile.dart';
import 'package:kronoer/src/books/book_providers.dart';
import 'package:kronoer/src/books/cover_processing.dart';
import 'package:kronoer/src/share/share_platform.dart';
import 'package:kronoer/src/share/share_routes.dart';
import 'package:kronoer/src/theme/tokens.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:material_ui/material_ui.dart';

/// "Save to": where a share from another app goes. "New Book" first, then
/// the Books in Book list order, pinned ones first. Locked Books are never
/// here: they stay out of the rest of the app, and a share is no way in.
///
/// Tapping a Book opens the editor with what was shared; back saves
/// nothing and goes back to the app that shared.
class SaveToScreen extends ConsumerWidget {
  const SaveToScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final books = ref.watch(bookSummariesProvider).value ?? const [];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(ref.read(sharePlatformProvider).finish());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.saveTo)),
        body: ListView.separated(
          padding: const EdgeInsets.only(top: Space.xs, bottom: Space.xl),
          itemCount: books.length + 1,
          // Inset to where the names start.
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 70),
          itemBuilder: (context, i) {
            if (i == 0) {
              return BookChoiceTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    width: bookChoiceCoverWidth,
                    height: bookChoiceCoverWidth / coverAspectRatio,
                    child: ColoredBox(
                      color: scheme.secondaryContainer,
                      child: Center(
                        child: KIcon(
                          KIcons.plus,
                          size: 18,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                title: l10n.newBook,
                onTap: () => context.push(ShareRoutes.newBook),
              );
            }
            final book = books[i - 1].book;
            return BookChoiceTile.book(
              book,
              onTap: () => context.go(ShareRoutes.newEntry(book.id)),
            );
          },
        ),
      ),
    );
  }
}
