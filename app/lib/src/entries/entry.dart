import 'package:flutter/foundation.dart';

@immutable
class Entry {
  const Entry({
    required this.id,
    required this.bookId,
    required this.text,
    required this.dateTime,
    required this.createdAt,
    required this.updatedAt,
    this.imageIds = const [],
    this.starred = false,
    this.link,
  });

  final String id;
  final String bookId;
  final String text;
  final DateTime dateTime;
  final List<String> imageIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whether the user starred this Entry. Starring is not editing: it leaves
  /// [updatedAt] as it is.
  final bool starred;

  /// What this Entry holds about the first link in [text]: its Link card, or
  /// that the user removed it. Null when it holds neither, and always null in
  /// lists and search results, which never read it.
  final EntryLink? link;

  Entry copyWith({
    String? bookId,
    String? text,
    DateTime? dateTime,
    List<String>? imageIds,
    DateTime? updatedAt,
    bool? starred,
    Object? link = _keep,
  }) => Entry(
    id: id,
    bookId: bookId ?? this.bookId,
    text: text ?? this.text,
    dateTime: dateTime ?? this.dateTime,
    imageIds: imageIds ?? this.imageIds,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    starred: starred ?? this.starred,
    link: identical(link, _keep) ? this.link : link as EntryLink?,
  );
}

const _keep = Object();

/// What an Entry holds about the first link in its text, [url].
@immutable
sealed class EntryLink {
  const EntryLink(this.url);

  /// The link as written in the Entry's text.
  final String url;
}

/// The Link card of [url]: the page's title, the site's name, and a small
/// picture, taken once by this phone.
final class LinkCard extends EntryLink {
  const LinkCard({
    required String url,
    required this.title,
    required this.site,
    this.picture,
  }) : super(url);

  /// Never empty.
  final String title;

  /// The site's name, or its domain. It may be empty.
  final String site;

  /// A JPEG without metadata, at most 600 pixels on its longest side; null
  /// when the page has none.
  final Uint8List? picture;

  @override
  bool operator ==(Object other) =>
      other is LinkCard &&
      other.url == url &&
      other.title == title &&
      other.site == site &&
      listEquals(other.picture, picture);

  @override
  int get hashCode => Object.hash(url, title, site, picture?.length);
}

/// The user removed the Link card of [url], so none is taken for it again.
final class RemovedLink extends EntryLink {
  const RemovedLink(super.url);

  @override
  bool operator ==(Object other) => other is RemovedLink && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
