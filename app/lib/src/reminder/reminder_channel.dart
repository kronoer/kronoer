import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/src/reminder/reminder_platform.dart';
import 'package:kronoer/src/settings/saved_settings.dart';
import 'package:material_ui/material_ui.dart';

/// The sound of a kind of notification.
@immutable
sealed class ReminderSound {
  const ReminderSound();
}

/// The device's own notification sound, whichever it is.
final class DeviceDefaultSound extends ReminderSound {
  const DeviceDefaultSound();

  @override
  bool operator ==(Object other) => other is DeviceDefaultSound;

  @override
  int get hashCode => (DeviceDefaultSound).hashCode;
}

/// No sound.
final class SilentSound extends ReminderSound {
  const SilentSound();

  @override
  bool operator ==(Object other) => other is SilentSound;

  @override
  int get hashCode => (SilentSound).hashCode;
}

/// One of the device's notification sounds, or a sound set in Android's
/// settings: the same sound wherever its [title] comes from.
final class ToneSound extends ReminderSound {
  const ToneSound({required this.uri, required this.title});

  /// Where Android finds it.
  final String uri;

  /// Its name, as Android gives it.
  final String title;

  @override
  bool operator ==(Object other) => other is ToneSound && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}

/// How a kind of notification vibrates.
enum ReminderVibration {
  /// The device's own pattern.
  deviceDefault,
  short,
  long,
  off,

  /// A pattern Kronoer did not set, as from Android's settings. It is shown,
  /// never offered.
  custom,
}

/// What Android's notification channel for one kind of notification has:
/// its sound, its vibration, and whether it shows at the top of the screen.
@immutable
class ReminderChannel {
  const ReminderChannel({
    this.sound = const DeviceDefaultSound(),
    this.vibration = ReminderVibration.deviceDefault,
    this.highPriority = false,
  });

  final ReminderSound sound;
  final ReminderVibration vibration;
  final bool highPriority;

  ReminderChannel copyWith({
    ReminderSound? sound,
    ReminderVibration? vibration,
    bool? highPriority,
  }) => ReminderChannel(
    sound: sound ?? this.sound,
    vibration: vibration ?? this.vibration,
    highPriority: highPriority ?? this.highPriority,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderChannel &&
      other.sound == sound &&
      other.vibration == vibration &&
      other.highPriority == highPriority;

  @override
  int get hashCode => Object.hash(sound, vibration, highPriority);
}

/// The ID of the Writing reminder's first channel.
const writingReminderChannelId = 'writing_reminder';

/// The ID of the channel that replaces [id]: `writing_reminder`, then
/// `writing_reminder_2`, `writing_reminder_3`, and so on. Android keeps a
/// deleted channel's settings under its ID, so an ID is never used twice.
String nextChannelId(String id) {
  final numbered = RegExp(r'^(.*)_(\d+)$').firstMatch(id);
  if (numbered == null) return '${id}_2';
  return '${numbered[1]}_${int.parse(numbered[2]!) + 1}';
}

/// The Writing reminder's channel as Kronoer keeps it: its ID, and the
/// choices to make it with before it exists.
@immutable
class SavedReminderChannel {
  const SavedReminderChannel({
    this.id = writingReminderChannelId,
    this.choices = const ReminderChannel(),
  });

  final String id;

  /// What the channel is made with, and what it had when last changed here.
  final ReminderChannel choices;
}

/// The Writing reminder's sound, vibration, and priority: what its channel
/// has now, so a change in Android's settings shows here too.
///
/// A channel's sound, vibration, and importance cannot change once it
/// exists. Changing one here to what the channel does not have already
/// replaces the channel with a new one under [nextChannelId], with
/// everything else copied, its importance included, so a reminder turned off
/// in Android stays off. Before the channel exists, the choices are kept and
/// the channel is made with them.
class ReminderChannelNotifier extends Notifier<ReminderChannel> {
  late String _id;
  late ReminderChannel _choices;

  /// The channel the reminder posts to now.
  String get id => _id;

  ReminderPlatform get _platform => ref.read(reminderPlatformProvider);

  @override
  ReminderChannel build() {
    final saved = ref.read(savedSettingsProvider).reminderChannel;
    _id = saved.id;
    _choices = saved.choices;
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    Future.microtask(refresh);
    return _choices;
  }

  /// Reads the channel again, as after a change in Android's settings.
  Future<void> refresh() async {
    try {
      final channel = await _platform.readChannel(_id);
      if (!ref.mounted) return;
      state = channel ?? _choices;
    } on Object catch (error) {
      debugPrint('The reminder channel could not be read: $error');
    }
  }

  Future<void> setSound(ReminderSound sound) =>
      _change((channel) => channel.copyWith(sound: sound));

  Future<void> setVibration(ReminderVibration vibration) =>
      _change((channel) => channel.copyWith(vibration: vibration));

  Future<void> setHighPriority(bool high) =>
      _change((channel) => channel.copyWith(highPriority: high));

  Future<void> _change(
    ReminderChannel Function(ReminderChannel channel) edit,
  ) async {
    // The row moves at once.
    state = edit(state);
    try {
      final current = await _platform.readChannel(_id);
      if (!ref.mounted) return;
      if (current == null) {
        _save(_id, edit(_choices));
        state = _choices;
        return;
      }
      final next = edit(current);
      if (next == current) {
        state = current;
        return;
      }
      final to = nextChannelId(_id);
      await _platform.replaceChannel(from: _id, to: to, channel: next);
      if (!ref.mounted) return;
      _save(to, next);
      state = next;
    } on Object catch (error) {
      debugPrint('The reminder channel could not be changed: $error');
      await refresh();
    }
  }

  void _save(String id, ReminderChannel choices) {
    _id = id;
    _choices = choices;
    savePreference(
      ref,
      (preferences) => saveReminderChannel(
        preferences,
        SavedReminderChannel(id: id, choices: choices),
      ),
    );
  }
}

final reminderChannelProvider =
    NotifierProvider<ReminderChannelNotifier, ReminderChannel>(
      ReminderChannelNotifier.new,
    );

/// The device's notification sounds, for the Sound picker: the name of the
/// device default, and every sound under the name Android gives it.
@immutable
class NotificationSounds {
  const NotificationSounds({this.defaultTitle, this.tones = const []});

  final String? defaultTitle;
  final List<ToneSound> tones;
}

final notificationSoundsProvider =
    FutureProvider.autoDispose<NotificationSounds>(
      (ref) => ref.read(reminderPlatformProvider).notificationSounds(),
    );
