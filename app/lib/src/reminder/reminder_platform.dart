import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/src/reminder/reminder_channel.dart';
import 'package:material_ui/material_ui.dart';

/// One daily reminder, as the device schedules it.
@immutable
class ReminderSchedule {
  const ReminderSchedule({
    required this.first,
    required this.time,
    required this.text,
    this.channelId = writingReminderChannelId,
    this.channel = const ReminderChannel(),
    this.skipped,
  });

  /// When it first comes, in local time.
  final DateTime first;

  /// The local time it comes at every day after.
  final TimeOfDay time;

  /// A day, as its local midnight, that goes without one even when the
  /// device schedules it again, as after a restart.
  final DateTime? skipped;

  /// The notification's text, in the app's language.
  final String text;

  /// The channel it posts to.
  final String channelId;

  /// What the channel is made with, if it does not exist yet.
  final ReminderChannel channel;
}

/// The device's side of the Writing reminder: notifying, and asking to.
abstract interface class ReminderPlatform {
  /// Whether the device lets Kronoer notify.
  Future<bool> notificationsAllowed();

  /// Asks to notify where the device asks (Android 13 and higher). Returns
  /// whether Kronoer may.
  Future<bool> requestPermission();

  /// Replaces any reminder scheduled with [schedule].
  Future<void> schedule(ReminderSchedule schedule);

  Future<void> cancel();

  /// Opens Kronoer's notification settings on the device.
  Future<void> openNotificationSettings();

  /// The channel [id] as the device has it now; null when it does not exist
  /// yet.
  Future<ReminderChannel?> readChannel(String id);

  /// Makes the channel [to] with [channel]'s sound, vibration, and priority,
  /// and everything else of the channel [from], its importance included
  /// unless the priority changed; then deletes [from].
  Future<void> replaceChannel({
    required String from,
    required String to,
    required ReminderChannel channel,
  });

  /// The device's notification sounds.
  Future<NotificationSounds> notificationSounds();

  /// Plays [sound] once, as a notification would, stopping any playing.
  /// Plays nothing for [SilentSound].
  Future<void> playSound(ReminderSound sound);

  Future<void> stopSound();

  /// Calls [opened] when a reminder is tapped while the app is running.
  void onOpened(VoidCallback opened);
}

/// Android's, through the app's own platform channel.
class AndroidReminderPlatform implements ReminderPlatform {
  const AndroidReminderPlatform();

  static const _channel = MethodChannel('app.kronoer/reminder');

  @override
  Future<bool> notificationsAllowed() async =>
      await _channel.invokeMethod<bool>('notificationsAllowed') ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Future<void> schedule(ReminderSchedule schedule) =>
      _channel.invokeMethod<void>('schedule', {
        'first': schedule.first.millisecondsSinceEpoch,
        'hour': schedule.time.hour,
        'minute': schedule.time.minute,
        'skipped': switch (schedule.skipped) {
          final day? => _localDate(day),
          null => null,
        },
        'text': schedule.text,
        'channel': schedule.channelId,
        ..._channelArguments(schedule.channel),
      });

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');

  @override
  Future<void> openNotificationSettings() =>
      _channel.invokeMethod<void>('openNotificationSettings');

  @override
  Future<ReminderChannel?> readChannel(String id) async {
    final read = await _channel.invokeMapMethod<String, Object?>(
      'readChannel',
      id,
    );
    if (read == null) return null;
    return ReminderChannel(
      sound: switch (read['sound']) {
        'silent' => const SilentSound(),
        final String uri when uri != 'default' => ToneSound(
          uri: uri,
          title: read['soundTitle'] as String? ?? '',
        ),
        _ => const DeviceDefaultSound(),
      },
      vibration:
          ReminderVibration.values.asNameMap()[read['vibration']] ??
          ReminderVibration.deviceDefault,
      highPriority: read['highPriority'] == true,
    );
  }

  @override
  Future<void> replaceChannel({
    required String from,
    required String to,
    required ReminderChannel channel,
  }) => _channel.invokeMethod<void>('replaceChannel', {
    'from': from,
    'to': to,
    ..._channelArguments(channel),
  });

  @override
  Future<NotificationSounds> notificationSounds() async {
    final read = await _channel.invokeMapMethod<String, Object?>(
      'notificationSounds',
    );
    final tones = read?['tones'] as List<Object?>? ?? const [];
    return NotificationSounds(
      defaultTitle: read?['defaultTitle'] as String?,
      tones: [
        for (final tone in tones.cast<Map<Object?, Object?>>())
          ToneSound(
            uri: tone['uri']! as String,
            title: tone['title']! as String,
          ),
      ],
    );
  }

  @override
  Future<void> playSound(ReminderSound sound) =>
      _channel.invokeMethod<void>('playSound', _soundArgument(sound));

  @override
  Future<void> stopSound() => _channel.invokeMethod<void>('stopSound');

  @override
  void onOpened(VoidCallback opened) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') opened();
    });
  }

  /// A sound as the device side reads it: `default`, `silent`, or its URI.
  static String _soundArgument(ReminderSound sound) => switch (sound) {
    DeviceDefaultSound() => 'default',
    SilentSound() => 'silent',
    ToneSound(:final uri) => uri,
  };

  static Map<String, Object> _channelArguments(ReminderChannel channel) => {
    'sound': _soundArgument(channel.sound),
    'vibration': channel.vibration.name,
    'highPriority': channel.highPriority,
  };

  /// The day as yyyy-MM-dd, as the device compares days.
  static String _localDate(DateTime day) {
    final local = day.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }
}

/// Nothing to notify with, as in tests and the gallery: always allowed,
/// never notifies.
class NoReminderPlatform implements ReminderPlatform {
  const NoReminderPlatform();

  @override
  Future<bool> notificationsAllowed() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule(ReminderSchedule schedule) async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<ReminderChannel?> readChannel(String id) async => null;

  @override
  Future<void> replaceChannel({
    required String from,
    required String to,
    required ReminderChannel channel,
  }) async {}

  @override
  Future<NotificationSounds> notificationSounds() async =>
      const NotificationSounds();

  @override
  Future<void> playSound(ReminderSound sound) async {}

  @override
  Future<void> stopSound() async {}

  @override
  void onOpened(VoidCallback opened) {}
}

final reminderPlatformProvider = Provider<ReminderPlatform>(
  (ref) => const NoReminderPlatform(),
);
