import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/app.dart';
import 'package:kronoer/src/books/book_list_screen.dart';
import 'package:kronoer/src/licenses.dart';
import 'package:kronoer/src/rust/api/version.dart';
import 'package:kronoer/src/settings/about_screen.dart';
import 'package:kronoer/src/settings/settings.dart';
import 'package:kronoer/src/settings/settings_screen.dart';
import 'package:kronoer/src/settings/storage_card.dart';
import 'package:kronoer/src/storage/in_memory_store.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/storage/storage_use.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:kronoer/src/welcome/has_started.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

Finder _kIcon(KIcons icon) =>
    find.byWidgetPredicate((w) => w is KIcon && w.icon == icon);

/// Storage use that is [used] from the start, or never comes when null.
class _FixedStorageUse implements StorageUseRepository {
  _FixedStorageUse(this.used);

  final StorageUse? used;

  @override
  Stream<StorageUse> watchStorageUse() =>
      used == null ? const Stream.empty() : Stream.value(used!);
}

void main() {
  late InMemoryStore store;

  setUpAll(registerLicenses);
  setUp(() {
    store = InMemoryStore();
    PackageInfo.setMockInitialValues(
      appName: 'Kronoer',
      packageName: 'app.kronoer',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(() => store.dispose());

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    StorageUseRepository? storageUse,
  }) async {
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inMemoryStoreProvider.overrideWithValue(store),
          hasStartedProvider.overrideWith(() => HasStartedNotifier(true)),
          if (storageUse != null)
            storageUseRepositoryProvider.overrideWithValue(storageUse),
        ],
        child: const KronoerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, _kIcon(KIcons.settings));
    expect(find.byType(SettingsScreen), findsOneWidget);
  }

  Brightness brightness(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

  /// [title] in the app bar, not on the tab of the same name.
  Finder appBarTitle(String title) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(title));

  ListTile row(WidgetTester tester, String title) => tester.widget<ListTile>(
    find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
  );

  group('Settings', () {
    testWidgets('has a row for each category, saying what is inside', (
      tester,
    ) async {
      await openSettings(tester);

      final rows = [
        ('Security & privacy', 'App lock, lock again, link previews'),
        ('Theme', 'Follow system'),
        ('Language', 'Follow device · English'),
        ('Notifications', 'Writing reminder, time, sound, vibration'),
        ('Data', 'Storage, export, import, Trash'),
        ('About', 'Version, licenses'),
      ];
      for (final (title, hint) in rows) {
        expect(find.text(title), findsOneWidget, reason: title);
        expect(find.text(hint), findsOneWidget, reason: hint);
      }
      // In this order, top to bottom.
      final tops = [
        for (final (title, _) in rows) tester.getTopLeft(find.text(title)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    testWidgets('each category opens its page, and back returns', (
      tester,
    ) async {
      await openSettings(tester);

      for (final (title, page) in [
        ('Security & privacy', SecuritySettingsScreen),
        ('Notifications', NotificationSettingsScreen),
        ('Data', DataSettingsScreen),
        ('About', AboutScreen),
      ]) {
        await tapAndSettle(tester, find.text(title));
        expect(find.byType(page), findsOneWidget, reason: title);
        await tapAndSettle(tester, find.byType(BackButton));
        expect(find.byType(SettingsScreen), findsOneWidget, reason: title);
      }
    });

    testWidgets('Lock again is disabled while App lock is off', (tester) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Security & privacy'));

      expect(row(tester, 'App lock').enabled, isTrue);
      expect(row(tester, 'Lock again').enabled, isFalse);
    });

    testWidgets('Export is disabled with no Entry; Import is not', (
      tester,
    ) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Data'));

      expect(row(tester, 'Export').enabled, isFalse);
      expect(row(tester, 'Import').enabled, isTrue);
      expect(row(tester, 'Trash').enabled, isTrue);
    });

    testWidgets('back from the Trash goes to Data', (tester) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Data'));
      await tapAndSettle(tester, find.text('Trash'));

      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.byType(DataSettingsScreen), findsOneWidget);
    });
  });

  group('Storage', () {
    const used = StorageUse(photos: 112000000, writing: 3400000, trash: 0);

    /// The parts the Storage card's bar shows, each as tall as the bar.
    int barParts(WidgetTester tester) {
      final parts = find.descendant(
        of: find.descendant(
          of: find.byType(StorageCard),
          matching: find.byType(ClipRRect),
        ),
        matching: find.byType(ColoredBox),
      );
      for (final part in parts.evaluate()) {
        expect(part.size!.height, 8);
      }
      return parts.evaluate().length;
    }

    testWidgets('the Data page opens with the total and each part', (
      tester,
    ) async {
      await openSettings(tester, storageUse: _FixedStorageUse(used));
      await tapAndSettle(tester, find.text('Data'));

      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('What Kronoer keeps on this phone'), findsOneWidget);
      expect(find.text('115 MB'), findsOneWidget);
      for (final (part, size) in [
        ('Photos', '112 MB'),
        ('Writing', '3.4 MB'),
        ('In the Trash', '0 B'),
      ]) {
        expect(find.text(part), findsOneWidget, reason: part);
        expect(find.text(size), findsOneWidget, reason: part);
      }
      // A part with nothing in it is only in the legend.
      expect(barParts(tester), 2);
      // Above Export, and read as one sentence.
      expect(
        tester.getTopLeft(find.byType(StorageCard)).dy,
        lessThan(tester.getTopLeft(find.text('Export')).dy),
      );
      expect(
        find.bySemanticsLabel(
          'Storage: 115 MB, photos 112 MB, writing 3.4 MB, in the Trash 0 B',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a tiny part still shows in the bar', (tester) async {
      await openSettings(
        tester,
        storageUse: _FixedStorageUse(
          const StorageUse(photos: 900000000, writing: 2000, trash: 1),
        ),
      );
      await tapAndSettle(tester, find.text('Data'));

      expect(barParts(tester), 3);
    });

    testWidgets('in Indonesian, with a decimal comma', (tester) async {
      await openSettings(
        tester,
        locale: const Locale('id'),
        storageUse: _FixedStorageUse(used),
      );
      await tapAndSettle(tester, find.text('Data'));

      expect(find.text('Penyimpanan'), findsOneWidget);
      expect(find.text('Isi Kronoer di HP ini'), findsOneWidget);
      expect(find.text('3,4 MB'), findsOneWidget);
      expect(find.text('Di Sampah'), findsOneWidget);
    });

    testWidgets('shows its frame until the sizes come', (tester) async {
      await openSettings(tester, storageUse: _FixedStorageUse(null));
      await tapAndSettle(tester, find.text('Data'));

      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.textContaining(' B'), findsNothing);
    });

    test('sizes are in decimal units, rounded as Android rounds them', () {
      for (final (bytes, en, id) in [
        (0, '0 B', '0 B'),
        (999, '999 B', '999 B'),
        (1000, '1 KB', '1 KB'),
        (3400000, '3.4 MB', '3,4 MB'),
        (9960000, '10 MB', '10 MB'),
        (999600, '1 MB', '1 MB'),
        (12345678, '12 MB', '12 MB'),
        (1234567890, '1.2 GB', '1,2 GB'),
      ]) {
        expect(formatSize(bytes, 'en'), en, reason: '$bytes');
        expect(formatSize(bytes, 'id'), id, reason: '$bytes');
      }
    });
  });

  group('theme', () {
    testWidgets('follows the system until one is picked', (tester) async {
      await openSettings(tester);
      expect(find.text('Follow system'), findsOneWidget);
      expect(brightness(tester), Brightness.light);
    });

    testWidgets('Dark turns the app dark at once; the page stays open', (
      tester,
    ) async {
      await openSettings(tester);

      await tapAndSettle(tester, find.text('Theme'));
      expect(find.byType(ThemeScreen), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Radio<ThemeMode>), findsNWidgets(3));

      await tapAndSettle(tester, find.text('Dark'));

      expect(find.byType(ThemeScreen), findsOneWidget);
      expect(
        tester
            .widget<RadioGroup<ThemeMode>>(find.byType(RadioGroup<ThemeMode>))
            .groupValue,
        ThemeMode.dark,
      );
      expect(brightness(tester), Brightness.dark);

      await tapAndSettle(tester, find.byType(BackButton));
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
    });

    testWidgets('Light keeps it light on a dark device', (tester) async {
      await openSettings(tester);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(brightness(tester), Brightness.dark);

      await tapAndSettle(tester, find.text('Theme'));
      await tapAndSettle(tester, find.text('Light'));

      expect(brightness(tester), Brightness.light);
    });
  });

  group('rows', () {
    testWidgets('the icon and the switch sit between the title and the hint', (
      tester,
    ) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Security & privacy'));

      final row = find.widgetWithText(ListTile, 'App lock');
      // The title with the hint under it.
      final middle = tester
          .getCenter(
            find
                .ancestor(
                  of: find.text('App lock'),
                  matching: find.byType(Column),
                )
                .first,
          )
          .dy;
      expect(
        tester
            .getCenter(find.descendant(of: row, matching: find.byType(KIcon)))
            .dy,
        closeTo(middle, 0.5),
      );
      expect(
        tester
            .getCenter(find.descendant(of: row, matching: find.byType(Switch)))
            .dy,
        closeTo(middle, 0.5),
      );
    });

    testWidgets('a radio lines up with its label, not with the hint', (
      tester,
    ) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('Language'));

      final row = find.widgetWithText(ListTile, 'Follow device');
      final label = tester.getCenter(find.text('Follow device')).dy;
      final radio = find.descendant(
        of: row,
        matching: find.byType(Radio<LanguageChoice>),
      );
      expect(tester.getCenter(radio).dy, closeTo(label, 0.5));

      // The whole row picks it.
      await tapAndSettle(tester, find.text('Bahasa Indonesia'));
      expect(find.text('Bahasa'), findsOneWidget);
    });
  });

  group('language', () {
    testWidgets('English changes the app at once', (tester) async {
      await openSettings(tester, locale: const Locale('id'));
      // The choice, with the language it follows.
      expect(find.text('Ikuti perangkat · Bahasa Indonesia'), findsOneWidget);

      await tapAndSettle(tester, find.text('Bahasa'));
      expect(find.byType(LanguageScreen), findsOneWidget);
      // "Ikuti perangkat", with the device's language under it.
      expect(find.text('Ikuti perangkat'), findsOneWidget);
      expect(find.text('Bahasa Indonesia'), findsNWidgets(2));
      // Each language under its own name, with its Indonesian name under it
      // when that differs.
      expect(find.text('Inggris'), findsOneWidget);

      await tapAndSettle(tester, find.text('English'));

      // The page stays open, already in English.
      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Follow device'), findsOneWidget);
      expect(find.text('Indonesian'), findsOneWidget);
      expect(find.text('Inggris'), findsNothing);
      expect(find.text('English'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(appBarTitle('Settings'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      // Settings is a tab: back goes to the Book tab.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BookListScreen), findsOneWidget);
      expect(find.text('New Book'), findsOneWidget);
    });

    testWidgets('Bahasa Indonesia on an English device', (tester) async {
      await openSettings(tester, locale: const Locale('en'));
      expect(appBarTitle('Settings'), findsOneWidget);

      await tapAndSettle(tester, find.text('Language'));
      await tapAndSettle(tester, find.text('Bahasa Indonesia'));

      expect(find.byType(LanguageScreen), findsOneWidget);
      expect(find.text('Ikuti perangkat'), findsOneWidget);

      await tapAndSettle(tester, find.byType(BackButton));
      expect(appBarTitle('Pengaturan'), findsOneWidget);
    });
  });

  group('About', () {
    testWidgets('shows the version, the core, and the privacy note', (
      tester,
    ) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('About'));

      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.text('Version 0.1.0 (1)'), findsOneWidget);
      expect(find.text('core ${coreVersion()}'), findsOneWidget);
      expect(find.text('Your data is only on this device'), findsOneWidget);
    });

    testWidgets('the licenses page lists Keyline and no fonts', (tester) async {
      await openSettings(tester);
      await tapAndSettle(tester, find.text('About'));

      await tester.scrollUntilVisible(find.text('Open source licenses'), 100);
      await tester.tap(find.text('Open source licenses'));
      // The license page reads the license texts outside the fake clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LicensesScreen), findsOneWidget);
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Keyline Icons'),
        200,
        scrollable: list,
      );
      expect(find.text('Keyline Icons'), findsOneWidget);

      // Text uses the system font: no font is bundled, so none is listed
      // anywhere on the page, top to bottom.
      const fonts = ['Literata', 'Marck Script', 'Plus Jakarta Sans'];
      final position = tester.state<ScrollableState>(list).position;
      position.jumpTo(0);
      await tester.pump();
      while (true) {
        for (final font in fonts) {
          expect(find.text(font), findsNothing, reason: font);
        }
        if (position.pixels >= position.maxScrollExtent) break;
        position.jumpTo(position.pixels + 300);
        await tester.pump();
      }
    });
  });
}
