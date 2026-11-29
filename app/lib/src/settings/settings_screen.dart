import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/export/export.dart';
import 'package:kronoer/src/home/home_shell.dart';
import 'package:kronoer/src/lock/app_lock.dart';
import 'package:kronoer/src/lock/app_lock_platform.dart';
import 'package:kronoer/src/reminder/reminder_channel.dart';
import 'package:kronoer/src/reminder/reminder_platform.dart';
import 'package:kronoer/src/reminder/writing_reminder.dart';
import 'package:kronoer/src/router.dart';
import 'package:kronoer/src/settings/settings.dart';
import 'package:kronoer/src/settings/storage_card.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/theme/tokens.dart';
import 'package:kronoer/src/trash/trash.dart';
import 'package:kronoer/src/trash/trash_providers.dart';
import 'package:kronoer/src/ui/device_settings_box.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:kronoer/src/ui/setting_row.dart';
import 'package:material_ui/material_ui.dart';

String themeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.system => l10n.themeSystem,
  ThemeMode.light => l10n.themeLight,
  ThemeMode.dark => l10n.themeDark,
};

/// Each language under its own name, so anyone can find theirs.
String languageLabel(AppLocalizations l10n, LanguageChoice choice) =>
    switch (choice) {
      LanguageChoice.device => l10n.languageDevice,
      LanguageChoice.indonesian => 'Bahasa Indonesia',
      LanguageChoice.english => 'English',
    };

/// A language's name in the app's current language, for under its own name;
/// null when the two are the same.
String? _translatedLanguageName(AppLocalizations l10n, LanguageChoice choice) {
  final translated = switch (choice) {
    LanguageChoice.device => null,
    LanguageChoice.indonesian => l10n.languageNameIndonesian,
    LanguageChoice.english => l10n.languageNameEnglish,
  };
  return translated == languageLabel(l10n, choice) ? null : translated;
}

/// The device's language, the one "Follow device" follows.
LanguageChoice deviceLanguageChoice() => deviceLanguage().languageCode == 'id'
    ? LanguageChoice.indonesian
    : LanguageChoice.english;

/// The language choice as the Settings tab shows it: "Follow device" with
/// the language it follows, or the language picked.
String languageSummary(AppLocalizations l10n, LanguageChoice choice) =>
    choice == LanguageChoice.device
    ? '${l10n.languageDevice} · '
          '${languageLabel(l10n, deviceLanguageChoice())}'
    : languageLabel(l10n, choice);

/// The Settings tab: one row for each category, each opening its own page.
/// A category with one choice, like Theme, shows that choice under its name;
/// one with several settings names what is inside.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      // A tab: no back button, so the title starts where the Book list's
      // wordmark does.
      appBar: AppBar(titleSpacing: 20, title: Text(l10n.settings)),
      body: ScrollToTopOnReselect(
        child: ListView(
          primary: true,
          padding: const EdgeInsets.only(top: Space.s, bottom: Space.xl),
          children: [
            SettingRow(
              icon: KIcons.keyRound,
              title: l10n.settingsSecurity,
              subtitle: l10n.settingsSecurityHint,
              onTap: () => context.go(Routes.security),
            ),
            SettingRow(
              icon: KIcons.swatchBook,
              title: l10n.theme,
              subtitle: themeLabel(l10n, ref.watch(themeModeProvider)),
              onTap: () => context.go(Routes.theme),
            ),
            SettingRow(
              icon: KIcons.globe,
              title: l10n.language,
              subtitle: languageSummary(l10n, ref.watch(languageProvider)),
              onTap: () => context.go(Routes.language),
            ),
            SettingRow(
              icon: KIcons.volume,
              title: l10n.settingsNotifications,
              subtitle: l10n.settingsNotificationsHint,
              onTap: () => context.go(Routes.notifications),
            ),
            SettingRow(
              icon: KIcons.chartPie,
              title: l10n.settingsData,
              subtitle: l10n.settingsDataHint,
              onTap: () => context.go(Routes.data),
            ),
            SettingRow(
              icon: KIcons.info,
              title: l10n.settingsAbout,
              subtitle: l10n.aboutHint,
              onTap: () => context.go(Routes.about),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Settings category's page: its rows under its name, back to Settings.
class _CategoryPage extends StatelessWidget {
  const _CategoryPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(titleSpacing: 0, title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.only(top: Space.s, bottom: Space.xl),
      children: children,
    ),
  );
}

/// Security: App lock and Lock again.
class SecuritySettingsScreen extends StatelessWidget {
  const SecuritySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => _CategoryPage(
    title: AppLocalizations.of(context).settingsSecurity,
    children: const [_AppLockRows(), _LinkPreviewsRow()],
  );
}

/// Link previews: whether the editor takes a Link card for an Entry's first
/// link. Off, nothing is fetched; the cards Entries have stay.
class _LinkPreviewsRow extends ConsumerWidget {
  const _LinkPreviewsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final on = ref.watch(linkPreviewsProvider);
    void toggle() => ref.read(linkPreviewsProvider.notifier).set(!on);

    return SettingRow(
      icon: KIcons.link,
      title: l10n.linkPreviews,
      subtitle: l10n.linkPreviewsHint,
      trailing: Switch(value: on, onChanged: (_) => toggle()),
      onTap: toggle,
    );
  }
}

/// Notifications: a section for each kind of notification. Today there is
/// one, the Writing reminder.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return _CategoryPage(
      title: l10n.settingsNotifications,
      children: [
        _SectionHeader(l10n.writingReminder),
        const _WritingReminderRows(),
      ],
    );
  }
}

/// Data: Export, Import, and the Trash, each a page under this one.
class DataSettingsScreen extends ConsumerWidget {
  const DataSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trashCount = ref.watch(trashProvider).value?.length;
    final trashDays = ref.watch(trashDaysProvider).value ?? defaultTrashDays;

    return _CategoryPage(
      title: l10n.settingsData,
      children: [
        const StorageCard(),
        const _ExportRow(),
        SettingRow(
          icon: KIcons.inboxArrowDown,
          title: l10n.import,
          subtitle: l10n.importHint,
          onTap: () => context.go(Routes.import),
        ),
        SettingRow(
          icon: KIcons.binClock,
          title: l10n.trash,
          subtitle: trashCount == null
              ? null
              : l10n.trashSummary(trashCount, trashDays),
          onTap: () => context.go(Routes.trash),
        ),
      ],
    );
  }
}

/// Export's row: disabled while there is no Entry to export, else saying
/// when the last Export from this device was.
class _ExportRow extends ConsumerWidget {
  const _ExportRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final none = ref.watch(exportableEntryCountProvider) == 0;
    final last = ref.watch(lastExportProvider);
    final now = ref.watch(clockProvider)();
    final locale = Localizations.localeOf(context).toString();

    return SettingRow(
      icon: KIcons.inboxArrowUp,
      title: l10n.export,
      subtitle: none
          ? l10n.exportNoEntries
          : last == null
          ? l10n.exportHint
          : isSameLocalDay(last, now)
          ? l10n.exportLastToday
          : l10n.exportLast(DateFormat.yMMMd(locale).format(last.toLocal())),
      onTap: none ? null : () => context.go(Routes.export),
    );
  }
}

/// What "Lock again" says under its row.
String lockAgainHint(AppLocalizations l10n, LockAgain lockAgain) =>
    switch (lockAgain) {
      LockAgain.immediately => l10n.lockAgainImmediatelyHint,
      _ => l10n.lockAgainHint(lockAgain.after.inMinutes),
    };

/// App lock's switch and "Lock again", which is enabled only while App lock
/// is on. Without a screen lock on the device, the switch cannot turn on,
/// and a box says where to set one.
class _AppLockRows extends ConsumerWidget {
  const _AppLockRows();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = ref.watch(appLockProvider);
    final notifier = ref.read(appLockProvider.notifier);
    final canToggle = lock.on || lock.screenLockSet;

    void toggle() => unawaited(
      lock.on
          ? notifier.turnOff(title: l10n.turnOffAppLockPrompt)
          : notifier.turnOn(title: l10n.turnOnAppLockPrompt),
    );

    return Column(
      children: [
        SettingRow(
          icon: KIcons.lock,
          title: l10n.appLock,
          subtitle: l10n.appLockHint,
          trailing: Switch(
            value: lock.on,
            onChanged: canToggle ? (_) => toggle() : null,
          ),
          onTap: canToggle ? toggle : null,
        ),
        if (lock.blocksScreenshots)
          Padding(
            // Lined up with the row titles, as a second hint.
            padding: const EdgeInsetsDirectional.fromSTEB(
              64,
              0,
              Space.xl,
              Space.s,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.appLockScreenshots,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        if (!canToggle)
          DeviceSettingsBox(
            message: l10n.appLockNoScreenLock,
            onOpen: () {
              notifier.expectOwnTrip();
              unawaited(
                ref.read(appLockPlatformProvider).openSecuritySettings(),
              );
            },
          ),
        SettingRow(
          title: l10n.lockAgain,
          subtitle: lockAgainHint(l10n, lock.lockAgain),
          onTap: lock.on ? () => context.go(Routes.lockAgain) : null,
        ),
      ],
    );
  }
}

/// What the Sound row shows: the sound's name, or how it is set.
String soundLabel(AppLocalizations l10n, ReminderSound sound) =>
    switch (sound) {
      DeviceDefaultSound() => l10n.soundDeviceDefault,
      SilentSound() => l10n.soundSilent,
      ToneSound(:final title) => title,
    };

/// What the Vibration row shows: the choice, or "On" for a pattern set in
/// Android's settings.
String vibrationLabel(AppLocalizations l10n, ReminderVibration vibration) =>
    switch (vibration) {
      ReminderVibration.deviceDefault => l10n.vibrationDefault,
      ReminderVibration.short => l10n.vibrationShort,
      ReminderVibration.long => l10n.vibrationLong,
      ReminderVibration.off => l10n.vibrationOff,
      ReminderVibration.custom => l10n.vibrationOn,
    };

/// The Writing reminder's section: Show, its time, "Skip if I already
/// wrote", its sound, its vibration, and High priority. All but Show are
/// enabled only while the reminder is on. The last three show what the
/// notification channel has now, also when it was changed in Android.
class _WritingReminderRows extends ConsumerWidget {
  const _WritingReminderRows();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reminder = ref.watch(writingReminderProvider);
    final notifier = ref.read(writingReminderProvider.notifier);
    final channel = ref.watch(reminderChannelProvider);
    final on = reminder.on;

    void toggle(bool value) =>
        unawaited(value ? notifier.turnOn() : notifier.turnOff());
    void toggleSkip(bool value) => unawaited(notifier.setSkipIfWritten(value));
    void toggleHigh(bool value) => unawaited(
      ref.read(reminderChannelProvider.notifier).setHighPriority(value),
    );

    Future<void> pickTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: reminder.time,
        helpText: l10n.reminderTimeTitle,
      );
      if (picked != null) await notifier.setTime(picked);
    }

    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      reminder.time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return Column(
      children: [
        SettingRow(
          icon: KIcons.alarmClock,
          title: l10n.reminderShow,
          subtitle: l10n.reminderShowHint,
          trailing: Switch(value: on, onChanged: toggle),
          onTap: () => toggle(!on),
        ),
        if (reminder.blocked)
          DeviceSettingsBox(
            message: l10n.notificationsBlocked,
            onOpen: () {
              ref.read(appLockProvider.notifier).expectOwnTrip();
              unawaited(
                ref.read(reminderPlatformProvider).openNotificationSettings(),
              );
            },
          ),
        SettingRow(
          title: l10n.reminderTime,
          subtitle: l10n.reminderTimeHint(time),
          onTap: on ? pickTime : null,
        ),
        SettingRow(
          title: l10n.skipIfWritten,
          subtitle: l10n.skipIfWrittenHint,
          trailing: Switch(
            value: reminder.skipIfWritten,
            onChanged: on ? toggleSkip : null,
          ),
          onTap: on ? () => toggleSkip(!reminder.skipIfWritten) : null,
        ),
        SettingRow(
          title: l10n.reminderSound,
          subtitle: soundLabel(l10n, channel.sound),
          onTap: on ? () => context.go(Routes.reminderSound) : null,
        ),
        SettingRow(
          title: l10n.reminderVibration,
          subtitle: vibrationLabel(l10n, channel.vibration),
          onTap: on ? () => context.go(Routes.reminderVibration) : null,
        ),
        SettingRow(
          title: l10n.reminderHighPriority,
          subtitle: l10n.reminderHighPriorityHint,
          trailing: Switch(
            value: channel.highPriority,
            onChanged: on ? toggleHigh : null,
          ),
          onTap: on ? () => toggleHigh(!channel.highPriority) : null,
        ),
      ],
    );
  }
}

/// The header of a section on a category's page, lined up with the row
/// titles.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        64,
        Space.s,
        Space.xl,
        Space.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

/// A full page of radio rows: a choice applies on tap and the page stays
/// open, showing it; back returns to the page it came from.
class _ChoicePage<T> extends StatelessWidget {
  const _ChoicePage({
    required this.title,
    required this.value,
    required this.options,
    required this.onPick,
    this.note,
  });

  final String title;

  /// A line above the options, saying what the choice does.
  final String? note;
  final T value;

  /// Each option with its label and an optional hint under it.
  final List<(T, String, String?)> options;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(title)),
      body: RadioGroup<T>(
        groupValue: value,
        onChanged: (picked) {
          if (picked != null) onPick(picked);
        },
        child: ListView(
          // A padding given drops the bottom inset ListView adds itself,
          // so a long list (Sound) would end under the navigation bar.
          padding: EdgeInsets.only(
            top: Space.s,
            bottom: Space.s + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (note case final note?)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xl,
                  Space.s,
                  Space.xl,
                  Space.s,
                ),
                child: Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final (option, label, hint) in options)
              // Like RadioListTile, but the radio lines up with the label
              // rather than with the label and its hint, as in every
              // Settings row.
              MergeSemantics(
                child: ListTile(
                  onTap: () => onPick(option),
                  minTileHeight: 64,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Space.l,
                  ),
                  titleTextStyle: theme.textTheme.bodyLarge,
                  title: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TitleLine(
                        style: theme.textTheme.bodyLarge!,
                        child: Radio<T>(
                          value: option,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: Space.l),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label),
                            if (hint != null)
                              Text(
                                hint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ThemeScreen extends ConsumerWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return _ChoicePage<ThemeMode>(
      title: l10n.theme,
      value: ref.watch(themeModeProvider),
      options: [
        for (final mode in [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
          (mode, themeLabel(l10n, mode), null),
      ],
      onPick: ref.read(themeModeProvider.notifier).pick,
    );
  }
}

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final deviceChoice = deviceLanguageChoice();

    return _ChoicePage<LanguageChoice>(
      title: l10n.language,
      value: ref.watch(languageProvider),
      options: [
        for (final choice in LanguageChoice.values)
          (
            choice,
            languageLabel(l10n, choice),
            choice == LanguageChoice.device
                ? languageLabel(l10n, deviceChoice)
                : _translatedLanguageName(l10n, choice),
          ),
      ],
      onPick: ref.read(languageProvider.notifier).pick,
    );
  }
}

/// The Writing reminder's vibration. A pattern set in Android's settings
/// selects none of the options.
class ReminderVibrationScreen extends ConsumerWidget {
  const ReminderVibrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return _ChoicePage<ReminderVibration>(
      title: l10n.reminderVibration,
      value: ref.watch(reminderChannelProvider.select((c) => c.vibration)),
      options: [
        (
          ReminderVibration.deviceDefault,
          l10n.vibrationDefault,
          l10n.vibrationDefaultHint,
        ),
        (ReminderVibration.short, l10n.vibrationShort, null),
        (ReminderVibration.long, l10n.vibrationLong, null),
        (ReminderVibration.off, l10n.vibrationOff, null),
      ],
      onPick: ref.read(reminderChannelProvider.notifier).setVibration,
    );
  }
}

/// The Writing reminder's sound: the device default with its name, Silent,
/// then every notification sound on the device. A pick plays once; it is
/// kept when the page closes, so trying several makes one new channel, not
/// one for each.
class ReminderSoundScreen extends ConsumerStatefulWidget {
  const ReminderSoundScreen({super.key});

  @override
  ConsumerState<ReminderSoundScreen> createState() =>
      _ReminderSoundScreenState();
}

class _ReminderSoundScreenState extends ConsumerState<ReminderSoundScreen> {
  // Read now: the pick is kept after the page is gone.
  late final ReminderChannelNotifier _channel;
  late final ReminderPlatform _platform;
  ReminderSound? _picked;

  @override
  void initState() {
    super.initState();
    _channel = ref.read(reminderChannelProvider.notifier);
    _platform = ref.read(reminderPlatformProvider);
  }

  @override
  void dispose() {
    unawaited(_platform.stopSound());
    // After this frame: providers may not change while the tree builds.
    if (_picked case final picked?) {
      unawaited(Future(() => _channel.setSound(picked)));
    }
    super.dispose();
  }

  void _pick(ReminderSound sound) {
    setState(() => _picked = sound);
    unawaited(_platform.playSound(sound));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sounds = ref.watch(notificationSoundsProvider).value;

    return _ChoicePage<ReminderSound>(
      title: l10n.reminderSound,
      value: _picked ?? ref.watch(reminderChannelProvider).sound,
      options: [
        (
          const DeviceDefaultSound(),
          l10n.soundDeviceDefault,
          sounds?.defaultTitle,
        ),
        (const SilentSound(), l10n.soundSilent, null),
        for (final tone in sounds?.tones ?? const <ToneSound>[])
          (tone, tone.title, null),
      ],
      onPick: _pick,
    );
  }
}

/// "Lock again": how long Kronoer may be in the background before App lock
/// asks again.
class LockAgainScreen extends ConsumerWidget {
  const LockAgainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return _ChoicePage<LockAgain>(
      title: l10n.lockAgain,
      note: l10n.lockAgainNote,
      value: ref.watch(appLockProvider.select((lock) => lock.lockAgain)),
      options: [
        for (final option in LockAgain.values)
          option == LockAgain.immediately
              ? (
                  option,
                  l10n.lockAgainImmediately,
                  l10n.lockAgainImmediatelyHint,
                )
              : (option, l10n.lockAgainAfter(option.after.inMinutes), null),
      ],
      onPick: ref.read(appLockProvider.notifier).setLockAgain,
    );
  }
}
