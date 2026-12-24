import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Salted PBKDF2-HMAC-SHA256 password hashing for local user credentials.
/// Stored format: `pbkdf2_sha256$<iterations>$<saltBase64>$<hashBase64>`.
abstract final class PasswordHasher {
  static const int iterations = 10000;
  static const int _keyLength = 32;

  static String hash(String password, {String? salt}) {
    final String saltValue = salt ?? _newSalt();
    final List<int> derived = _derive(
      utf8.encode(password),
      base64.decode(saltValue),
      iterations,
      _keyLength,
    );
    return 'pbkdf2_sha256\$$iterations\$$saltValue\$${base64.encode(derived)}';
  }

  static bool verify(String password, String encoded) {
    final List<String> parts = encoded.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') return false;
    final int? rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds <= 0) return false;
    try {
      final List<int> salt = base64.decode(parts[2]);
      final List<int> expected = base64.decode(parts[3]);
      final List<int> actual = _derive(
        utf8.encode(password),
        salt,
        rounds,
        expected.length,
      );
      return _constantTimeEquals(actual, expected);
    } on FormatException {
      return false;
    }
  }

  static String _newSalt() {
    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64.encode(bytes);
  }

  static List<int> _derive(
    List<int> password,
    List<int> salt,
    int rounds,
    int length,
  ) {
    final Hmac hmac = Hmac(sha256, password);
    final BytesBuilder output = BytesBuilder();
    final int blocks = (length / 32).ceil();
    for (int block = 1; block <= blocks; block++) {
      final List<int> input = <int>[
        ...salt,
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      List<int> u = hmac.convert(input).bytes;
      final List<int> accumulator = List<int>.from(u);
      for (int round = 1; round < rounds; round++) {
        u = hmac.convert(u).bytes;
        for (int i = 0; i < accumulator.length; i++) {
          accumulator[i] ^= u[i];
        }
      }
      output.add(accumulator);
    }
    return output.toBytes().sublist(0, length);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
