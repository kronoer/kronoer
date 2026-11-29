/// A link as people write one: `http://` or `https://` up to white space.
final _link = RegExp(r'''https?://[^\s<>"]+''', caseSensitive: false);

/// Characters a sentence or a Text style puts right after a link, which are
/// not part of it.
const _trailing = '.,;:!?\'"*_~`';

/// The first link in [text], as written there, or null when it has none.
///
/// A link ends at white space. Punctuation and Text style marks right after
/// it are not part of it, nor a closing bracket it did not open, so
/// "(https://example.com/a)." gives `https://example.com/a`.
String? firstLink(String text) {
  for (final match in _link.allMatches(text)) {
    final link = _trim(match[0]!);
    final uri = Uri.tryParse(link);
    if (uri != null && uri.host.isNotEmpty) return link;
  }
  return null;
}

String _trim(String link) {
  var end = link.length;
  while (end > 0) {
    final last = link[end - 1];
    if (_trailing.contains(last)) {
      end--;
    } else if (_closes(last) case final opener?) {
      final kept = link.substring(0, end);
      if (_count(kept, opener) >= _count(kept, last)) break;
      end--;
    } else {
      break;
    }
  }
  return link.substring(0, end);
}

String? _closes(String char) => switch (char) {
  ')' => '(',
  ']' => '[',
  '}' => '{',
  _ => null,
};

int _count(String text, String char) => char.allMatches(text).length;
