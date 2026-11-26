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

  test(
    'a quiet update suppresses unlock and retry prompts until its deadline',
    () async {
      final quiet = MacWalletSecretStore(
        quietUntil: DateTime.now()
            .toUtc()
            .add(const Duration(days: 1))
            .toIso8601String(),
      );
      const expired = MacWalletSecretStore(quietUntil: '2000-01-01T00:00:00Z');
      final requests = <bool>[];
      var masterLocked = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        requests.add((call.arguments as Map)['authorize'] as bool);
        if (masterLocked) throw PlatformException(code: 'wallet_keychain');
        return {
          'pending': ['stone_wallet.test'],
          'can_authorize': true,
          'wallet_available': true,
          'omni_available': true,
        };
      });
      expect((await quiet.status(authorize: true)).canAuthorize, false);
      expect(
        (await quiet.status(retry: true, authorize: true)).canAuthorize,
        false,
      );
      masterLocked = true;
      await expectLater(
        quiet.status(authorize: true),
        throwsA(
          isA<WalletInputException>().having(
            (e) => e.code,
            'code',
            MessageCode.walletKeychainQuiet,
          ),
        ),
      );
      masterLocked = false;
      expect((await expired.status(authorize: true)).canAuthorize, true);
      expect(requests, [false, false, false, true]);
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

  testWidgets(
    'an existing wallet opens while its old OmniVault settings await approval',
    (tester) async {
      final values = <String, String>{
        WalletVault.mnemonicKey:
            'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about',
      };
      bool checked = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = call.arguments as Map;
        if (call.method == 'storage.status' || call.method == 'storage.retry') {
          if (call.method == 'storage.retry') {
            expect(args['authorize'], false);
            checked = true;
          }
          return {
            'pending': checked
                ? []
                : List.generate(24, (i) => 'stone_wallet.v1.omni_refill.$i'),
            'can_authorize': false,
            'wallet_available': true,
            'omni_available': checked,
          };
        }
        final key = args['key'] as String;
        if (call.method == 'storage.read') {
          if (!checked && key == WalletVault.networkConfigsKey) {
            throw PlatformException(code: 'wallet_legacy_pending');
          }
          return values[key];
        }
        if (call.method == 'storage.write') {
          values[key] = args['value'] as String;
        }
        if (call.method == 'storage.delete') values.remove(key);
        return null;
      });
      await tester.pumpWidget(
        StoneWalletApp(
          vault: WalletVault(store: native, useMacWalletDatabase: false),
          quoteService: TestQuoteService(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AssetsPage), findsOneWidget);
      expect(
        tester.widget<WalletShell>(find.byType(WalletShell)).omniAvailable,
        false,
      );
      await tester.tap(find.widgetWithText(TextButton, '迁移旧版钱包资料'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '重新检查'));
      await tester.pumpAndSettle();
      expect(checked, true);
      expect(find.byType(AssetsPage), findsOneWidget);
      expect(
        tester.widget<WalletShell>(find.byType(WalletShell)).omniAvailable,
        true,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
