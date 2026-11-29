import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/links/first_link.dart';
import 'package:kronoer/src/links/link_fetcher.dart';
import 'package:kronoer/src/links/page_reader.dart';
import 'package:kronoer/src/links/public_address.dart';

/// A site on this machine that answers each path with its handler, and
/// keeps every request it got.
class _Site {
  _Site._(this._server) {
    _server.listen((request) async {
      requests.add(request);
      final handler = routes[request.uri.path];
      if (handler == null) {
        request.response.statusCode = HttpStatus.notFound;
      } else {
        await handler(request.response);
      }
      await request.response.close();
    });
  }

  static Future<_Site> start() async =>
      _Site._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final routes = <String, Future<void> Function(HttpResponse response)>{};
  final requests = <HttpRequest>[];

  int get port => _server.port;

  /// A link to [path] on [host], which the fetcher's lookup sends here.
  String url(String path, {String host = 'situs.test'}) =>
      'http://$host:$port$path';

  void html(String path, String body, {String type = 'text/html'}) =>
      routes[path] = (response) async {
        response.headers.contentType = ContentType.parse(
          '$type; charset=utf-8',
        );
        response.write(body);
      };

  void redirect(String path, String to) => routes[path] = (response) async {
    response
      ..statusCode = HttpStatus.found
      ..headers.set(HttpHeaders.locationHeader, to);
  };

  Future<void> close() => _server.close(force: true);
}

/// The address every `.test` host has: this machine's, which the tests'
/// rules allow, unless the host starts with `private`.
final _allowed = InternetAddress.loopbackIPv4;
final _private = InternetAddress('127.0.0.2');

Future<List<InternetAddress>> _lookup(String host) async =>
    host.startsWith('private') ? [_private] : [_allowed];

final _picture = Uint8List.fromList(List.generate(64, (i) => i));

/// What the fetcher stores for a picture: the bytes it got, marked.
Future<Uint8List> _process(Uint8List bytes) async =>
    Uint8List.fromList([0xAA, ...bytes]);

SafeLinkFetcher _fetcher({
  Duration timeout = const Duration(seconds: 5),
  int maxPageBytes = 1 << 20,
  int maxPictureBytes = 5 << 20,
  Future<Uint8List> Function(Uint8List)? process,
}) => SafeLinkFetcher(
  lookup: _lookup,
  isAllowed: (address) => address == _allowed,
  processPicture: process ?? _process,
  timeout: timeout,
  maxPageBytes: maxPageBytes,
  maxPictureBytes: maxPictureBytes,
);

void main() {
  late _Site site;
  setUp(() async => site = await _Site.start());
  tearDown(() => site.close());

  void picture(String path, {List<int>? bytes, Duration? delay}) =>
      site.routes[path] = (response) async {
        if (delay != null) await Future<void>.delayed(delay);
        response.headers.contentType = ContentType('image', 'jpeg');
        response.add(bytes ?? _picture);
      };

  group('the fetcher', () {
    test('takes the Open Graph title, site name, and picture', () async {
      site.html('/resep', '''
<html><head>
<title>Judul dokumen</title>
<meta property="og:title" content="Sambal Matah Khas Bali">
<meta property='og:site_name' content='Dapur Nusantara'>
<meta content="/gambar/matah.jpg" property="og:image">
</head><body></body></html>''');
      picture('/gambar/matah.jpg');

      final card = await _fetcher().fetch(site.url('/resep'));

      expect(card!.url, site.url('/resep'));
      expect(card.title, 'Sambal Matah Khas Bali');
      expect(card.site, 'Dapur Nusantara');
      expect(card.picture, [0xAA, ..._picture]);
      expect(site.requests.map((r) => r.uri.path), [
        '/resep',
        '/gambar/matah.jpg',
      ]);
    });

    test('sends no cookies, no login, and does not name Kronoer', () async {
      site.html('/', '<title>Beranda</title>');
      await _fetcher().fetch(site.url('/'));

      final headers = site.requests.single.headers;
      expect(headers.value(HttpHeaders.cookieHeader), isNull);
      expect(headers.value(HttpHeaders.authorizationHeader), isNull);
      expect(headers.value(HttpHeaders.userAgentHeader), linkUserAgent);
      expect(linkUserAgent.toLowerCase(), isNot(contains('kronoer')));
      expect(headers.value(HttpHeaders.refererHeader), isNull);
    });

    test('falls back to the <title> and the domain without www', () async {
      site.html('/', '<title>\n  Kerja &amp; Bakti &#8211; RT 05 </title>');

      final card = await _fetcher().fetch(
        site.url('/', host: 'www.situs.test'),
      );

      expect(card!.title, 'Kerja & Bakti – RT 05');
      expect(card.site, 'situs.test');
      expect(card.picture, isNull);
    });

    test('takes no card from a page without a title', () async {
      site.html('/', '<html><head></head><body>Halo</body></html>');
      expect(await _fetcher().fetch(site.url('/')), isNull);
    });

    test('takes no card from what is not a web page', () async {
      picture('/foto.jpg');
      site.html('/data', '{"title": "x"}', type: 'application/json');

      expect(await _fetcher().fetch(site.url('/foto.jpg')), isNull);
      expect(await _fetcher().fetch(site.url('/data')), isNull);
    });

    test('takes no card for a link that is not https or http', () async {
      final fetcher = _fetcher();
      for (final url in [
        'ftp://situs.test/berkas',
        'file:///sdcard/catatan.html',
        'javascript:alert(1)',
        'http://pengguna:sandi@situs.test:${site.port}/',
        'bukan tautan',
      ]) {
        expect(await fetcher.fetch(url), isNull, reason: url);
      }
      expect(site.requests, isEmpty);
    });

    test('never asks an address that is not public', () async {
      site.html('/', '<title>Router</title>');
      final rules = SafeLinkFetcher(lookup: _lookup);

      expect(await rules.fetch(site.url('/')), isNull);
      expect(await rules.fetch('http://127.0.0.1:${site.port}/'), isNull);
      expect(await rules.fetch('http://[::1]:${site.port}/'), isNull);
      expect(
        await _fetcher().fetch(site.url('/', host: 'private.test')),
        isNull,
      );
      expect(site.requests, isEmpty);
    });

    test('checks every address a host has', () async {
      site.html('/', '<title>Campur</title>');
      final fetcher = SafeLinkFetcher(
        lookup: (_) async => [_allowed, _private],
        isAllowed: (address) => address == _allowed,
      );
      expect(await fetcher.fetch(site.url('/')), isNull);
      expect(site.requests, isEmpty);
    });

    test(
      'tries the next address when one does not answer, IPv4 first',
      () async {
        site.html('/', '<title>Cadangan</title>');
        final silent = InternetAddress('127.0.0.3');
        final fetcher = SafeLinkFetcher(
          lookup: (_) async => [InternetAddress.loopbackIPv6, silent, _allowed],
          isAllowed: (_) => true,
        );

        expect((await fetcher.fetch(site.url('/')))!.title, 'Cadangan');
      },
    );

    test('follows a redirect, and checks where it leads', () async {
      site
        ..redirect('/pendek', '/panjang')
        ..html('/panjang', '<title>Tujuan</title>')
        ..redirect('/ke-router', site.url('/', host: 'private.test'))
        ..redirect('/ke-berkas', 'file:///etc/hosts');

      expect((await _fetcher().fetch(site.url('/pendek')))!.title, 'Tujuan');
      expect(await _fetcher().fetch(site.url('/ke-router')), isNull);
      expect(await _fetcher().fetch(site.url('/ke-berkas')), isNull);
      expect(site.requests.map((r) => r.uri.path), [
        '/pendek',
        '/panjang',
        '/ke-router',
        '/ke-berkas',
      ]);
    });

    test('gives up after five redirects', () async {
      for (var i = 0; i < 6; i++) {
        site.redirect('/$i', '/${i + 1}');
      }
      site.html('/6', '<title>Tujuan</title>');

      expect(await _fetcher().fetch(site.url('/0')), isNull);
      expect((await _fetcher().fetch(site.url('/1')))!.title, 'Tujuan');
    });

    test('gives up on a page slower than its time', () async {
      site.routes['/lambat'] = (response) async {
        await Future<void>.delayed(const Duration(seconds: 2));
        response.headers.contentType = ContentType.html;
        response.write('<title>Lambat</title>');
      };
      final watch = Stopwatch()..start();

      final card = await _fetcher(timeout: const Duration(milliseconds: 300))
          .fetch(site.url('/lambat'));

      expect(card, isNull);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('stops reading a long page once its head ends', () async {
      site.routes['/panjang'] = (response) async {
        // Each write goes out on its own, as a long page does.
        response.bufferOutput = false;
        response.headers.contentType = ContentType.html;
        response.write('<html><head><title>Panjang</title></he');
        await response.flush();
        response.write('ad><body>');
        await response.flush();
        // The rest of the page comes slower than the fetcher's time.
        await Future<void>.delayed(const Duration(seconds: 2));
        response.write('</body></html>');
      };
      final watch = Stopwatch()..start();

      final card = await _fetcher(timeout: const Duration(milliseconds: 500))
          .fetch(site.url('/panjang'));

      expect(card?.title, 'Panjang');
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('reads no more of a page than its limit', () async {
      site.html('/awal', '<title>Awal</title>${' ' * 2000}');
      site.html('/akhir', '${' ' * 2000}<title>Akhir</title>');
      final fetcher = _fetcher(maxPageBytes: 1000);

      expect((await fetcher.fetch(site.url('/awal')))!.title, 'Awal');
      expect(await fetcher.fetch(site.url('/akhir')), isNull);
    });

    test('keeps the card without a picture it cannot take', () async {
      Future<void> page(String path, String image) async => site.html(
        path,
        '<title>Kartu</title><meta property="og:image" content="$image">',
      );
      await page('/besar', '/besar.jpg');
      picture('/besar.jpg', bytes: List.filled(2000, 1));
      await page('/lambat', '/lambat.jpg');
      picture('/lambat.jpg', delay: const Duration(seconds: 2));
      await page('/hilang', '/hilang.jpg');
      await page('/router', site.url('/besar.jpg', host: 'private.test'));
      await page('/rusak', '/rusak.jpg');
      picture('/rusak.jpg');

      final fetcher = _fetcher(
        timeout: const Duration(milliseconds: 500),
        maxPictureBytes: 1000,
        process: (bytes) async => bytes.length == _picture.length
            ? throw const FormatException('Bukan gambar')
            : bytes,
      );
      for (final path in [
        '/besar',
        '/lambat',
        '/hilang',
        '/router',
        '/rusak',
      ]) {
        final card = await fetcher.fetch(site.url(path));
        expect(card!.title, 'Kartu', reason: path);
        expect(card.picture, isNull, reason: path);
      }
    });

    test('never throws when the site is not there', () async {
      final port = site.port;
      await site.close();
      expect(await _fetcher().fetch('http://situs.test:$port/'), isNull);
    });
  });

  group('the page reader', () {
    final url = Uri.parse('https://www.contoh.test/artikel/1');

    test('prefers Open Graph, then Twitter, then <title>', () {
      expect(
        readPage(url, '''
<title>Dokumen</title>
<meta name="twitter:title" content="Twitter">
<meta property="og:title" content="Open Graph">''')!.title,
        'Open Graph',
      );
      expect(
        readPage(
          url,
          '<title>Dokumen</title><meta name="twitter:title" content="Twitter">',
        )!.title,
        'Twitter',
      );
      expect(
        readPage(url, '<TITLE lang="id">Dokumen</TITLE>')!.title,
        'Dokumen',
      );
    });

    test('skips empty values and comments', () {
      final page = readPage(url, '''
<!-- <meta property="og:title" content="Tersembunyi"> -->
<meta property="og:title" content="   ">
<meta property="og:image:secure_url" content="">
<meta property="og:image" content="gambar.png">
<title>Isi</title>''')!;

      expect(page.title, 'Isi');
      expect(
        page.picture,
        Uri.parse('https://www.contoh.test/artikel/gambar.png'),
      );
    });

    test('takes no picture that is not on the web', () {
      expect(
        readPage(
          url,
          '<title>A</title><meta property="og:image" content="data:image/png;base64,AA">',
        )!.picture,
        isNull,
      );
    });

    test('cuts a very long title', () {
      final title = readPage(url, '<title>${'kata ' * 200}</title>')!.title;
      expect(title.runes.length, lessThanOrEqualTo(300));
      expect(title, endsWith('…'));
    });

    test('has no title for a page without one', () {
      expect(readPage(url, '<title> </title>'), isNull);
      expect(readPage(url, ''), isNull);
    });
  });

  group('the first link', () {
    test('is the first https or http link, as written', () {
      expect(
        firstLink('Resep https://contoh.test/a lalu http://contoh.test/b'),
        'https://contoh.test/a',
      );
      expect(firstLink('Buka HTTPS://Contoh.test/A'), 'HTTPS://Contoh.test/A');
      expect(firstLink('Tidak ada tautan, hanya contoh.test'), isNull);
      expect(firstLink('ftp://contoh.test/a'), isNull);
      expect(
        firstLink('https:// kosong lalu https://contoh.test'),
        'https://contoh.test',
      );
    });

    test('leaves out the punctuation and marks after it', () {
      expect(
        firstLink('Lihat https://contoh.test/a.'),
        'https://contoh.test/a',
      );
      expect(firstLink('(https://contoh.test/a),'), 'https://contoh.test/a');
      expect(firstLink('*https://contoh.test/a*'), 'https://contoh.test/a');
      expect(
        firstLink('Baca https://id.wikipedia.test/wiki/Bali_(pulau).'),
        'https://id.wikipedia.test/wiki/Bali_(pulau)',
      );
      expect(
        firstLink('"https://contoh.test/a?b=1&c=2"'),
        'https://contoh.test/a?b=1&c=2',
      );
    });
  });

  group('a public address', () {
    test('is not one of this device, the network, or kept ranges', () {
      for (final address in [
        '0.0.0.0',
        '10.1.2.3',
        '100.64.0.1',
        '127.0.0.1',
        '169.254.169.254',
        '172.16.0.1',
        '172.31.255.255',
        '192.0.0.8',
        '192.0.2.1',
        '192.168.1.1',
        '198.18.0.1',
        '198.51.100.1',
        '203.0.113.1',
        '224.0.0.1',
        '240.0.0.1',
        '255.255.255.255',
        '::',
        '::1',
        '::ffff:127.0.0.1',
        '::ffff:192.168.1.1',
        '64:ff9b::a00:1',
        '2002:c0a8:101::1',
        'fc00::1',
        'fd12:3456::1',
        'fe80::1',
        'fec0::1',
        'ff02::1',
        '2001:db8::1',
        '2001::1',
        '100::1',
      ]) {
        expect(
          isPublicAddress(InternetAddress(address)),
          isFalse,
          reason: address,
        );
      }
    });

    test('is one on the internet', () {
      for (final address in [
        '1.1.1.1',
        '8.8.8.8',
        '100.63.255.255',
        '100.128.0.1',
        '172.32.0.1',
        '192.0.1.1',
        '203.0.114.1',
        '2606:4700:4700::1111',
        '2a00:1450:4001::200e',
        '::ffff:8.8.8.8',
        '64:ff9b::808:808',
      ]) {
        expect(
          isPublicAddress(InternetAddress(address)),
          isTrue,
          reason: address,
        );
      }
    });
  });

  test('the page is decoded in the charset it names', () async {
    site.routes['/latin'] = (response) async {
      response.headers.contentType = ContentType('text', 'html');
      response.add(
        latin1.encode('<meta charset="iso-8859-1"><title>Café</title>'),
      );
    };
    expect((await _fetcher().fetch(site.url('/latin')))!.title, 'Café');
  });
}
