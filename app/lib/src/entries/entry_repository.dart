import 'package:flutter/foundation.dart';
import 'package:kronoer/src/entries/entry.dart';
import 'package:kronoer/src/entries/image_processing.dart';

/// One Image of an Entry being saved.
sealed class ImageDraft {
  const ImageDraft();
}

/// An Image the Entry already has. Its blobs are kept as they are.
final class KeptImage extends ImageDraft {
  const KeptImage(this.id);

  final String id;
}

/// A new Image, ready to store.
final class NewImage extends ImageDraft {
  const NewImage(this.image);

  final ProcessedImage image;
}

/// The order a list of Entries comes in, by Entry date and time. Entries
/// with the same date and time come in the order they were written.
enum EntryOrder {
  newestFirst,
  oldestFirst;

  /// Whether [a] comes before [b] in this order: negative if it does.
  int compare(Entry a, Entry b) {
    final oldest = switch (a.dateTime.compareTo(b.dateTime)) {
      0 => switch (a.createdAt.compareTo(b.createdAt)) {
        0 => a.id.compareTo(b.id),
        final byCreation => byCreation,
      },
      final byDate => byDate,
    };
    return this == oldestFirst ? oldest : -oldest;
  }
}

/// The Entries an Export would write, as the reminder to export needs them:
/// every Entry not in the Trash, those in Locked Books included.
@immutable
class ExportActivity {
  const ExportActivity({this.firstCreated, this.createdSince = 0});

  /// When the first was created; null when there are none.
  final DateTime? firstCreated;

  /// How many were created after the time asked about.
  final int createdSince;

  @override
  bool operator ==(Object other) =>
      other is ExportActivity &&
      other.firstCreated == firstCreated &&
      other.createdSince == createdSince;

  @override
  int get hashCode => Object.hash(firstCreated, createdSince);
}

abstract interface class EntryRepository {
  /// When the first Entry an Export would write was created, and how many
  /// of them were created after [since] (all of them without).
  Stream<ExportActivity> watchExportActivity({DateTime? since});

  /// The Entries of one Book in [order]. Entries in the Trash are left out
  /// of every list.
  Stream<List<Entry>> watchEntries(
    String bookId, {
    EntryOrder order = EntryOrder.newestFirst,
  });

  /// The Entries of every Book in [order]: the Timeline.
  Stream<List<Entry>> watchAllEntries({
    EntryOrder order = EntryOrder.newestFirst,
  });

  /// The earliest day with an Entry in the Timeline, in this device's time
  /// zone, as that day's local midnight; null when it has no Entry.
  Stream<DateTime?> watchOldestTimelineDay();

  /// The days from [from] to [to], both included, that have an Entry in the
  /// Timeline, in this device's time zone, as their local midnights.
  Stream<Set<DateTime>> watchTimelineDays(DateTime from, DateTime to);

  /// The Starred Entries of one Book, newest first.
  Stream<List<Entry>> watchStarredEntries(String bookId);

  Stream<Entry?> watchEntry(String id);

  /// Creates an Entry with [images] in this order and [link], and returns it as
  /// stored.
  Future<Entry> createEntry({
    required String bookId,
    required String text,
    DateTime? dateTime,
    List<NewImage> images = const [],
    EntryLink? link,
  });

  /// Saves [entry]'s text, date, and [Entry.link], and returns it as stored.
  ///
  /// With [images], the Entry holds those Images in that order: kept ones by
  /// ID, new ones from their bytes, and any other it had is deleted. Without,
  /// it keeps the Images [Entry.imageIds] names.
  Future<Entry> updateEntry(Entry entry, {List<ImageDraft>? images});

  /// Moves Entries to the Book [toBookId], all of them or none. Each keeps its
  /// ID, text, date, Images, and times; one already there stays as it is.
  Future<void> moveEntries(Iterable<String> ids, {required String toBookId});

  /// Stars or unstars Entries, all of them or none. Starring is not editing:
  /// the Entries and their Books' activity stay as they are.
  Future<void> setEntriesStarred(Iterable<String> ids, {required bool starred});

  /// The bytes of one of an Entry's Images: its thumbnail or the full image.
  Future<Uint8List> image(
    String entryId,
    String imageId, {
    required bool thumbnail,
  });
}
