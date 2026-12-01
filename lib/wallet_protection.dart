part of 'wallet_core.dart';

enum WalletProtectionError {
  password,
  passwordLength,
  locked,
  code,
  replay,
  retry,
  storage,
}

class WalletProtectedException implements Exception {
  const WalletProtectedException(this.error);

  final WalletProtectionError error;
}

enum WalletApprovalPurpose { transfer, sweep, export, configure }

/// A one-use authorization for one reviewed operation in the current session.
class WalletApproval {
  WalletApproval._(this._session, this._purpose, this._intent);

  final Object _session;
  final WalletApprovalPurpose _purpose;
  final String _intent;
  final DateTime _expires = DateTime.now().add(const Duration(minutes: 2));
  bool _used = false;
}

class WalletFactorEnrollment {
  const WalletFactorEnrollment._(this.secret, this._seed, this._session);

  final String secret;
  final Uint8List _seed;
  final Object _session;

  Uri get uri => Uri(
    scheme: 'otpauth',
    host: 'totp',
    path: '/Asterkeel Wallet',
    queryParameters: {
      'secret': secret,
      'issuer': 'Asterkeel Wallet',
      'algorithm': 'SHA1',
      'digits': '6',
      'period': '30',
    },
  );
}

class WalletProtection {
  WalletProtection._(this._store, this._native);
  static const _envelope = 'stone_wallet.security.v1.envelope';
  static const _factor = 'stone_wallet.security.v1.factor';
  static const _attempts = 'stone_wallet.security.v1.attempts';
  static const _record = 'stone_wallet.security.v1.';
  static const _legacy = [
    WalletVault.walletBookKey,
    WalletVault.mnemonicKey,
    WalletVault.privateKeyWalletsKey,
    WalletVault.recoveryTasksKey,
  ];

  final SecretStore _store;
  final MethodChannel? _native;
  Uint8List? _key;
  Object _session = Object();
  Future<void> _tail = Future.value();
  bool _configured = false;
  bool _hasFactor = false;
  bool _rebindRequired = false;
  bool _legacyCopies = false;
  int _failures = 0;
  DateTime? _retryAfter;

  bool get configured => _configured;
  bool get unlocked => _key != null;
  bool get hasFactor => _hasFactor;
  bool get rebindRequired => _rebindRequired;
  bool get hasLegacyCopies => _legacyCopies;

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> load() async {
    _configured = await _store.read(_envelope) != null;
    if (await _store.read(_attempts) case final record?) {
      final data = Map<String, Object?>.from(jsonDecode(record) as Map);
      _failures = min(11, max(0, data['count'] as int));
      final deadline = data['retryAfter'] as int?;
      _retryAfter = deadline == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(deadline);
    }
  }

  Future<void> enroll(String password) => _serialize(() async {
    if (_configured || await _store.read(_envelope) != null) {
      throw const WalletProtectedException(WalletProtectionError.storage);
    }
    _checkLength(password);
    final key = _random(32);
    final salt = _random(16);
    final wrapping = await _passwordKey(password, salt);
    try {
      final envelope = jsonEncode({
        'v': 1,
        'salt': base64Encode(salt),
        'key': _seal(wrapping, key, _envelope),
      });
      if (_native case final native?) {
        await native.invokeMethod<void>('security.enroll', {
          'key': key,
          'envelope': envelope,
        });
      } else {
        for (final name in _legacy) {
          final value = await _store.read(name);
          if (value != null) {
            await _store.write(
              '$_record$name',
              _seal(key, utf8.encode(value), name),
            );
            final check = await _store.read('$_record$name');
            if (check == null ||
                utf8.decode(_open(key, check, name)) != value) {
              throw const WalletProtectedException(
                WalletProtectionError.storage,
              );
            }
          }
        }
        await _store.write(_envelope, envelope);
      }
      _configured = true;
      _key = Uint8List.fromList(key);
      await _cleanLegacy();
    } finally {
      _erase(key);
      _erase(wrapping);
    }
  });

  Future<void> unlock(String password) => _serialize(() async {
    final session = _session;
    final key = await _unwrap(password);
    try {
      await _native?.invokeMethod<void>('security.unlock', {'key': key});
      final factor = await _readFactor(key);
      if (session != _session) {
        await _native?.invokeMethod<void>('security.lock');
        throw const WalletProtectedException(WalletProtectionError.locked);
      }
      final old = _key;
      _key = Uint8List.fromList(key);
      if (old != null) _erase(old);
      _hasFactor = factor['seed'] is String;
      _rebindRequired = factor['rebind'] == true;
      await _cleanLegacy();
      if (!_hasFactor) await _resetAttempts();
    } finally {
      _erase(key);
    }
  });

  Future<void> lock() {
    _session = Object();
    final key = _key;
    _key = null;
    if (key != null) _erase(key);
    return _serialize(() async {
      await _native?.invokeMethod<void>('security.lock');
    });
  }

  Future<void> changePassword(String current, String next, {String? code}) =>
      _serialize(() async {
        _checkLength(next);
        final key = await _verify(current, code, requiresFactor: _hasFactor);
        final salt = _random(16);
        final wrapping = await _passwordKey(next, salt);
        try {
          _requireSessionKey();
          await _store.write(
            _envelope,
            jsonEncode({
              'v': 1,
              'salt': base64Encode(salt),
              'key': _seal(wrapping, key, _envelope),
            }),
          );
          _session = Object();
        } finally {
          _erase(key);
          _erase(wrapping);
        }
      });

  Future<WalletApproval> authorize(
    String password,
    WalletApprovalPurpose purpose,
    String intent, {
    String? code,
  }) => _serialize(() async {
    final session = _session;
    final key = await _verify(
      password,
      code,
      requiresFactor: purpose != WalletApprovalPurpose.transfer,
    );
    _erase(key);
    if (session != _session) {
      throw const WalletProtectedException(WalletProtectionError.locked);
    }
    return WalletApproval._(session, purpose, intent);
  });

  void consume(
    WalletApproval? approval,
    WalletApprovalPurpose purpose,
    String intent,
  ) {
    _requireSessionKey();
    if (approval == null ||
        approval._used ||
        approval._session != _session ||
        approval._purpose != purpose ||
        approval._intent != intent ||
        DateTime.now().isAfter(approval._expires)) {
      throw const WalletProtectedException(WalletProtectionError.locked);
    }
    approval._used = true;
  }

  /// Call immediately before signing after any asynchronous confirmation work.
  void checkSession(WalletApproval? approval) {
    _requireSessionKey();
    if (approval == null || !approval._used || approval._session != _session) {
      throw const WalletProtectedException(WalletProtectionError.locked);
    }
  }

  WalletFactorEnrollment newEnrollment() {
    _requireSessionKey();
    final seed = _random(20);
    return WalletFactorEnrollment._(_base32(seed), seed, _session);
  }

  Future<List<String>> bindFactor(
    WalletFactorEnrollment enrollment,
    String password,
    String newCode, {
    String? currentCode,
  }) => _serialize(() async {
    if (_session != enrollment._session) {
      throw const WalletProtectedException(WalletProtectionError.locked);
    }
    final key = await _verify(
      password,
      currentCode,
      requiresFactor: _hasFactor,
    );
    try {
      final step = _matchStep(enrollment._seed, newCode);
      if (step == null) {
        await _failed();
        throw const WalletProtectedException(WalletProtectionError.code);
      }
      final codes = List.generate(10, (_) => _base32(_random(16)));
      if (_session != enrollment._session) {
        throw const WalletProtectedException(WalletProtectionError.locked);
      }
      await _saveFactor(key, {
        'seed': base64Encode(enrollment._seed),
        'last': step,
        'recovery': codes.map(_recoveryHash).toList(),
      });
      _erase(enrollment._seed);
      _hasFactor = true;
      _rebindRequired = false;
      await _resetAttempts();
      return codes;
    } finally {
      _erase(key);
    }
  });

  Future<void> recoverFactor(String password, String recoveryCode) =>
      _serialize(() async {
        _requireSessionKey();
        final key = await _unwrap(password);
        try {
          final factor = await _readFactor(key);
          final codes = (factor['recovery'] as List?)?.cast<String>() ?? [];
          if (!codes.any(
            (code) => _equal(
              utf8.encode(code),
              utf8.encode(_recoveryHash(recoveryCode)),
            ),
          )) {
            await _failed();
            throw const WalletProtectedException(WalletProtectionError.code);
          }
          _requireSessionKey();
          await _saveFactor(key, {'rebind': true});
          _hasFactor = false;
          _rebindRequired = true;
          _session = Object();
          await _resetAttempts();
        } finally {
          _erase(key);
        }
      });

  Future<String?> readRecord(String name) async {
    if (!_configured) return _store.read(name);
    final key = _requireSessionKey();
    final sealed = await _store.read('$_record$name');
    _requireSessionKey();
    return sealed == null ? null : utf8.decode(_open(key, sealed, name));
  }

  Future<void> writeRecord(String name, String value) {
    if (!_configured) return _store.write(name, value);
    return _store.write(
      '$_record$name',
      _seal(_requireSessionKey(), utf8.encode(value), name),
    );
  }

  Uint8List _requireSessionKey() =>
      _key ??
      (throw const WalletProtectedException(WalletProtectionError.locked));

  Future<void> _cleanLegacy() async {
    try {
      if (_native case final native?) {
        _legacyCopies =
            await native.invokeMethod<bool>('security.cleanLegacy') != true;
      } else {
        for (final name in _legacy) {
          await _store.delete(name);
        }
        _legacyCopies = false;
      }
    } catch (_) {
      // Access to an independently protected legacy item may be denied by the OS.
      _legacyCopies = true;
    }
  }

  Future<Uint8List> _verify(
    String password,
    String? code, {
    required bool requiresFactor,
  }) async {
    _requireSessionKey();
    final key = await _unwrap(password);
    try {
      final factor = await _readFactor(key);
      if (requiresFactor) {
        final seed = factor['seed'];
        final step = seed is String
            ? _matchStep(base64Decode(seed), code ?? '')
            : null;
        if (step == null) {
          await _failed();
          throw const WalletProtectedException(WalletProtectionError.code);
        }
        if (step <= (factor['last'] as int? ?? -1)) {
          throw const WalletProtectedException(WalletProtectionError.replay);
        }
        _requireSessionKey();
        await _saveFactor(key, {...factor, 'last': step});
        await _resetAttempts();
      } else if (code == null || code.isEmpty) {
        // With a configured factor keep failed-code throttling across password-only checks.
        if (!_hasFactor) await _resetAttempts();
      }
      return key;
    } catch (_) {
      _erase(key);
      rethrow;
    }
  }

  Future<Uint8List> _unwrap(String password) async {
    final retry = _retryAfter;
    if (retry != null && DateTime.now().isBefore(retry)) {
      throw const WalletProtectedException(WalletProtectionError.retry);
    }
    final raw = await _store.read(_envelope);
    if (raw == null) {
      throw const WalletProtectedException(WalletProtectionError.storage);
    }
    final meta = jsonDecode(raw) as Map;
    if (meta['v'] != 1) {
      throw const WalletProtectedException(WalletProtectionError.storage);
    }
    final wrapping = await _passwordKey(
      password,
      base64Decode(meta['salt'] as String),
    );
    try {
      return _open(wrapping, meta['key'] as String, _envelope);
    } catch (_) {
      await _failed();
      throw const WalletProtectedException(WalletProtectionError.password);
    } finally {
      _erase(wrapping);
    }
  }

  Future<void> _failed() async {
    _failures = min(11, _failures + 1);
    if (_failures >= 5) {
      final seconds = min(300, 5 * (1 << min(6, _failures - 5)));
      _retryAfter = DateTime.now().add(Duration(seconds: seconds));
    }
    await _store.write(
      _attempts,
      jsonEncode({
        'count': _failures,
        'retryAfter': _retryAfter?.millisecondsSinceEpoch,
      }),
    );
  }

  Future<void> _resetAttempts() async {
    if (_failures == 0 && _retryAfter == null) return;
    await _store.delete(_attempts);
    _failures = 0;
    _retryAfter = null;
  }

  Future<Map<String, Object?>> _readFactor(Uint8List key) async {
    final record = await _store.read(_factor);
    return record == null
        ? {}
        : Map<String, Object?>.from(
            jsonDecode(utf8.decode(_open(key, record, _factor))) as Map,
          );
  }

  Future<void> _saveFactor(Uint8List key, Map<String, Object?> value) => _store
      .write(_factor, _seal(key, utf8.encode(jsonEncode(value)), _factor));

  static void _checkLength(String password) {
    if (password.runes.length < 12 || password.runes.length > 256) {
      throw const WalletProtectedException(
        WalletProtectionError.passwordLength,
      );
    }
  }

  static Future<Uint8List> _passwordKey(String password, Uint8List salt) =>
      Isolate.run(() {
        final bytes = Uint8List.fromList(utf8.encode(password));
        final key = Uint8List(32);
        try {
          final argon = Argon2BytesGenerator()
            ..init(
              Argon2Parameters(
                Argon2Parameters.ARGON2_id,
                salt,
                desiredKeyLength: 32,
                iterations: 3,
                memory: 65536,
                lanes: 4,
              ),
            );
          argon.deriveKey(bytes, 0, key, 0);
          return key;
        } finally {
          _erase(bytes);
        }
      });

  static String _seal(Uint8List key, List<int> value, String context) {
    final nonce = _random(12);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(
          KeyParameter(key),
          128,
          nonce,
          Uint8List.fromList(utf8.encode(context)),
        ),
      );
    return base64Encode([
      ...nonce,
      ...cipher.process(Uint8List.fromList(value)),
    ]);
  }

  static Uint8List _open(Uint8List key, String encoded, String context) {
    final data = base64Decode(encoded);
    if (data.length < 28) throw const FormatException();
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(
          KeyParameter(key),
          128,
          Uint8List.sublistView(data, 0, 12),
          Uint8List.fromList(utf8.encode(context)),
        ),
      );
    return cipher.process(Uint8List.sublistView(data, 12));
  }

  static int? _matchStep(Uint8List seed, String code) {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) return null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
    for (final step in [now, now - 1, now + 1]) {
      if (_equal(utf8.encode(walletTotpCode(seed, step)), utf8.encode(code))) {
        return step;
      }
    }
    return null;
  }

  static String _recoveryHash(String code) => hashes.sha256
      .convert(utf8.encode(code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '')))
      .toString();

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }

  static Uint8List _random(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }

  static void _erase(Uint8List bytes) => bytes.fillRange(0, bytes.length, 0);

  static String _base32(Uint8List bytes) {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    final result = StringBuffer();
    var value = 0, bits = 0;
    for (final byte in bytes) {
      value = (value << 8) | byte;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        result.write(alphabet[(value >> bits) & 31]);
      }
      value &= (1 << bits) - 1;
    }
    if (bits > 0) result.write(alphabet[(value << (5 - bits)) & 31]);
    return result.toString();
  }
}

/// Generates an RFC 6238 SHA-1 code for a 30-second counter.
String walletTotpCode(Uint8List seed, int counter) {
  final counterBytes = ByteData(8)..setUint64(0, counter);
  final digest = hashes.Hmac(
    hashes.sha1,
    seed,
  ).convert(counterBytes.buffer.asUint8List()).bytes;
  final start = digest.last & 15;
  final value =
      ((digest[start] & 127) << 24) |
      (digest[start + 1] << 16) |
      (digest[start + 2] << 8) |
      digest[start + 3];
  return (value % 1000000).toString().padLeft(6, '0');
}
