import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_wallet/main.dart';
import 'package:stone_wallet/wallet_core.dart';

import 'asset_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('asterkeel/wallet_database');
  const plugin = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const native = MacWalletSecretStore();

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(plugin, null);
  });

  test(
    'macOS settings and backup state reuse the native wallet store',
    () async {
      final values = <String, String>{};
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        final args = call.arguments as Map;
        switch (call.method) {
          case 'storage.status':
            return {'pending': [], 'can_authorize': false};
          case 'storage.write':
            values[args['key'] as String] = args['value'] as String;
            return null;
          case 'storage.read':
            return values[args['key']];
          case 'storage.delete':
            values.remove(args['key']);
            return null;
        }
        throw UnsupportedError(call.method);
      });
      final store = Platform.isMacOS ? FlutterSecretStore() : native;
      expect(store, isA<MacWalletSecretStore>());
      final vault = WalletVault(store: store);
      expect((await vault.prepareLocalStorage()).pending, isEmpty);
      await vault.writeAppPreferences('synthetic-prefs');
      expect(await vault.readAppPreferences(), 'synthetic-prefs');
      const marker = 'stone_wallet.test.backup';
      await store.write(marker, '');
      expect(await native.read(marker), '');
      await store.delete(marker);
      await store.delete(marker);
      expect(await store.read(marker), isNull);
      expect(calls.where((method) => method == 'storage.status'), hasLength(1));
    },
  );

  test(
    'the native bridge reports an unavailable key without secret details',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(
          code: 'wallet_keychain',
          details: 'native diagnostic',
        );
      });
      await expectLater(
        native.status(),
        throwsA(
          isA<WalletInputException>()
              .having((e) => e.code, 'code', MessageCode.walletUnlockRequired)
              .having(
                (e) => e.toString(),
                'message',
                isNot(contains('native diagnostic')),
              ),
        ),
      );
    },
  );

  test(
    'other platform stores retain their permission error handling',
    () async {
      messenger.setMockMethodCallHandler(plugin, (_) async {
        throw PlatformException(code: 'security result', details: -34018);
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final store = FlutterSecretStore(const FlutterSecureStorage());
      for (final operation in [
        () => store.read('test'),
        () => store.write('test', 'synthetic'),
        () => store.delete('test'),
      ]) {
        await expectLater(
          operation(),
          throwsA(
            isA<WalletInputException>().having(
              (e) => e.code,
              'code',
              MessageCode.msgCannotAccessKeychainQuitRebuildAndRunThe,
            ),
          ),
        );
      }
    },
  );

  testWidgets('startup waits for old items and only requests access once', (
    tester,
  ) async {
    var remaining = 2;
    final requests = <bool>[];
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'storage.status' || call.method == 'storage.retry') {
        requests.add((call.arguments as Map)['authorize'] as bool);
        if (call.method == 'storage.retry') remaining--;
        return {
          'pending': List.generate(
            remaining,
            (i) => 'stone_wallet.test.item_$i',
          ),
          'can_authorize': false,
        };
      }
      expect(remaining, 0);
      return null;
    });
    await tester.pumpWidget(
      StoneWalletApp(
        vault: WalletVault(store: native, useMacWalletDatabase: false),
        quoteService: TestQuoteService(),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, ['storage.status']);
    expect(find.byType(WalletShell), findsNothing);
    expect(requests, [true]);
    await tester.tap(find.widgetWithText(FilledButton, '重新检查'));
    await tester.pumpAndSettle();
    expect(requests, [true, false]);
    expect(find.byType(WalletShell), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, '重新检查'));
    await tester.pumpAndSettle();
    expect(requests, [true, false, false]);
    expect(find.byType(WalletShell), findsOneWidget);
    expect(calls, contains('storage.read'));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
