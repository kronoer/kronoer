import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/src/entries/photo_picker.dart';

/// What another app shared, ready for a new Entry.
@immutable
class SharedContent {
  const SharedContent({
    this.text = '',
    this.photos = const [],
    this.unreadable = 0,
    this.more = false,
  });

  /// The Entry's text, put together by [sharedEntryText].
  final String text;

  /// At most as many as an Entry holds.
  final List<PickedPhoto> photos;

  /// How many images could not be read at all.
  final int unreadable;

  /// Whether more images were shared than an Entry holds; the first ones
  /// are in [photos].
  final bool more;
}

/// The text of an Entry made from a share: the [subject] another app sends
/// with it (an article's title, say) on the first line, an empty line, then
/// the [text]. The subject is left out when the text already starts with
/// it, as many apps send the title in both.
String sharedEntryText({String? subject, String? text}) {
  final title = subject?.trim() ?? '';
  final body = text?.trim() ?? '';
  if (title.isEmpty) return body;
  if (body.isEmpty) return title;
  if (body.startsWith(title)) return body;
  return '$title\n\n$body';
}

/// The share from another app that started this run, and closing it.
abstract interface class SharePlatform {
  /// What was shared. Never throws: what cannot be read is left out.
  Future<SharedContent> read();

  /// Closes the share and goes back to the app that shared.
  Future<void> finish();
}

/// No share: for the app's own run and for tests.
class NoSharePlatform implements SharePlatform {
  const NoSharePlatform();

  @override
  Future<SharedContent> read() async => const SharedContent();

  @override
  Future<void> finish() async {}
}

/// Android's share, through `ShareActivity`.
class AndroidSharePlatform implements SharePlatform {
  const AndroidSharePlatform();

  static const _channel = MethodChannel('app.kronoer/share');

  @override
  Future<SharedContent> read() async {
    try {
      final shared = await _channel.invokeMapMethod<String, Object?>('read');
      if (shared == null) return const SharedContent();
      return SharedContent(
        text: sharedEntryText(
          subject: shared['subject'] as String?,
          text: shared['text'] as String?,
        ),
        photos: [
          for (final path in (shared['images'] as List?) ?? const [])
            SharedPhoto(path as String),
        ],
        unreadable: shared['unreadable'] as int? ?? 0,
        more: shared['more'] as bool? ?? false,
      );
    } on PlatformException catch (error) {
      debugPrint('The share could not be read: $error');
      return const SharedContent();
    }
  }

  @override
  Future<void> finish() => _channel.invokeMethod<void>('finish');
}

/// A shared image, copied into the app's cache.
class SharedPhoto implements PickedPhoto {
  const SharedPhoto(this.path);

  final String path;

  @override
  Future<Uint8List> read() => File(path).readAsBytes();

  @override
  Future<void> discard() async {
    try {
      await File(path).delete();
    } on FileSystemException catch (error) {
      debugPrint('A shared photo was not deleted: $error');
    }
  }
}

final sharePlatformProvider = Provider<SharePlatform>(
  (ref) => const NoSharePlatform(),
);

/// What was shared, read once when the share starts.
final sharedContentProvider = FutureProvider<SharedContent>(
  (ref) => ref.watch(sharePlatformProvider).read(),
);
