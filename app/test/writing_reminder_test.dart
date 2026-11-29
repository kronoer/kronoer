import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/app.dart';
import 'package:kronoer/src/reminder/reminder_channel.dart';
import 'package:kronoer/src/reminder/reminder_platform.dart';
import 'package:kronoer/src/reminder/writing_reminder.dart';
import 'package:kronoer/src/settings/saved_settings.dart';
import 'package:kronoer/src/settings/settings.dart';
import 'package:kronoer/src/settings/settings_screen.dart';
import 'package:kronoer/src/storage/in_memory_store.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:kronoer/src/welcome/has_started.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A device that records what is scheduled and answers as told.
class FakeReminderPlatform implements ReminderPlatform {
  bool allowed = true;

  /// What asking to notify answers; asking also allows when true.
  bool grants = true;
  int asked = 0;
  int settingsOpened = 0;
  ReminderSchedule? scheduled;
  VoidCallback? opened;

  /// The device's notification channels, by ID.
  final channels = <String, ReminderChannel>{};

  /// Each replacement, in order.
  final replaced = <(String from, String to, ReminderChannel channel)>[];

  NotificationSounds sounds = const NotificationSounds();
  final played = <ReminderSound>[];
  int stopped = 0;

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async {
    asked++;
    if (grants) allowed = true;
    return grants;
  }

  @override
  Future<void> schedule(ReminderSchedule schedule) async {
    scheduled = schedule;
    channels.putIfAbsent(schedule.channelId, () => schedule.channel);
  }

  @override
  Future<void> cancel() async => scheduled = null;

  @override
  Future<void> openNotificationSettings() async => settingsOpened++;

  @override
  Future<ReminderChannel?> readChannel(String id) async => channels[id];

  @override
  Future<void> replaceChannel({
    required String from,
    required String to,
    required ReminderChannel channel,
  }) async {
    replaced.add((from, to, channel));
    channels
      ..remove(from)
      ..[to] = channel;
  }

  @override
  Future<NotificationSounds> notificationSounds() async => sounds;

  @override
  Future<void> playSound(ReminderSound sound) async => played.add(sound);

  @override
  Future<void> stopSound() async => stopped++;

  @override
  void onOpened(VoidCallback opened) => this.opened = opened;
}

Finder _kIcon(KIcons icon) =>
    find.byWidgetPredicate((w) => w is KIcon && w.icon == icon);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const eight = TimeOfDay(hour: 20, minute: 0);

  group('the next reminder', () {
    test('is today when the time is still ahead', () {
      expect(
        nextReminder(now: DateTime(2026, 11, 23, 9), time: eight),
        DateTime(2026, 11, 23, 20),
      );
    });

    test('is tomorrow when the time is past or now', () {
      expect(
        nextReminder(now: DateTime(2026, 11, 23, 21), time: eight),
        DateTime(2026, 11, 24, 20),
      );
      expect(
        nextReminder(now: DateTime(2026, 11, 23, 20), time: eight),
        DateTime(2026, 11, 24, 20),
      );
    });

    test('crosses months and years by the calendar', () {
      expect(
        nextReminder(now: DateTime(2026, 12, 31, 22), time: eight),
        DateTime(2027, 1, 1, 20),
      );
    });

    test('is tomorrow when today is skipped', () {
      expect(
        nextReminder(
          now: DateTime(2026, 11, 23, 9),
          time: eight,
          skipped: DateTime(2026, 11, 23),
        ),
        DateTime(2026, 11, 24, 20),
      );
    });

    test('a skipped day that is gone does not matter', () {
      expect(
        nextReminder(
          now: DateTime(2026, 11, 23, 9),
          time: eight,
          skipped: DateTime(2026, 11, 22),
        ),
        DateTime(2026, 11, 23, 20),
      );
    });
  });

  group('skipping', () {
    final now = DateTime(2026, 11, 23, 15);

    test('skips today once an Entry was created today', () {
      expect(
        skippedDay(
          now: now,
          lastEntryCreated: DateTime(2026, 11, 23, 0, 5),
          skipIfWritten: true,
        ),
        DateTime(2026, 11, 23),
      );
    });

    test('skips nothing when it is off', () {
      expect(
        skippedDay(
          now: now,
          lastEntryCreated: DateTime(2026, 11, 23, 8),
          skipIfWritten: false,
        ),
        isNull,
      );
    });

    test('an Entry created yesterday, or none, skips nothing', () {
      expect(
        skippedDay(
          now: now,
          lastEntryCreated: DateTime(2026, 11, 22, 23, 59),
          skipIfWritten: true,
        ),
        isNull,
      );
      expect(
        skippedDay(now: now, lastEntryCreated: null, skipIfWritten: true),
        isNull,
      );
    });
  });

  group('the notifier', () {
    late FakeReminderPlatform platform;
    late DateTime now;

    ProviderContainer container({
      WritingReminder reminder = const WritingReminder(),
      DateTime? lastEntryCreated,
      LanguageChoice language = LanguageChoice.english,
      SharedPreferencesAsync? preferences,
    }) {
      final container = ProviderContainer(
        overrides: [
          if (preferences != null)
            preferencesProvider.overrideWithValue(preferences),
          reminderPlatformProvider.overrideWithValue(platform),
          clockProvider.overrideWithValue(() => now),
          savedSettingsProvider.overrideWithValue(
            SavedSettings(
              language: language,
              writingReminder: reminder,
              lastEntryCreated: lastEntryCreated,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() {
      platform = FakeReminderPlatform();
      now = DateTime(2026, 11, 23, 9);
    });

    test('turning it on asks, then schedules today at 20.00', () async {
      final c = container();
      final notifier = c.read(writingReminderProvider.notifier);

      expect(await notifier.turnOn(), isTrue);

      expect(platform.asked, 1);
      expect(c.read(writingReminderProvider).on, isTrue);
      expect(platform.scheduled?.first, DateTime(2026, 11, 23, 20));
      expect(platform.scheduled?.time, eight);
      expect(platform.scheduled?.skipped, isNull);
      expect(platform.scheduled?.text, 'What happened today?');
    });

    test('denied, it stays off and says where to allow it', () async {
      platform
        ..allowed = false
        ..grants = false;
      final c = container();

      expect(await c.read(writingReminderProvider.notifier).turnOn(), isFalse);

      final reminder = c.read(writingReminderProvider);
      expect(reminder.on, isFalse);
      expect(reminder.blocked, isTrue);
      expect(platform.scheduled, isNull);
    });

    test('a time already past today comes first tomorrow', () async {
      final c = container(reminder: const WritingReminder(on: true));
      await c
          .read(writingReminderProvider.notifier)
          .setTime(const TimeOfDay(hour: 8, minute: 30));
      expect(platform.scheduled?.first, DateTime(2026, 11, 24, 8, 30));
    });

    test('an Entry created today drops today when skipping', () async {
      final c = container(
        reminder: const WritingReminder(on: true, skipIfWritten: true),
      );
      final notifier = c.read(writingReminderProvider.notifier);
      await notifier.sync();
      expect(platform.scheduled?.first, DateTime(2026, 11, 23, 20));

      now = DateTime(2026, 11, 23, 15);
      await notifier.entryCreated();

      expect(platform.scheduled?.first, DateTime(2026, 11, 24, 20));
      expect(platform.scheduled?.skipped, DateTime(2026, 11, 23));
    });

    test('opening the app on a day already written keeps it skipped', () async {
      final c = container(
        reminder: const WritingReminder(on: true, skipIfWritten: true),
        lastEntryCreated: DateTime(2026, 11, 23, 7),
      );
      await c.read(writingReminderProvider.notifier).sync();
      expect(platform.scheduled?.first, DateTime(2026, 11, 24, 20));
    });

    test('an Entry a share saved meanwhile keeps today skipped', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final preferences = SharedPreferencesAsync();
      final c = container(
        reminder: const WritingReminder(on: true, skipIfWritten: true),
        preferences: preferences,
      );
      final notifier = c.read(writingReminderProvider.notifier);
      await notifier.sync();
      expect(platform.scheduled?.first, DateTime(2026, 11, 23, 20));

      // A share from another app runs in an engine of its own.
      await saveLastEntryCreated(preferences, DateTime(2026, 11, 23, 8));
      await notifier.sync();

      expect(platform.scheduled?.first, DateTime(2026, 11, 24, 20));
    });

    test('without skipping, an Entry changes nothing', () async {
      final c = container(reminder: const WritingReminder(on: true));
      final notifier = c.read(writingReminderProvider.notifier);
      await notifier.sync();
      await notifier.entryCreated();
      expect(platform.scheduled?.first, DateTime(2026, 11, 23, 20));
    });

    test('a language change reschedules it in that language', () async {
      final c = container(
        reminder: const WritingReminder(on: true),
        language: LanguageChoice.indonesian,
      );
      await c.read(writingReminderProvider.notifier).sync();
      expect(platform.scheduled?.text, 'Apa yang terjadi hari ini?');

      c.read(languageProvider.notifier).pick(LanguageChoice.english);
      await pumpEventQueue();

      expect(platform.scheduled?.text, 'What happened today?');
    });

    test('turning it off cancels it', () async {
      final c = container(reminder: const WritingReminder(on: true));
      final notifier = c.read(writingReminderProvider.notifier);
      await notifier.sync();
      await notifier.turnOff();
      expect(platform.scheduled, isNull);
      expect(c.read(writingReminderProvider).on, isFalse);
    });

    test('notifications turned off on the device show as blocked', () async {
      final c = container(reminder: const WritingReminder(on: true));
      platform.allowed = false;
      await c.read(writingReminderProvider.notifier).sync();
      expect(c.read(writingReminderProvider).blocked, isTrue);

      platform.allowed = true;
      await c.read(writingReminderProvider.notifier).sync();
      expect(c.read(writingReminderProvider).blocked, isFalse);
    });
  });

  group('the channel', () {
    late FakeReminderPlatform platform;

    ProviderContainer container({
      SavedReminderChannel channel = const SavedReminderChannel(),
    }) {
      final container = ProviderContainer(
        overrides: [
          reminderPlatformProvider.overrideWithValue(platform),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 29, 9)),
          savedSettingsProvider.overrideWithValue(
            SavedSettings(
              language: LanguageChoice.english,
              writingReminder: const WritingReminder(on: true),
              reminderChannel: channel,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() => platform = FakeReminderPlatform());

    test('IDs count up from the first', () {
      expect(nextChannelId('writing_reminder'), 'writing_reminder_2');
      expect(nextChannelId('writing_reminder_2'), 'writing_reminder_3');
      expect(nextChannelId('writing_reminder_9'), 'writing_reminder_10');
    });

    test('before the channel exists, a choice is kept and made with', () async {
      final c = container();
      final channel = c.read(reminderChannelProvider.notifier);

      await channel.setVibration(ReminderVibration.long);

      expect(platform.replaced, isEmpty);
      expect(c.read(reminderChannelProvider).vibration, ReminderVibration.long);

      await c.read(writingReminderProvider.notifier).sync();
      expect(platform.scheduled?.channelId, 'writing_reminder');
      expect(
        platform.channels['writing_reminder'],
        const ReminderChannel(vibration: ReminderVibration.long),
      );
    });

    test('a change makes a new channel with the rest copied', () async {
      const tone = ToneSound(uri: 'content://tones/7', title: 'Vega');
      platform.channels['writing_reminder'] = const ReminderChannel(
        sound: tone,
        vibration: ReminderVibration.off,
      );
      final c = container();
      final channel = c.read(reminderChannelProvider.notifier);
      await channel.refresh();

      await channel.setHighPriority(true);

      expect(platform.replaced.single, (
        'writing_reminder',
        'writing_reminder_2',
        const ReminderChannel(
          sound: tone,
          vibration: ReminderVibration.off,
          highPriority: true,
        ),
      ));
      expect(channel.id, 'writing_reminder_2');
      expect(platform.channels.keys, ['writing_reminder_2']);

      await channel.setSound(const SilentSound());
      expect(platform.replaced.last.$2, 'writing_reminder_3');
      expect(
        platform.channels['writing_reminder_3'],
        const ReminderChannel(
          sound: SilentSound(),
          vibration: ReminderVibration.off,
          highPriority: true,
        ),
      );
    });

    test('a choice the channel already has makes none', () async {
      platform.channels['writing_reminder'] = const ReminderChannel();
      final c = container();
      final channel = c.read(reminderChannelProvider.notifier);

      await channel.setVibration(ReminderVibration.deviceDefault);
      await channel.setSound(const DeviceDefaultSound());

      expect(platform.replaced, isEmpty);
      expect(channel.id, 'writing_reminder');
    });

    test('starts from the saved channel, and reads what Android has', () async {
      platform.channels['writing_reminder_4'] = const ReminderChannel(
        vibration: ReminderVibration.custom,
      );
      final c = container(
        channel: const SavedReminderChannel(id: 'writing_reminder_4'),
      );
      final channel = c.read(reminderChannelProvider.notifier);
      await channel.refresh();

      expect(
        c.read(reminderChannelProvider).vibration,
        ReminderVibration.custom,
      );

      // Changed in Android's settings while Kronoer was away.
      platform.channels['writing_reminder_4'] = const ReminderChannel(
        sound: SilentSound(),
      );
      await channel.refresh();
      expect(c.read(reminderChannelProvider).sound, const SilentSound());
    });
  });

  group('Settings', () {
    late InMemoryStore store;
    late FakeReminderPlatform platform;

    setUp(() {
      store = InMemoryStore();
      platform = FakeReminderPlatform();
    });
    tearDown(() => store.dispose());

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> openSettings(
      WidgetTester tester, {
      WritingReminder reminder = const WritingReminder(),
    }) async {
      tester.platformDispatcher.localesTestValue = [const Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inMemoryStoreProvider.overrideWithValue(store),
            hasStartedProvider.overrideWith(() => HasStartedNotifier(true)),
            reminderPlatformProvider.overrideWithValue(platform),
            savedSettingsProvider.overrideWithValue(
              SavedSettings(writingReminder: reminder),
            ),
          ],
          child: const KronoerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tapAndSettle(tester, _kIcon(KIcons.settings));
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tapAndSettle(tester, find.text('Notifications'));
      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
    }

    ListTile row(WidgetTester tester, String title) => tester.widget<ListTile>(
      find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
    );

    Switch switchOf(WidgetTester tester, String title) => tester.widget<Switch>(
      find.descendant(
        of: find.widgetWithText(ListTile, title),
        matching: find.byType(Switch),
      ),
    );

    testWidgets('has the reminder, its time, and skipping, off at first', (
      tester,
    ) async {
      await openSettings(tester);

      // The section, then its switch.
      expect(find.text('Writing reminder'), findsOneWidget);
      expect(find.text('Every day, to start writing'), findsOneWidget);
      expect(
        find.text('8:00 PM · may arrive a few minutes late'),
        findsOneWidget,
      );
      expect(
        find.text('Not shown on days you already wrote an Entry'),
        findsOneWidget,
      );
      expect(switchOf(tester, 'Show').value, isFalse);
      expect(row(tester, 'Time').enabled, isFalse);
      expect(row(tester, 'Skip if I already wrote').enabled, isFalse);
      expect(switchOf(tester, 'Skip if I already wrote').value, isFalse);
    });

    testWidgets('turning it on enables the time and skipping', (tester) async {
      await openSettings(tester);

      await tapAndSettle(tester, find.text('Show'));

      expect(platform.asked, 1);
      expect(switchOf(tester, 'Show').value, isTrue);
      expect(row(tester, 'Time').enabled, isTrue);
      expect(row(tester, 'Skip if I already wrote').enabled, isTrue);
      expect(platform.scheduled, isNotNull);

      await tapAndSettle(tester, find.text('Skip if I already wrote'));
      expect(switchOf(tester, 'Skip if I already wrote').value, isTrue);
    });

    testWidgets('denied, the switch goes back off and points to the device', (
      tester,
    ) async {
      platform
        ..allowed = false
        ..grants = false;
      await openSettings(tester);

      await tapAndSettle(
        tester,
        find.descendant(
          of: find.widgetWithText(ListTile, 'Show'),
          matching: find.byType(Switch),
        ),
      );

      expect(switchOf(tester, 'Show').value, isFalse);
      expect(
        find.text('Allow Kronoer notifications in the device settings'),
        findsOneWidget,
      );
      expect(row(tester, 'Time').enabled, isFalse);

      await tapAndSettle(tester, find.text('Open settings'));
      expect(platform.settingsOpened, 1);
    });

    testWidgets('the time opens a picker, and the picked time shows', (
      tester,
    ) async {
      await openSettings(tester, reminder: const WritingReminder(on: true));

      await tapAndSettle(tester, find.text('Time'));
      expect(find.text('Reminder time'), findsOneWidget);

      // Typed rather than dialed.
      await tapAndSettle(tester, find.byIcon(Icons.keyboard_outlined));
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '9');
      await tester.enterText(fields.at(1), '30');
      await tapAndSettle(tester, find.text('OK'));

      expect(
        find.text('9:30 PM · may arrive a few minutes late'),
        findsOneWidget,
      );
      expect(platform.scheduled?.time, const TimeOfDay(hour: 21, minute: 30));
    });

    group('sound, vibration, and priority', () {
      testWidgets('show the device defaults, off while the reminder is', (
        tester,
      ) async {
        await openSettings(tester);

        expect(find.text('Device default'), findsOneWidget);
        expect(find.text('Default'), findsOneWidget);
        expect(find.text('Shows at the top of the screen'), findsOneWidget);
        expect(row(tester, 'Sound').enabled, isFalse);
        expect(row(tester, 'Vibration').enabled, isFalse);
        expect(row(tester, 'High priority').enabled, isFalse);
        expect(switchOf(tester, 'High priority').value, isFalse);
      });

      testWidgets('show what the channel has, a pattern from Android as On', (
        tester,
      ) async {
        platform.channels[writingReminderChannelId] = const ReminderChannel(
          sound: ToneSound(uri: 'content://tones/3', title: 'Elara'),
          vibration: ReminderVibration.custom,
          highPriority: true,
        );
        await openSettings(tester, reminder: const WritingReminder(on: true));

        expect(find.text('Elara'), findsOneWidget);
        expect(find.text('On'), findsOneWidget);
        expect(switchOf(tester, 'High priority').value, isTrue);
      });

      testWidgets('a vibration picked makes a new channel', (tester) async {
        platform.channels[writingReminderChannelId] = const ReminderChannel();
        await openSettings(tester, reminder: const WritingReminder(on: true));

        await tapAndSettle(tester, find.text('Vibration'));
        expect(find.byType(ReminderVibrationScreen), findsOneWidget);
        expect(find.text("The device's pattern"), findsOneWidget);
        expect(find.text('Off'), findsOneWidget);

        await tapAndSettle(tester, find.text('Short'));
        expect(platform.replaced.single.$2, 'writing_reminder_2');
        expect(platform.replaced.single.$3.vibration, ReminderVibration.short);

        await tapAndSettle(tester, find.byType(BackButton));
        expect(find.text('Short'), findsOneWidget);
      });

      testWidgets('High priority switches the channel', (tester) async {
        platform.channels[writingReminderChannelId] = const ReminderChannel();
        await openSettings(tester, reminder: const WritingReminder(on: true));

        await tapAndSettle(tester, find.text('High priority'));

        expect(switchOf(tester, 'High priority').value, isTrue);
        expect(platform.replaced.single.$3.highPriority, isTrue);
      });

      testWidgets('the sound picker plays each pick and keeps the last', (
        tester,
      ) async {
        const vega = ToneSound(uri: 'content://tones/7', title: 'Vega');
        platform
          ..channels[writingReminderChannelId] = const ReminderChannel()
          ..sounds = const NotificationSounds(
            defaultTitle: 'Argon',
            tones: [
              ToneSound(uri: 'content://tones/1', title: 'Argon'),
              vega,
            ],
          );
        await openSettings(tester, reminder: const WritingReminder(on: true));

        await tapAndSettle(tester, find.text('Sound'));
        expect(find.byType(ReminderSoundScreen), findsOneWidget);
        expect(find.text('Device default'), findsOneWidget);
        expect(find.text('Silent'), findsOneWidget);
        // Under the device default, and as a sound of its own.
        expect(find.text('Argon'), findsNWidgets(2));

        await tapAndSettle(tester, find.text('Silent'));
        await tapAndSettle(tester, find.text('Vega'));
        expect(platform.played, [const SilentSound(), vega]);
        expect(platform.replaced, isEmpty);

        await tapAndSettle(tester, find.byType(BackButton));
        expect(platform.stopped, greaterThan(0));
        expect(platform.replaced.single.$3.sound, vega);
        expect(find.text('Vega'), findsOneWidget);
      });
    });
  });
}
