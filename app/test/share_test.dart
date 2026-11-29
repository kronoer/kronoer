import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/books/book.dart';
import 'package:kronoer/src/books/book_name_screen.dart';
import 'package:kronoer/src/entries/entry.dart';
import 'package:kronoer/src/entries/entry_editor_screen.dart';
import 'package:kronoer/src/entries/image_processing.dart';
import 'package:kronoer/src/entries/photo_picker.dart';
import 'package:kronoer/src/share/save_to_screen.dart';
import 'package:kronoer/src/share/share_app.dart';
import 'package:kronoer/src/links/link_fetcher.dart';
import 'package:kronoer/src/lock/app_lock.dart';
import 'package:kronoer/src/lock/app_lock_platform.dart';
import 'package:kronoer/src/lock/lock_screen.dart';
import 'package:kronoer/src/settings/saved_settings.dart';
import 'package:kronoer/src/share/share_platform.dart';
import 'package:kronoer/src/storage/in_memory_store.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/welcome/has_started.dart';
import 'package:kronoer/src/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_app_lock_platform.dart';

class _Photo implements PickedPhoto {
  _Photo(int byte) : bytes = Uint8List.fromList([byte]);

  final Uint8List bytes;
  var discarded = false;

  @override
  Future<Uint8List> read() async => bytes;

  @override
  Future<void> discard() async => discarded = true;
}

class _Share implements SharePlatform {
  _Share([this.content = const SharedContent()]);

  final SharedContent content;
  var finished = 0;

  @override
  Future<SharedContent> read() async => content;

  @override
  Future<void> finish() async => finished++;
}

/// Gives [card] for its link, and keeps every link it was asked for.
class _Fetcher implements LinkFetcher {
  _Fetcher(this.card);

  final LinkCard card;
  final asked = <String>[];

  @override
  Future<LinkCard?> fetch(String url) async {
    asked.add(url);
    return url == card.url ? card : null;
  }
}

/// Prepares a photo as its one byte, repeated: full twice, thumbnail once.
Future<ProcessedImage> _prepare(Uint8List bytes) async {
  final byte = bytes.single;
  return ProcessedImage(
    full: Uint8List.fromList([byte, byte]),
    thumbnail: Uint8List.fromList([byte]),
  );
}

void main() {
  group('the text of a shared Entry', () {
    test('is the subject, an empty line, then the text', () {
      expect(
        sharedEntryText(subject: 'A title', text: 'https://example.com/a'),
        'A title\n\nhttps://example.com/a',
      );
    });

    test('is the text alone without a subject', () {
      expect(sharedEntryText(text: 'Just a note'), 'Just a note');
      expect(
        sharedEntryText(subject: '  ', text: 'Just a note'),
        'Just a note',
      );
    });

    test('is the subject alone without a text', () {
      expect(sharedEntryText(subject: 'A title'), 'A title');
      expect(sharedEntryText(subject: 'A title', text: '\n'), 'A title');
    });

    test('leaves out the subject when the text starts with it', () {
      expect(
        sharedEntryText(
          subject: 'A title',
          text: 'A title https://example.com/a',
        ),
        'A title https://example.com/a',
      );
    });

    test('keeps the lines inside the text as they are', () {
      expect(sharedEntryText(text: '  one\n\n  two  \n'), 'one\n\n  two');
    });

    test('is empty when nothing was sent', () {
      expect(sharedEntryText(), isEmpty);
    });
  });

  group('a share from another app', () {
    final now = DateTime(2026, 11, 19, 14, 32);
    late InMemoryStore store;
    late Book garden;
    late Book kitchen;
    late Book trips;

    setUp(() async {
      store = InMemoryStore(clock: () => now);
      garden = await store.createBook('Garden');
      kitchen = await store.createBook('Kitchen');
      trips = await store.createBook('Trips');
    });
    tearDown(() => store.dispose());

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    Future<void> pumpShare(
      WidgetTester tester,
      _Share share, {
      bool started = true,
      List<Override> overrides = const [],
    }) async {
      tester.platformDispatcher.localesTestValue = [const Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inMemoryStoreProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => now),
            hasStartedProvider.overrideWith(() => HasStartedNotifier(started)),
            imageProcessorProvider.overrideWithValue(_prepare),
            sharePlatformProvider.overrideWithValue(share),
            ...overrides,
          ],
          child: const ShareApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<List<Entry>> entriesOf(Book book) =>
        store.watchEntries(book.id).first;

    List<String> rowTitles(WidgetTester tester) => [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        ((tile.title! as Text).data!),
    ];

    testWidgets('"Save to" lists New Book, then the Books, pinned first', (
      tester,
    ) async {
      await store.setBooksPinned([trips.id], pinned: true);
      await pumpShare(tester, _Share());

      expect(find.widgetWithText(AppBar, 'Save to'), findsOneWidget);
      expect(rowTitles(tester), ['New Book', 'Trips', 'Garden', 'Kitchen']);
    });

    testWidgets('App lock comes first when it is on', (tester) async {
      final lock = FakeAppLockPlatform()..answer = Unlock.cancelled;
      await pumpShare(
        tester,
        _Share(),
        overrides: [
          appLockPlatformProvider.overrideWithValue(lock),
          savedSettingsProvider.overrideWithValue(
            const SavedSettings(appLock: AppLockSettings(on: true)),
          ),
        ],
      );

      expect(find.byType(LockScreen), findsOneWidget);
      expect(find.byType(SaveToScreen), findsNothing);
      expect(lock.prompts, ['Unlock Kronoer']);

      lock.answer = Unlock.unlocked;
      await tapAndSettle(tester, find.text('Unlock'));

      expect(find.byType(LockScreen), findsNothing);
      expect(find.byType(SaveToScreen), findsOneWidget);
    });

    testWidgets('"Save to" never lists a Locked Book', (tester) async {
      await store.setBooksLocked([kitchen.id], locked: true);
      await pumpShare(tester, _Share());

      expect(rowTitles(tester), ['New Book', 'Garden', 'Trips']);
    });

    testWidgets('back on "Save to" saves nothing and goes back', (
      tester,
    ) async {
      final share = _Share(const SharedContent(text: 'A note'));
      await pumpShare(tester, share);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(share.finished, 1);
      for (final book in [garden, kitchen, trips]) {
        expect(await entriesOf(book), isEmpty);
      }
    });

    testWidgets('a Book opens the editor holding the shared text', (
      tester,
    ) async {
      final share = _Share(
        SharedContent(
          text: sharedEntryText(subject: 'A title', text: 'Some words'),
        ),
      );
      await pumpShare(tester, share);

      await tapAndSettle(tester, find.text('Garden'));

      expect(find.byType(EntryEditorScreen), findsOneWidget);
      expect(find.text('A title\n\nSome words'), findsOneWidget);
    });

    testWidgets('a shared link gets its Link card', (tester) async {
      const url = 'https://dapur.test/resep/sambal-matah';
      const card = LinkCard(url: url, title: 'Sambal Matah', site: 'Dapur');
      final fetcher = _Fetcher(card);
      final share = _Share(
        SharedContent(
          text: sharedEntryText(subject: 'Resep', text: url),
        ),
      );
      await pumpShare(
        tester,
        share,
        overrides: [linkFetcherProvider.overrideWithValue(fetcher)],
      );

      await tapAndSettle(tester, find.text('Garden'));
      await tester.pump(linkCardDelay);
      await tester.pumpAndSettle();

      expect(fetcher.asked, [url]);
      expect(find.text('Sambal Matah'), findsOneWidget);
      await tapAndSettle(tester, find.text('Done'));
      final entry = (await store.watchEntries(garden.id).first).single;
      expect((await store.watchEntry(entry.id).first)!.link, card);
    });

    testWidgets('"Done" saves the Entry and goes back', (tester) async {
      final share = _Share(const SharedContent(text: 'Some words'));
      await pumpShare(tester, share);
      await tapAndSettle(tester, find.text('Garden'));

      await tapAndSettle(tester, find.text('Done'));

      expect(share.finished, 1);
      expect((await entriesOf(garden)).single.text, 'Some words');
    });

    testWidgets('back in the editor saves the Entry and goes back', (
      tester,
    ) async {
      final share = _Share(const SharedContent(text: 'Some words'));
      await pumpShare(tester, share);
      await tapAndSettle(tester, find.text('Kitchen'));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(share.finished, 1);
      expect((await entriesOf(kitchen)).single.text, 'Some words');
    });

    testWidgets("the editor's back button saves the Entry and goes back", (
      tester,
    ) async {
      final share = _Share(const SharedContent(text: 'Some words'));
      await pumpShare(tester, share);
      await tapAndSettle(tester, find.text('Trips'));

      await tapAndSettle(tester, find.byType(BackButton));

      expect(share.finished, 1);
      expect((await entriesOf(trips)).single.text, 'Some words');
    });

    testWidgets('the shared photos are added and saved in order', (
      tester,
    ) async {
      final photos = [_Photo(1), _Photo(2), _Photo(3)];
      final share = _Share(SharedContent(photos: photos));
      await pumpShare(tester, share);
      await tapAndSettle(tester, find.text('Garden'));

      await tapAndSettle(tester, find.text('Done'));

      final entry = (await entriesOf(garden)).single;
      expect(entry.text, isEmpty);
      expect(
        [
          for (final id in entry.imageIds)
            (await store.image(entry.id, id, thumbnail: true)).single,
        ],
        [1, 2, 3],
      );
      expect(photos.every((photo) => photo.discarded), isTrue);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('says when more photos were shared than an Entry holds', (
      tester,
    ) async {
      await pumpShare(
        tester,
        _Share(SharedContent(photos: [_Photo(1)], more: true)),
      );
      await tapAndSettle(tester, find.text('Garden'));

      expect(
        find.text('An Entry can hold up to $maxImages photos.'),
        findsOneWidget,
      );
    });

    testWidgets('says when a shared photo could not be read', (tester) async {
      await pumpShare(
        tester,
        _Share(SharedContent(photos: [_Photo(1)], unreadable: 1)),
      );
      await tapAndSettle(tester, find.text('Garden'));

      expect(find.text("This photo couldn't be added."), findsOneWidget);
    });

    testWidgets('New Book creates the Book and opens the editor in it', (
      tester,
    ) async {
      final share = _Share(const SharedContent(text: 'Some words'));
      await pumpShare(tester, share);

      await tapAndSettle(tester, find.text('New Book'));
      expect(find.byType(CreateBookScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Recipes');
      await tapAndSettle(tester, find.byTooltip('Create Book'));

      expect(find.byType(EntryEditorScreen), findsOneWidget);
      await tapAndSettle(tester, find.text('Done'));

      final books = await store.watchBooks().first;
      final recipes = books.singleWhere((b) => b.name == 'Recipes');
      expect((await entriesOf(recipes)).single.text, 'Some words');
      expect(share.finished, 1);
    });

    testWidgets('back from New Book returns to "Save to"', (tester) async {
      final share = _Share();
      await pumpShare(tester, share);

      await tapAndSettle(tester, find.text('New Book'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(SaveToScreen), findsOneWidget);
      expect(share.finished, 0);
    });

    testWidgets('Welcome finished in a share is seen when the app is back', (
      tester,
    ) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final preferences = SharedPreferencesAsync();
      final container = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(preferences)],
      );
      addTearDown(container.dispose);
      expect(container.read(hasStartedProvider), isFalse);

      await saveHasStarted(preferences);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(container.read(hasStartedProvider), isTrue);
    });

    group('before Welcome was ever finished', () {
      setUp(() async {
        store.dispose();
        store = InMemoryStore(clock: () => now);
      });

      testWidgets('Welcome comes first, without Import', (tester) async {
        await pumpShare(tester, _Share(), started: false);

        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(find.text('Import'), findsNothing);
      });

      testWidgets('starting leads to "Save to" with the first Book', (
        tester,
      ) async {
        await pumpShare(tester, _Share(), started: false);

        await tapAndSettle(tester, find.text("Let's start writing"));

        expect(find.byType(SaveToScreen), findsOneWidget);
        expect(rowTitles(tester), ['New Book', 'My Book']);
      });

      testWidgets('back on Welcome goes back', (tester) async {
        final share = _Share();
        await pumpShare(tester, share, started: false);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(share.finished, 1);
      });
    });
  });
}
