import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/src/entries/entry.dart';
import 'package:kronoer/src/entries/image_processing.dart';
import 'package:kronoer/src/links/page_reader.dart';
import 'package:kronoer/src/links/public_address.dart';

/// Takes the Link card of a link, once, straight from the page: this phone
/// asks the site itself, and no server stands in between.
abstract interface class LinkFetcher {
  /// The Link card of [url], or null when it cannot be taken: the network is
  /// down, the site is slow or not public, or the page has no title. It never
  /// throws.
  Future<LinkCard?> fetch(String url);
}

/// A browser's User-Agent, so sites answer as they would anyone, and the
/// request does not say it comes from Kronoer.
const linkUserAgent =
    'Mozilla/5.0 (Linux; Android 14; K) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

/// The fetcher that follows the Link card rules:
///
/// - only `https` and `http`, without cookies, a login, or a proxy;
/// - never to an address that is not public, checked after DNS for every
///   address a host has and for every redirect, and connected to the address
///   checked, so DNS cannot answer differently the second time;
/// - at most [maxRedirects] redirects;
/// - [timeout] for the page, and again for its picture;
/// - at most [maxPageBytes] of the page read, and a picture of more than
///   [maxPictureBytes] left out.
class SafeLinkFetcher implements LinkFetcher {
  SafeLinkFetcher({
    this.lookup = InternetAddress.lookup,
    this.isAllowed = isPublicAddress,
    this.processPicture = processLinkPicture,
    this.timeout = const Duration(seconds: 5),
    this.maxPageBytes = 1 << 20,
    this.maxPictureBytes = 5 << 20,
    this.maxRedirects = 5,
  });

  final Future<List<InternetAddress>> Function(String host) lookup;
  final bool Function(InternetAddress address) isAllowed;

  /// Turns the page's picture into the one the card stores.
  final Future<Uint8List> Function(Uint8List bytes) processPicture;

  final Duration timeout;
  final int maxPageBytes;
  final int maxPictureBytes;
  final int maxRedirects;

  @override
  Future<LinkCard?> fetch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !_fetchable(uri)) return null;
    final client = _client();
    try {
      final page = await _page(client, uri).timeout(timeout);
      if (page == null) return null;
      final pictureUrl = page.picture;
      Uint8List? picture;
      if (pictureUrl != null && _fetchable(pictureUrl)) {
        picture = await _picture(
          client,
          pictureUrl,
        ).timeout(timeout, onTimeout: () => null);
      }
      return LinkCard(
        url: url,
        title: page.title,
        site: page.site,
        picture: picture,
      );
    } on Object catch (error) {
      // Only the kind of failure: the link stays out of the log.
      debugPrint('Link card not taken: ${error.runtimeType}');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  HttpClient _client() {
    final client = HttpClient()
      ..userAgent = linkUserAgent
      ..connectionTimeout = timeout
      ..idleTimeout = const Duration(seconds: 1)
      ..findProxy = ((_) => 'DIRECT');
    client.connectionFactory = (uri, proxyHost, proxyPort) async {
      final socket = _connect(await _vetted(uri.host), uri.port);
      return ConnectionTask.fromSocket(
        uri.isScheme('https')
            ? socket.then((s) => SecureSocket.secure(s, host: uri.host))
            : socket,
        () {},
      );
    };
    return client;
  }

  /// The addresses of [host], IPv4 first, once every address it has is
  /// allowed.
  Future<List<InternetAddress>> _vetted(String host) async {
    final literal = InternetAddress.tryParse(host);
    final addresses = literal != null ? [literal] : await lookup(host);
    if (addresses.isEmpty || !addresses.every(isAllowed)) {
      throw SocketException('$host is not a public address');
    }
    return [
      ...addresses.where((a) => a.type == InternetAddressType.IPv4),
      ...addresses.where((a) => a.type != InternetAddressType.IPv4),
    ];
  }

  /// A socket to the first of [addresses] that answers: a network without
  /// IPv6 still reaches a site that has both.
  Future<Socket> _connect(List<InternetAddress> addresses, int port) async {
    Object? failure;
    for (final address in addresses) {
      try {
        return await Socket.connect(address, port, timeout: timeout);
      } on SocketException catch (error) {
        failure = error;
      }
    }
    throw failure!;
  }

  /// Gets [uri], following redirects, and answers with the first response
  /// that is not one, and where it came from.
  Future<(HttpClientResponse, Uri)> _get(
    HttpClient client,
    Uri uri, {
    required String accept,
  }) async {
    var current = uri;
    for (var hop = 0; ; hop++) {
      final request = await client.getUrl(current);
      request
        ..followRedirects = false
        ..persistentConnection = false;
      request.headers.set(HttpHeaders.acceptHeader, accept);
      final response = await request.close();
      if (!response.isRedirect) return (response, current);
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>().catchError((_) {});
      if (location == null || hop >= maxRedirects) {
        throw const HttpException('Too many redirects');
      }
      final next = current.resolve(location);
      if (!_fetchable(next)) throw HttpException('Redirected to $next');
      current = next;
    }
  }

  Future<PageInfo?> _page(HttpClient client, Uri uri) async {
    final (response, from) = await _get(
      client,
      uri,
      accept: 'text/html,application/xhtml+xml;q=0.9,*/*;q=0.1',
    );
    if (response.statusCode != HttpStatus.ok) return null;
    final type = response.headers.contentType;
    if (type != null &&
        type.mimeType != 'text/html' &&
        type.mimeType != 'application/xhtml+xml') {
      return null;
    }
    final bytes = await _read(
      response,
      maxPageBytes,
      truncate: true,
      untilHeadEnds: true,
    );
    return readPage(from, _decode(bytes!, type?.charset));
  }

  Future<Uint8List?> _picture(HttpClient client, Uri uri) async {
    try {
      final (response, _) = await _get(client, uri, accept: 'image/*');
      if (response.statusCode != HttpStatus.ok) return null;
      final type = response.headers.contentType;
      if (type != null && type.primaryType != 'image') return null;
      final bytes = await _read(response, maxPictureBytes, truncate: false);
      if (bytes == null) return null;
      return await processPicture(bytes);
    } on Object {
      // The card is still worth having without its picture.
      return null;
    }
  }

  /// Up to [max] bytes of [response]. With more, the first [max] when
  /// [truncate], and null otherwise. With [untilHeadEnds], reading stops at
  /// the chunk where the page's `</head>` is: the title and the meta tags
  /// are all before it, and a long page would otherwise use up the time.
  static Future<Uint8List?> _read(
    HttpClientResponse response,
    int max, {
    required bool truncate,
    bool untilHeadEnds = false,
  }) async {
    if (!truncate && response.contentLength > max) return null;
    final bytes = BytesBuilder(copy: false);
    // The end of the text read so far, so a `</head` split between two
    // chunks is still found.
    var carry = '';
    await for (final chunk in response) {
      final room = max - bytes.length;
      if (chunk.length > room) {
        if (!truncate) return null;
        bytes.add(chunk.sublist(0, room));
        break;
      }
      bytes.add(chunk);
      if (untilHeadEnds) {
        final text = carry + latin1.decode(chunk).toLowerCase();
        if (text.contains('</head')) break;
        carry = text.substring(text.length < 5 ? 0 : text.length - 5);
      }
    }
    return bytes.takeBytes();
  }

  static final _metaCharset = RegExp(
    r'''<meta[^>]+charset\s*=\s*["']?\s*([-a-zA-Z0-9_]+)''',
    caseSensitive: false,
  );

  /// [bytes] as text, in the charset the response or the page names, UTF-8
  /// when it names none Dart knows.
  static String _decode(Uint8List bytes, String? charset) {
    charset ??= _metaCharset
        .firstMatch(
          latin1.decode(bytes.sublist(0, bytes.length.clamp(0, 2048))),
        )
        ?.group(1);
    // Pages that say Windows-1252 are read as Latin-1, which differs from it
    // only in a few punctuation marks.
    final encoding = switch (charset?.toLowerCase()) {
      null => null,
      'windows-1252' || 'cp1252' => latin1,
      final name => Encoding.getByName(name),
    };
    if (encoding == null || encoding == utf8) {
      return utf8.decode(bytes, allowMalformed: true);
    }
    try {
      return encoding.decode(bytes);
    } on FormatException {
      return utf8.decode(bytes, allowMalformed: true);
    }
  }

  /// Whether a Link card may be taken from [uri]: `https` or `http`, with a
  /// host, and without a login in it.
  static bool _fetchable(Uri uri) =>
      (uri.isScheme('https') || uri.isScheme('http')) &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;
}

final linkFetcherProvider = Provider<LinkFetcher>((ref) => SafeLinkFetcher());
