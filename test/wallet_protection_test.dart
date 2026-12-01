import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_wallet/wallet_core.dart';

import 'network_management_test.dart' show RpcFixture, start, tap;

const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
const _password = 'synthetic-test-password';

class _MemoryStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

Matcher _protectionError(WalletProtectionError error) => throwsA(
  isA<WalletProtectedException>().having((e) => e.error, 'error', error),
);

Uint8List _seed(String base32) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  var bits = 0, value = 0;
  final bytes = <int>[];
  for (final c in base32.split('')) {
    value = value * 32 + alphabet.indexOf(c);
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      bytes.add(value >> bits);
      value &= (1 << bits) - 1;
    }
  }
  return Uint8List.fromList(bytes);
}

void main() {
  testWidgets('authorized recovery phrase can be copied while hidden', (
    tester,
  ) async {
    final store = _MemoryStore();
    store.values[WalletVault.mnemonicKey] = _phrase;
    store.values[WalletVault.appPreferencesKey] = '{"language":"en"}';
    final vault = WalletVault(store: store, requirePassword: true);
    late Uint8List seed;
    await tester.runAsync(() async {
      await vault.setUpProtection(_password);
      final protection = vault.protection!;
      final enrollment = protection.newEnrollment();
      seed = _seed(enrollment.secret);
      final step = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      await protection.bindFactor(
        enrollment,
        _password,
        walletTotpCode(seed, step - 1),
      );
    });

    final group = (await vault.loadPortfolio()).groups.single;
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await start(tester, vault, RpcFixture());
    await tap(tester, find.byKey(const ValueKey('wallet-nav-wallets')));
    await tap(tester, find.byKey(ValueKey('manage-wallet-${group.id}')));
    await tap(tester, find.byKey(ValueKey('export-wallet-${group.id}')));
    final phrase = find.byWidgetPredicate(
      (widget) => widget is SelectableText && widget.data == _phrase,
    );
    expect(phrase, findsNothing);
    expect(find.text('Copy recovery phrase'), findsNothing);
    expect(copied, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('wallet-password-field')),
      _password,
    );
    final step = DateTime.now().millisecondsSinceEpoch ~/ 30000;
    await tester.enterText(
      find.byKey(const ValueKey('wallet-code-field')),
      walletTotpCode(seed, step),
    );
    await tester.tap(find.byKey(const ValueKey('wallet-verify-submit')));
    final copy = find.text('Copy recovery phrase');
    final stopwatch = Stopwatch()..start();
    while (copy.evaluate().isEmpty &&
        stopwatch.elapsed < const Duration(seconds: 20)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    expect(find.text('Secret hidden'), findsOneWidget);
    expect(phrase, findsNothing);

    await tap(tester, copy);
    expect(copied == _phrase, isTrue);
    expect(find.text('Recovery phrase copied'), findsOneWidget);
    expect(phrase, findsNothing);

    await tap(tester, find.text('Show'));
    expect(phrase, findsOneWidget);
    await tap(tester, find.text('Hide'));
    expect(phrase, findsNothing);
    await tap(tester, find.text('Close'));
    expect(copy, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('RFC 6238 SHA1 vector is truncated to six digits', () {
    expect(
      walletTotpCode(
        Uint8List.fromList(utf8.encode('12345678901234567890')),
        1,
      ),
      '287082',
    );
  });

  test(
    'encrypts a legacy wallet and rejects stale authorization after lock',
    () async {
      final store = _MemoryStore();
      final legacy = WalletVault(store: store);
      final expected = await legacy.importWallet(_phrase);
      final vault = WalletVault(store: store, requirePassword: true);
      await vault.protection!.load();
      await vault.setUpProtection(_password);
      expect(store.values[WalletVault.walletBookKey], isNull);
      expect(
        store.values.values.any((value) => value.contains(_phrase)),
        isFalse,
      );
      expect(
        (await vault.loadWallet())?.checksumAddress,
        expected.checksumAddress,
      );

      final approval = await vault.protection!.authorize(
        _password,
        WalletApprovalPurpose.transfer,
        'reviewed transfer',
      );
      vault.protection!.consume(
        approval,
        WalletApprovalPurpose.transfer,
        'reviewed transfer',
      );
      expect(
        () => vault.protection!.consume(
          approval,
          WalletApprovalPurpose.transfer,
          'reviewed transfer',
        ),
        _protectionError(WalletProtectionError.locked),
      );
      await vault.protection!.lock();
      await expectLater(
        vault.loadWallet(),
        _protectionError(WalletProtectionError.locked),
      );

      final restarted = WalletVault(store: store, requirePassword: true);
      final protection = restarted.protection!;
      await protection.load();
      await expectLater(
        protection.unlock('different-test-password'),
        _protectionError(WalletProtectionError.password),
      );
      await protection.unlock(_password);
      expect(
        (await restarted.loadWallet())?.checksumAddress,
        expected.checksumAddress,
      );
      expect(
        () => protection.checkSession(approval),
        _protectionError(WalletProtectionError.locked),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'TOTP is one-use and recovery codes can only rebind the factor',
    () async {
      final vault = WalletVault(store: _MemoryStore(), requirePassword: true);
      await vault.setUpProtection(_password);
      final protection = vault.protection!;
      final enrollment = protection.newEnrollment();
      final seed = _seed(enrollment.secret);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      final codes = await protection.bindFactor(
        enrollment,
        _password,
        walletTotpCode(seed, now),
      );
      final code = walletTotpCode(seed, now + 1);
      final approval = await protection.authorize(
        _password,
        WalletApprovalPurpose.export,
        'wallet',
        code: code,
      );
      expect(
        () => protection.consume(
          approval,
          WalletApprovalPurpose.export,
          'another wallet',
        ),
        _protectionError(WalletProtectionError.locked),
      );
      protection.consume(approval, WalletApprovalPurpose.export, 'wallet');
      await expectLater(
        protection.authorize(
          _password,
          WalletApprovalPurpose.export,
          'another wallet',
          code: code,
        ),
        _protectionError(WalletProtectionError.replay),
      );
      expect(codes.toSet(), hasLength(10));
      await protection.recoverFactor(_password, codes.first);
      expect(protection.rebindRequired, isTrue);
      expect(
        () => protection.checkSession(approval),
        _protectionError(WalletProtectionError.locked),
      );
      await expectLater(
        protection.authorize(
          _password,
          WalletApprovalPurpose.export,
          'wallet',
          code: code,
        ),
        _protectionError(WalletProtectionError.code),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
