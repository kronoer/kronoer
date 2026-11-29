import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/app.dart';
import 'package:kronoer/src/books/book.dart';
import 'package:kronoer/src/entries/entry.dart';
import 'package:kronoer/src/entries/entry_editor_screen.dart';
import 'package:kronoer/src/entries/entry_read_screen.dart';
import 'package:kronoer/src/links/link_card_view.dart';
import 'package:kronoer/src/links/link_fetcher.dart';
import 'package:kronoer/src/settings/saved_settings.dart';
import 'package:kronoer/src/storage/in_memory_store.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:kronoer/src/update/update_platform.dart';
import 'package:kronoer/src/welcome/has_started.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_update_platform.dart';

Finder _kIcon(KIcons icon) =>
    find.byWidgetPredicate((w) => w is KIcon && w.icon == icon);

/// Gives the cards it was told, and keeps every link it was asked for.
class _Fetcher implements LinkFetcher {
  final cards = <String, LinkCard>{};
  final asked = <String>[];

  @override
  Future<LinkCard?> fetch(String url) async {
    asked.add(url);
    return cards[url];
  }
}

const _matah = 'https://dapur.test/resep/sambal-matah';
const _lawar = 'https://dapur.test/resep/lawar';

LinkCard _card(String url, String title) =>
    LinkCard(url: url, title: title, site: 'Dapur Nusantara');

void main() {
  final now = DateTime(2026, 11, 29, 16, 40);
  late InMemoryStore store;
  late _Fetcher fetcher;
  late FakeUpdatePlatform browser;
  late Book book;

  setUp(() async {
    store = InMemoryStore(clock: () => now);
    fetcher = _Fetcher()
      ..cards[_matah] = _card(_matah, 'Sambal Matah Khas Bali')
      ..cards[_lawar] = _card(_lawar, 'Lawar Sayur');
    browser = FakeUpdatePlatform();
    book = await store.createBook('Dapur');
  });
  tearDown(() => store.dispose());

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester, {bool linkPreviews = true}) async {
    tester.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inMemoryStoreProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => now),
          hasStartedProvider.overrideWith(() => HasStartedNotifier(true)),
          linkFetcherProvider.overrideWithValue(fetcher),
          updatePlatformProvider.overrideWithValue(browser),
          savedSettingsProvider.overrideWithValue(
            SavedSettings(linkPreviews: linkPreviews),
          ),
        ],
        child: const KronoerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> writeNew(WidgetTester tester) async {
    await pumpApp(tester);
    await tapAndSettle(tester, find.text(book.name));
    await tapAndSettle(tester, find.byType(FloatingActionButton));
    expect(find.byType(EntryEditorScreen), findsOneWidget);
  }

  /// Types [text] and waits long enough for the Link card and the save.
  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(linkCardDelay);
    await tester.pumpAndSettle();
    await tester.pump(autosaveDelay);
    await tester.pumpAndSettle();
  }

  Future<Entry> stored() async {
    final entry = (await store.watchEntries(book.id).first).single;
    return (await store.watchEntry(entry.id).first)!;
  }

  /// Opens the read view of the one Entry in [book].
  Future<void> openEntry(
    WidgetTester tester,
    String text, {
    bool linkPreviews = true,
  }) async {
    await pumpApp(tester, linkPreviews: linkPreviews);
    await tapAndSettle(tester, find.text(book.name));
    await tapAndSettle(tester, find.textContaining(text));
    expect(find.byType(EntryReadScreen), findsOneWidget);
  }

  Finder cardTitled(String title) => find.descendant(
    of: find.byType(LinkCardView),
    matching: find.text(title),
  );

  group('in the editor', () {
    testWidgets('a typed link gets its card under the text, saved with it', (
      tester,
    ) async {
      await writeNew(tester);
      await type(tester, 'Resep dari Bu Ketut.\n$_matah');

      expect(fetcher.asked, [_matah]);
      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);
      expect(cardTitled('Dapur Nusantara'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(LinkCardView)).dy,
        greaterThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
      expect((await stored()).link, fetcher.cards[_matah]);
    });

    testWidgets('a link being typed is asked for once typing pauses', (
      tester,
    ) async {
      await writeNew(tester);
      await tester.enterText(find.byType(TextField), 'https://dapur.te');
      await tester.pump(const Duration(milliseconds: 300));
      await type(tester, _matah);

      expect(fetcher.asked, [_matah]);
    });

    testWidgets('× removes the card for good and keeps the link', (
      tester,
    ) async {
      await writeNew(tester);
      await type(tester, 'Resep $_matah');

      await tapAndSettle(tester, find.bySemanticsLabel('Remove link preview'));
      await tester.pump(autosaveDelay);
      await tester.pumpAndSettle();

      expect(find.byType(LinkCardView), findsNothing);
      expect((await stored()).text, 'Resep $_matah');
      expect((await stored()).link, const RemovedLink(_matah));

      await type(tester, 'Resep enak $_matah');
      expect(find.byType(LinkCardView), findsNothing);
      expect(fetcher.asked, [_matah]);
    });

    testWidgets('a new first link gets its own card, and no link none', (
      tester,
    ) async {
      await writeNew(tester);
      await type(tester, 'Resep $_matah');
      await type(tester, 'Resep $_lawar lalu $_matah');

      expect(cardTitled('Lawar Sayur'), findsOneWidget);
      expect((await stored()).link, fetcher.cards[_lawar]);

      // The first link back again has its card without asking again.
      await type(tester, 'Resep $_matah');
      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);
      expect(fetcher.asked, [_matah, _lawar]);

      await type(tester, 'Resep tanpa tautan');
      expect(find.byType(LinkCardView), findsNothing);
      expect((await stored()).link, isNull);
    });

    testWidgets('a card it cannot take leaves the link plain, until the '
        'editor opens again', (tester) async {
      fetcher.cards.remove(_matah);
      await writeNew(tester);
      await type(tester, 'Resep $_matah');

      expect(find.byType(LinkCardView), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      await type(tester, 'Resep sambal $_matah');
      expect(fetcher.asked, [_matah]);

      await tapAndSettle(tester, find.text('Done'));
      expect(find.byType(EntryReadScreen), findsOneWidget);
      expect(fetcher.asked, [_matah]);

      fetcher.cards[_matah] = _card(_matah, 'Sambal Matah Khas Bali');
      await tapAndSettle(tester, _kIcon(KIcons.pen));
      await tester.pump(linkCardDelay);
      await tester.pumpAndSettle();

      expect(fetcher.asked, [_matah, _matah]);
      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);
    });
  });

  group('with Link previews off', () {
    testWidgets('nothing is asked, and the cards Entries have stay', (
      tester,
    ) async {
      await store.createEntry(
        bookId: book.id,
        text: 'Resep $_matah',
        link: fetcher.cards[_matah],
      );
      await openEntry(tester, 'Resep', linkPreviews: false);
      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);

      await tapAndSettle(tester, _kIcon(KIcons.pen));
      await tester.pump(linkCardDelay);
      await tester.pumpAndSettle();
      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);

      await type(tester, 'Resep $_lawar');
      expect(find.byType(LinkCardView), findsNothing);
      expect(fetcher.asked, isEmpty);
    });
  });

  group('in the read view', () {
    testWidgets('the card is shown as stored and opens the link', (
      tester,
    ) async {
      await store.createEntry(
        bookId: book.id,
        text: 'Resep $_matah',
        link: fetcher.cards[_matah],
      );
      await openEntry(tester, 'Resep');

      expect(cardTitled('Sambal Matah Khas Bali'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove link preview'), findsNothing);
      await tapAndSettle(tester, find.byType(LinkCardView));

      expect(browser.opened, [Uri.parse(_matah)]);
      expect(fetcher.asked, isEmpty);
    });

    testWidgets('says when there is no browser', (tester) async {
      browser.browser = false;
      await store.createEntry(
        bookId: book.id,
        text: 'Resep $_matah',
        link: fetcher.cards[_matah],
      );
      await openEntry(tester, 'Resep');
      await tapAndSettle(tester, find.byType(LinkCardView));

      expect(find.text('No browser to open the link'), findsOneWidget);
    });

    testWidgets('an Entry without a card shows none, and asks for none', (
      tester,
    ) async {
      await store.createEntry(bookId: book.id, text: 'Resep $_matah');
      await openEntry(tester, 'Resep');
      await tester.pump(linkCardDelay);
      await tester.pumpAndSettle();

      expect(find.byType(LinkCardView), findsNothing);
      expect(fetcher.asked, isEmpty);
    });

    testWidgets('a card without a picture shows the link icon', (tester) async {
      await store.createEntry(
        bookId: book.id,
        text: 'Resep $_matah',
        link: fetcher.cards[_matah],
      );
      await openEntry(tester, 'Resep');

      expect(
        find.descendant(
          of: find.byType(LinkCardView),
          matching: _kIcon(KIcons.link),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('Security & privacy has Link previews, on at the start', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, _kIcon(KIcons.settings));
    expect(find.text('App lock, lock again, link previews'), findsOneWidget);
    await tapAndSettle(tester, find.text('Security & privacy'));

    Switch toggle() => tester.widget<Switch>(
      find.descendant(
        of: find.ancestor(
          of: find.text('Link previews'),
          matching: find.byType(ListTile),
        ),
        matching: find.byType(Switch),
      ),
    );
    expect(find.text('Security & privacy'), findsWidgets);
    expect(toggle().value, isTrue);
    await tapAndSettle(tester, find.text('Link previews'));
    expect(toggle().value, isFalse);
  });
}
