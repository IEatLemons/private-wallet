import 'dart:convert';
import 'dart:typed_data';
import 'package:web3dart/crypto.dart' as ec;
import '../lib/engine.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void main() {
  final sources = materialsFromMnemonic(
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about',
  );
  final vectors = <Map<String, Object?>>[];
  for (final coin in [60, 195]) {
    final base = "m/44'/$coin'/0'/0";
    for (var i = 0; i < 3; i++) {
      final child = sources.single.root.derivePath('$base/$i');
      final addresses = addressesForPublicKey(child.publicKey);
      vectors.add({'coin': coin, 'index': i, ...addresses});
    }
  }
  final first = vectors.first;
  check(
    first['standard_evm'] == '0x9858effd232b4033e47d90003d41ec34ecaeda94',
    'BIP44 standard vector',
  );
  check(
    first['legacy_tron'] == 'TNNrLX8qUY6pYY29Wyh7bWCLZnuic39qjr',
    'Legacy vector',
  );
  final targets = [
    Target(
      'bsc',
      first['standard_evm'] as String,
      targetBytes(first['standard_evm'] as String),
    ),
    Target(
      'tron',
      first['standard_tron'] as String,
      targetBytes(first['standard_tron'] as String),
    ),
    Target(
      'tron',
      first['legacy_tron'] as String,
      targetBytes(first['legacy_tron'] as String),
    ),
  ];
  final options = Options()
    ..mode = 'index'
    ..endAccount = 2;
  final engine = Engine(options, sources, targets);
  final matches = engine.check(0);
  check(
    matches.length == 3,
    'One candidate matches multiple chains and legacy',
  );
  check(
    matches
            .where((m) => m.public['standard_address_matches_target'] == true)
            .length ==
        2,
    'Legacy never counts as standard',
  );
  check(engine.check(1).isEmpty, 'Other index does not match');
  final match = matches.first;
  final message = Uint8List(32);
  final signature = ec.sign(message, ec.hexToBytes(match.privateKey));
  check(
    hex(ec.keccak256(ec.ecRecover(message, signature)).sublist(12)) ==
        hex(targets.first.bytes),
    'Recovered key signs for standard address',
  );
  final changed = Engine(
    Options()
      ..mode = 'index'
      ..basePath = "m/44'/195'/0'/0",
    sources,
    targets,
  );
  check(
    engine.fingerprint != changed.fingerprint,
    'Fingerprint binds base path',
  );
  final moreRange = Engine(
    Options()
      ..mode = 'index'
      ..endAccount = 100
      ..cpuPercent = 10,
    sources,
    targets,
  );
  check(
    engine.fingerprint == moreRange.fingerprint,
    'CPU and range expansion keep fingerprint',
  );
  final accounts = Engine(Options()..endAccount = 0, sources, targets);
  check(accounts.familyCount == 18, 'Historical families preserved');
  final accountMatches = [
    for (var i = 0; i < accounts.endCursor; i++) ...accounts.check(i),
  ];
  check(accountMatches.length == 3, 'Account mode standard and legacy');
  print(jsonEncode(vectors));
}
