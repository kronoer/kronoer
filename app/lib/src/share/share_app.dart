import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/app.dart';
import 'package:kronoer/src/books/book_name_screen.dart';
import 'package:kronoer/src/entries/entry_editor_screen.dart';
import 'package:kronoer/src/share/save_to_screen.dart';
import 'package:kronoer/src/share/share_platform.dart';
import 'package:kronoer/src/share/share_routes.dart';
import 'package:kronoer/src/welcome/has_started.dart';
import 'package:kronoer/src/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

/// A share from another app: App lock first when it is on, Welcome when it
/// was never finished, then "Save to", then the editor with what was shared.
/// Leaving either goes back to the app that shared.
///
/// It runs in an engine of its own, beside any run of the app's own screens,
/// over the same store. The Writing reminder and Kronoer Preview's check for
/// a new version are not started here; the app's own run does that.
class ShareApp extends ConsumerWidget {
  const ShareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read from the start, while the editor is still a tap away: copying
    // the photos may take a moment.
    ref.listen(sharedContentProvider, (_, _) {});

    return KronoerMaterialApp(router: ref.watch(shareRouterProvider));
  }
}

final shareRouterProvider = Provider<GoRouter>((ref) {
  final hasStarted = ValueNotifier(ref.read(hasStartedProvider));
  ref.listen(hasStartedProvider, (_, next) => hasStarted.value = next);
  void finish() => unawaited(ref.read(sharePlatformProvider).finish());

  final router = GoRouter(
    initialLocation: ShareRoutes.saveTo,
    refreshListenable: hasStarted,
    redirect: (_, state) {
      final atWelcome = state.uri.path == ShareRoutes.welcome;
      if (!hasStarted.value) return atWelcome ? null : ShareRoutes.welcome;
      return atWelcome ? ShareRoutes.saveTo : null;
    },
    routes: [
      GoRoute(
        path: ShareRoutes.welcome,
        builder: (_, _) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) finish();
          },
          child: WelcomeScreen(
            next: (_) => ShareRoutes.saveTo,
            canImport: false,
          ),
        ),
      ),
      GoRoute(
        path: ShareRoutes.saveTo,
        builder: (_, _) => const SaveToScreen(),
        routes: [
          GoRoute(
            path: 'new-book',
            builder: (_, _) => CreateBookScreen(next: ShareRoutes.newEntry),
          ),
        ],
      ),
      GoRoute(
        path: '/books/:bookId/entries/new',
        builder: (_, s) => SharedEntryEditor(
          bookId: s.pathParameters['bookId']!,
          onClosed: finish,
        ),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    hasStarted.dispose();
  });
  return router;
});

/// The editor for a new Entry in [bookId] holding what was shared, once it
/// is read. Says when some photos were left out.
class SharedEntryEditor extends ConsumerStatefulWidget {
  const SharedEntryEditor({
    required this.bookId,
    required this.onClosed,
    super.key,
  });

  final String bookId;
  final VoidCallback onClosed;

  @override
  ConsumerState<SharedEntryEditor> createState() => _SharedEntryEditorState();
}

class _SharedEntryEditorState extends ConsumerState<SharedEntryEditor> {
  var _told = false;

  /// Once: past the limit, then a photo that could not be read.
  void _tell(SharedContent shared) {
    if (_told) return;
    _told = true;
    if (!shared.more && shared.unreadable == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              shared.more ? l10n.imageLimit(maxImages) : l10n.imageNotAdded,
            ),
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final shared = ref.watch(sharedContentProvider);
    // Reading never throws; until it is done the page waits.
    final content = shared.value;
    if (content == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    _tell(content);
    return EntryEditorScreen(
      bookId: widget.bookId,
      initialText: content.text,
      initialPhotos: content.photos,
      onClosed: widget.onClosed,
    );
  }
}
