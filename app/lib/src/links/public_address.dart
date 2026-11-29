import 'dart:io';
import 'dart:typed_data';

/// Whether [address] is on the public internet: not this device, the local
/// network, a carrier's shared space, or a range kept for documentation,
/// benchmarks, multicast, or later use. A Link card is never taken from an
/// address that is not.
///
/// An IPv6 address that carries an IPv4 one (mapped, compatible, NAT64, or
/// 6to4) is judged by the IPv4 address it carries.
bool isPublicAddress(InternetAddress address) => switch (address.type) {
  InternetAddressType.IPv4 => _publicV4(address.rawAddress),
  InternetAddressType.IPv6 => _publicV6(address.rawAddress),
  _ => false,
};

bool _publicV4(Uint8List b) {
  final [a, c, d, _] = b;
  return !(a == 0 || // "this" network
      a == 10 || // private
      (a == 100 && c >= 64 && c <= 127) || // carrier-grade NAT
      a == 127 || // loopback
      (a == 169 && c == 254) || // link-local
      (a == 172 && c >= 16 && c <= 31) || // private
      (a == 192 && c == 0 && d == 0) || // IETF protocol assignments
      (a == 192 && c == 0 && d == 2) || // documentation
      (a == 192 && c == 88 && d == 99) || // 6to4 relay anycast
      (a == 192 && c == 168) || // private
      (a == 198 && (c == 18 || c == 19)) || // benchmarking
      (a == 198 && c == 51 && d == 100) || // documentation
      (a == 203 && c == 0 && d == 113) || // documentation
      a >= 224); // multicast, reserved, broadcast
}

bool _publicV6(Uint8List b) {
  bool zeros(int from, int to) {
    for (var i = from; i < to; i++) {
      if (b[i] != 0) return false;
    }
    return true;
  }

  Uint8List v4(int at) => Uint8List.sublistView(b, at, at + 4);

  // ::ffff:a.b.c.d, IPv4-mapped.
  if (zeros(0, 10) && b[10] == 0xff && b[11] == 0xff) return _publicV4(v4(12));
  // ::a.b.c.d, IPv4-compatible, and :: and ::1 among them.
  if (zeros(0, 12)) return _publicV4(v4(12));
  // 64:ff9b::a.b.c.d and 64:ff9b:1::/48, NAT64.
  if (b[0] == 0x00 && b[1] == 0x64 && b[2] == 0xff && b[3] == 0x9b) {
    return _publicV4(v4(12));
  }
  // 2002:a.b.c.d::/48, 6to4.
  if (b[0] == 0x20 && b[1] == 0x02) return _publicV4(v4(2));

  final first = b[0];
  final second = b[1];
  return !((first & 0xfe) == 0xfc || // unique local, fc00::/7
      (first == 0xfe && (second & 0xc0) == 0x80) || // link-local, fe80::/10
      (first == 0xfe && (second & 0xc0) == 0xc0) || // site-local, fec0::/10
      first == 0xff || // multicast
      (first == 0x01 && second == 0x00 && zeros(2, 8)) || // discard, 100::/64
      (first == 0x20 && second == 0x01 && zeros(2, 4)) || // Teredo, 2001::/32
      (first == 0x20 &&
          second == 0x01 &&
          b[2] == 0x0d &&
          b[3] == 0xb8) || // documentation
      (first & 0xe0) != 0x20); // outside 2000::/3, the global unicast space
}
