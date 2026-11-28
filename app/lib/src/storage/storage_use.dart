/// How many bytes Kronoer keeps on this device: its database and its Image
/// files, not the app itself. Locked Books count in the parts, with no part
/// of their own.
class StorageUse {
  const StorageUse({this.photos = 0, this.writing = 0, this.trash = 0});

  /// The Images of Entries and the Covers of Books not in the Trash, full
  /// size and thumbnails.
  final int photos;

  /// Everything else in the database: Books, Entries, and the search index.
  final int writing;

  /// Everything in the Trash, its writing and its photos.
  final int trash;

  int get total => photos + writing + trash;

  @override
  bool operator ==(Object other) =>
      other is StorageUse &&
      other.photos == photos &&
      other.writing == writing &&
      other.trash == trash;

  @override
  int get hashCode => Object.hash(photos, writing, trash);

  @override
  String toString() => 'StorageUse($photos, $writing, $trash)';
}

abstract interface class StorageUseRepository {
  /// How much Kronoer keeps on this device, now and after every change.
  Stream<StorageUse> watchStorageUse();
}
