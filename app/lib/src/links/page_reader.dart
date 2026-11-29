import 'package:flutter/foundation.dart';

/// What a page says about itself, read from its HTML.
@immutable
class PageInfo {
  const PageInfo({required this.title, required this.site, this.picture});

  /// Never empty.
  final String title;

  /// The site's name, or the page's domain. It may be empty.
  final String site;

  /// Where the page's picture is, or null when it names none.
  final Uri? picture;
}

/// The longest title and site name a Link card keeps, in characters.
const _maxTitle = 300;
const _maxSite = 100;

final _meta = RegExp(r'<meta\b[^>]*>', caseSensitive: false);
final _attribute = RegExp(
  r'''([a-zA-Z_:][-a-zA-Z0-9_:.]*)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))''',
);
final _title = RegExp(
  r'<title\b[^>]*>([\s\S]*?)</title\s*>',
  caseSensitive: false,
);
final _comment = RegExp(r'<!--[\s\S]*?-->');

/// Reads the Open Graph title, site name, and picture of the page at [url]
/// from its [html], falling back to its `<title>` and its domain. Null when
/// the page has no title at all.
PageInfo? readPage(Uri url, String html) {
  html = html.replaceAll(_comment, '');
  final meta = <String, String>{};
  for (final tag in _meta.allMatches(html)) {
    final attributes = <String, String>{
      for (final attribute in _attribute.allMatches(tag[0]!))
        attribute[1]!.toLowerCase():
            attribute[2] ?? attribute[3] ?? attribute[4] ?? '',
    };
    final key = (attributes['property'] ?? attributes['name'])?.toLowerCase();
    final content = attributes['content'];
    if (key == null || content == null) continue;
    // The first of each counts, as for Open Graph readers.
    meta.putIfAbsent(key, () => content);
  }

  String? first(List<String> keys) {
    for (final key in keys) {
      final value = _clean(meta[key] ?? '');
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  final title =
      first(const ['og:title', 'twitter:title']) ??
      _nonEmpty(_clean(_title.firstMatch(html)?[1] ?? ''));
  if (title == null) return null;

  final site =
      first(const ['og:site_name', 'application-name']) ?? _domain(url);
  final picture = first(const [
    'og:image:secure_url',
    'og:image:url',
    'og:image',
    'twitter:image',
    'twitter:image:src',
  ]);

  return PageInfo(
    title: _cut(title, _maxTitle),
    site: _cut(site, _maxSite),
    picture: picture == null ? null : _resolve(url, picture),
  );
}

/// [url]'s host without a leading `www.`.
String _domain(Uri url) {
  final host = url.host;
  return host.startsWith('www.') ? host.substring(4) : host;
}

Uri? _resolve(Uri page, String reference) {
  final uri = Uri.tryParse(reference);
  if (uri == null) return null;
  final resolved = page.resolveUri(uri);
  return resolved.isScheme('https') || resolved.isScheme('http')
      ? resolved
      : null;
}

String? _nonEmpty(String text) => text.isEmpty ? null : text;

String _cut(String text, int max) {
  final runes = text.runes;
  return runes.length <= max
      ? text
      : '${String.fromCharCodes(runes.take(max - 1)).trimRight()}…';
}

final _whiteSpace = RegExp(r'\s+');
final _tag = RegExp(r'<[^>]*>');
final _entity = RegExp(r'&(#[xX][0-9a-fA-F]{1,6}|#[0-9]{1,7}|[a-zA-Z]{2,8});');

const _named = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'ndash': '–',
  'mdash': '—',
  'hellip': '…',
  'laquo': '«',
  'raquo': '»',
  'lsquo': '‘',
  'rsquo': '’',
  'ldquo': '“',
  'rdquo': '”',
  'middot': '·',
  'bull': '•',
  'copy': '©',
  'reg': '®',
  'trade': '™',
};

/// [text] with tags gone, entities decoded, and white space collapsed.
String _clean(String text) => text
    .replaceAll(_tag, ' ')
    .replaceAllMapped(_entity, (match) {
      final name = match[1]!;
      if (!name.startsWith('#')) return _named[name.toLowerCase()] ?? match[0]!;
      final code = name.startsWith('#x') || name.startsWith('#X')
          ? int.tryParse(name.substring(2), radix: 16)
          : int.tryParse(name.substring(1));
      return code == null ||
              code == 0 ||
              code > 0x10ffff ||
              (code >= 0xd800 && code <= 0xdfff)
          ? match[0]!
          : String.fromCharCode(code);
    })
    .replaceAll(_whiteSpace, ' ')
    .trim();
