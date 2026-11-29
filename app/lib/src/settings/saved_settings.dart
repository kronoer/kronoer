import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kronoer/src/lock/app_lock.dart';
import 'package:kronoer/src/reminder/reminder_channel.dart';
import 'package:kronoer/src/reminder/writing_reminder.dart';
import 'package:kronoer/src/settings/settings.dart';
import 'package:kronoer/src/update/update_check.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where each setting is saved.
abstract final class _Keys {
  static const themeMode = 'theme_mode';
  static const language = 'language';
  static const hasStarted = 'has_started';
  static const reminderOn = 'writing_reminder';

  /// Minutes after midnight.
  static const reminderTime = 'writing_reminder_time';
  static const reminderSkip = 'writing_reminder_skip';

  /// The Writing reminder's channel, and what it is made with.
  static const reminderChannel = 'writing_reminder_channel';

  /// `default`, `silent`, or a sound's URI.
  static const reminderSound = 'writing_reminder_sound';
  static const reminderSoundTitle = 'writing_reminder_sound_title';
  static const reminderVibration = 'writing_reminder_vibration';
  static const reminderHighPriority = 'writing_reminder_high_priority';

  /// Milliseconds since the epoch.
  static const lastEntryCreated = 'last_entry_created';
  static const appLock = 'app_lock';
  static const lockAgain = 'lock_again';
  static const appLockSuggested = 'app_lock_suggested';
  static const linkPreviews = 'link_previews';

  /// Milliseconds since the epoch.
  static const lastExport = 'last_export';

  /// Milliseconds since the epoch.
  static const exportReminderLater = 'export_reminder_later';

  /// Kronoer Preview's check for a new version.
  static const updateCheck = 'update_check';

  /// Milliseconds since the epoch.
  static const updateChecked = 'update_checked';

  /// Versions such as `0.2.0`.
  static const updateFound = 'update_found';
  static const updateLater = 'update_later';
}

/// The settings saved on the device, read once before the first frame so the
/// app starts in the chosen theme and language.
///
/// They live in `shared_preferences`, not in the core's database: they are
/// not secret, and the storage error screen, shown when the database does not
/// open, follows them too.
@immutable
class SavedSettings {
  const SavedSettings({
    this.themeMode = ThemeMode.system,
    this.language = LanguageChoice.device,
    this.hasStarted,
    this.writingReminder = const WritingReminder(),
    this.reminderChannel = const SavedReminderChannel(),
    this.lastEntryCreated,
    this.appLock = const AppLockSettings(),
    this.linkPreviews = true,
    this.lastExport,
    this.exportReminderLater,
    this.updateCheck = const UpdateCheck(),
  });

  final ThemeMode themeMode;
  final LanguageChoice language;

  /// Whether the user has started; null when it was never saved, as on
  /// installs from before it was.
  final bool? hasStarted;

  final WritingReminder writingReminder;

  /// The Writing reminder's channel. These settings belong to this device,
  /// like Theme and Language.
  final SavedReminderChannel reminderChannel;

  /// When this device last created an Entry, for the Writing reminder's
  /// "Skip if I already wrote".
  final DateTime? lastEntryCreated;

  final AppLockSettings appLock;

  /// Whether the editor takes a Link card for an Entry's first link.
  final bool linkPreviews;

  /// When an Export from this device last finished, as it started.
  final DateTime? lastExport;

  /// When "Later" last hid the reminder to export on the Book list.
  final DateTime? exportReminderLater;

  /// Kronoer Preview's check for a new version.
  final UpdateCheck updateCheck;

  /// Reads every setting. A missing, unknown, or unreadable value is the
  /// default.
  static Future<SavedSettings> load(SharedPreferencesAsync preferences) async {
    Future<T?> read<T>(Future<T?> Function() get) async {
      try {
        return await get();
      } on Object catch (error) {
        debugPrint('A saved setting could not be read: $error');
        return null;
      }
    }

    final themeMode = await read(() => preferences.getString(_Keys.themeMode));
    final language = await read(() => preferences.getString(_Keys.language));
    final minutes = await read(() => preferences.getInt(_Keys.reminderTime));
    final created = await read(
      () => preferences.getInt(_Keys.lastEntryCreated),
    );
    final lockAgain = await read(() => preferences.getString(_Keys.lockAgain));
    final sound = await read(() => preferences.getString(_Keys.reminderSound));
    final soundTitle = await read(
      () => preferences.getString(_Keys.reminderSoundTitle),
    );
    final vibration = await read(
      () => preferences.getString(_Keys.reminderVibration),
    );
    final exported = await read(() => preferences.getInt(_Keys.lastExport));
    final later = await read(
      () => preferences.getInt(_Keys.exportReminderLater),
    );
    final updateChecked = await read(
      () => preferences.getInt(_Keys.updateChecked),
    );
    final updateFound = await read(
      () => preferences.getString(_Keys.updateFound),
    );
    final updateLater = await read(
      () => preferences.getString(_Keys.updateLater),
    );
    return SavedSettings(
      themeMode: ThemeMode.values.asNameMap()[themeMode] ?? ThemeMode.system,
      language:
          LanguageChoice.values.asNameMap()[language] ?? LanguageChoice.device,
      hasStarted: await read(() => preferences.getBool(_Keys.hasStarted)),
      writingReminder: WritingReminder(
        on: await read(() => preferences.getBool(_Keys.reminderOn)) ?? false,
        time: minutes != null && minutes >= 0 && minutes < 24 * 60
            ? TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60)
            : defaultReminderTime,
        skipIfWritten:
            await read(() => preferences.getBool(_Keys.reminderSkip)) ?? false,
      ),
      reminderChannel: SavedReminderChannel(
        id:
            await read(() => preferences.getString(_Keys.reminderChannel)) ??
            writingReminderChannelId,
        choices: ReminderChannel(
          sound: switch (sound) {
            'silent' => const SilentSound(),
            final String uri when uri != 'default' => ToneSound(
              uri: uri,
              title: soundTitle ?? '',
            ),
            _ => const DeviceDefaultSound(),
          },
          vibration:
              ReminderVibration.values.asNameMap()[vibration] ??
              ReminderVibration.deviceDefault,
          highPriority:
              await read(
                () => preferences.getBool(_Keys.reminderHighPriority),
              ) ??
              false,
        ),
      ),
      lastEntryCreated: created == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(created),
      appLock: AppLockSettings(
        on: await read(() => preferences.getBool(_Keys.appLock)) ?? false,
        lockAgain:
            LockAgain.values.asNameMap()[lockAgain] ?? LockAgain.oneMinute,
        suggested:
            await read(() => preferences.getBool(_Keys.appLockSuggested)) ??
            false,
      ),
      linkPreviews:
          await read(() => preferences.getBool(_Keys.linkPreviews)) ?? true,
      lastExport: exported == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(exported),
      exportReminderLater: later == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(later),
      updateCheck: UpdateCheck(
        on: await read(() => preferences.getBool(_Keys.updateCheck)) ?? true,
        checked: updateChecked == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(updateChecked),
        found: updateFound == null ? null : Version.tryParse(updateFound),
        later: updateLater == null ? null : Version.tryParse(updateLater),
      ),
    );
  }

  /// The providers that start from these settings and save changes to
  /// [preferences].
  List<Override> overrides(SharedPreferencesAsync preferences) => [
    preferencesProvider.overrideWithValue(preferences),
    savedSettingsProvider.overrideWithValue(this),
  ];
}

/// Where settings are saved; null saves nothing, as in tests and the gallery.
final preferencesProvider = Provider<SharedPreferencesAsync?>((ref) => null);

/// The settings as saved when the app started.
final savedSettingsProvider = Provider<SavedSettings>(
  (ref) => const SavedSettings(),
);

/// Saves in the background. A failed save only means the choice is not
/// remembered next time, so it is logged, not shown.
void savePreference(
  Ref ref,
  Future<void> Function(SharedPreferencesAsync preferences) write,
) {
  final preferences = ref.read(preferencesProvider);
  if (preferences == null) return;
  unawaited(
    write(preferences).catchError((Object error) {
      debugPrint('A setting could not be saved: $error');
    }),
  );
}

Future<void> saveThemeMode(
  SharedPreferencesAsync preferences,
  ThemeMode mode,
) => preferences.setString(_Keys.themeMode, mode.name);

Future<void> saveLanguage(
  SharedPreferencesAsync preferences,
  LanguageChoice choice,
) => preferences.setString(_Keys.language, choice.name);

Future<void> saveHasStarted(SharedPreferencesAsync preferences) =>
    preferences.setBool(_Keys.hasStarted, true);

/// Whether the user has gone past Welcome, as saved now: a share from
/// another app runs beside the app's own screens and may have finished
/// Welcome there. Null when it is not saved or cannot be read.
Future<bool?> readHasStarted(SharedPreferencesAsync preferences) async {
  try {
    return await preferences.getBool(_Keys.hasStarted);
  } on Object catch (error) {
    debugPrint('A saved setting could not be read: $error');
    return null;
  }
}

/// When the last Entry was created, as saved now: a share from another app
/// may have created one beside the app's own screens. Null when it is not
/// saved or cannot be read.
Future<DateTime?> readLastEntryCreated(
  SharedPreferencesAsync preferences,
) async {
  try {
    final created = await preferences.getInt(_Keys.lastEntryCreated);
    return created == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(created);
  } on Object catch (error) {
    debugPrint('A saved setting could not be read: $error');
    return null;
  }
}

Future<void> saveWritingReminder(
  SharedPreferencesAsync preferences,
  WritingReminder reminder,
) async {
  await preferences.setBool(_Keys.reminderOn, reminder.on);
  await preferences.setInt(
    _Keys.reminderTime,
    reminder.time.hour * 60 + reminder.time.minute,
  );
  await preferences.setBool(_Keys.reminderSkip, reminder.skipIfWritten);
}

Future<void> saveReminderChannel(
  SharedPreferencesAsync preferences,
  SavedReminderChannel channel,
) async {
  final choices = channel.choices;
  await preferences.setString(_Keys.reminderChannel, channel.id);
  await preferences.setString(_Keys.reminderSound, switch (choices.sound) {
    DeviceDefaultSound() => 'default',
    SilentSound() => 'silent',
    ToneSound(:final uri) => uri,
  });
  if (choices.sound case ToneSound(:final title)) {
    await preferences.setString(_Keys.reminderSoundTitle, title);
  }
  await preferences.setString(_Keys.reminderVibration, choices.vibration.name);
  await preferences.setBool(_Keys.reminderHighPriority, choices.highPriority);
}

Future<void> saveLastEntryCreated(
  SharedPreferencesAsync preferences,
  DateTime at,
) => preferences.setInt(_Keys.lastEntryCreated, at.millisecondsSinceEpoch);

Future<void> saveAppLock(
  SharedPreferencesAsync preferences,
  AppLockSettings settings,
) async {
  await preferences.setBool(_Keys.appLock, settings.on);
  await preferences.setString(_Keys.lockAgain, settings.lockAgain.name);
  await preferences.setBool(_Keys.appLockSuggested, settings.suggested);
}

Future<void> saveLinkPreviews(SharedPreferencesAsync preferences, bool on) =>
    preferences.setBool(_Keys.linkPreviews, on);

Future<void> saveLastExport(SharedPreferencesAsync preferences, DateTime at) =>
    preferences.setInt(_Keys.lastExport, at.millisecondsSinceEpoch);

Future<void> saveExportReminderLater(
  SharedPreferencesAsync preferences,
  DateTime at,
) => preferences.setInt(_Keys.exportReminderLater, at.millisecondsSinceEpoch);

Future<void> saveUpdateCheck(
  SharedPreferencesAsync preferences,
  UpdateCheck check,
) async {
  await preferences.setBool(_Keys.updateCheck, check.on);
  if (check.checked case final checked?) {
    await preferences.setInt(
      _Keys.updateChecked,
      checked.millisecondsSinceEpoch,
    );
  }
  if (check.found case final found?) {
    await preferences.setString(_Keys.updateFound, '$found');
  }
  if (check.later case final later?) {
    await preferences.setString(_Keys.updateLater, '$later');
  }
}

/// Whether the user has started, at launch: as saved, or on an install from
/// before it was saved, whether any Book exists, which is then saved.
Future<bool> hasStartedAtLaunch(
  SharedPreferencesAsync preferences,
  SavedSettings saved, {
  required bool hasBooks,
}) async {
  if (saved.hasStarted case final started?) return started;
  if (!hasBooks) return false;
  try {
    await saveHasStarted(preferences);
  } on Object catch (error) {
    debugPrint('A setting could not be saved: $error');
  }
  return true;
}
