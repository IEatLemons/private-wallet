import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stone_wallet/wallet_core.dart';
import 'widget_test.dart' show MapSecretStore;
import 'platform_address_pool_maintenance_test.dart' show connection;

const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'historical pool seed signs its original index while remote-only addresses remain watch-only',
    () async {
      final c = connection(),
          old = WalletAccount.fromMnemonic(
            _phrase,
            evmPath: "m/44'/60'/2'/0/7",
            tronPath: "m/44'/195'/2'/0/7",
          );
      final other = WalletAccount.fromPrivateKey('2'.padLeft(64, '0'));
      final project = OmniPoolProject(
        connection: c,
        name: 'Project',
        platforms: [const OmniPoolPlatform('CARDPIE', 'CARDPIE')],
      );
      final store = MapSecretStore({
        'stone_wallet.v1.omni_projects': jsonEncode({
          'version': 1,
          'projects': [project.toJson()],
        }),
      });
      var wrongSeed = false;
      const channel = MethodChannel('asterkeel/wallet_database');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final a = Map<String, Object?>.from(call.arguments as Map? ?? {});
        switch (call.method) {
          case 'needsMigration':
            return false;
          case 'walletPage':
          case 'funds.list':
            return <Object?>[];
          case 'funds.get':
            return null;
          case 'pool.localPlatforms':
            return ['CARDPIE'];
          case 'pool.snapshot':
            return jsonEncode({
              'addresses': [
                {
                  'chain': 'bsc',
                  'address': old.checksumAddress,
                  'state': 'allocated',
                  'platform': 'CARDPIE',
                  'kind': 'address',
                  'owner': 'user:123',
                  'wallet_id': 'old-seed',
                  'batch_id': 'batch',
                },
                {
                  'chain': 'bsc',
                  'address': other.checksumAddress,
                  'state': 'allocated',
                  'platform': 'CARDPIE',
                  'kind': 'collection_order',
                  'owner': 'order:456',
                },
              ],
            });
          case 'funds.poolBatches':
            return [
              {
                'sequence': 1,
                'id': 'batch',
                'chain': 'bsc',
                'seed': 'old-seed',
                'first_index': 7,
                'service': c.service,
                'platform': 'CARDPIE',
                'payload': jsonEncode({
                  'addresses': [
                    {
                      'chain': 'bsc',
                      'address': old.checksumAddress,
                      'wallet_id': 'old-seed',
                    },
                  ],
                }),
              },
            ];
          case 'funds.poolSeed':
            expect(a['id'], 'old-seed');
            expect(a['service'], c.service);
            expect(a['platform'], 'CARDPIE');
            return wrongSeed
                ? 'test test test test test test test test test test test junk'
                : _phrase;
          default:
            throw StateError('Unexpected native method ${call.method}');
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final vault = WalletVault(store: store, useMacWalletDatabase: true),
          repo = FundRepository(vault, OmniAddressPools(vault));
      await repo.refreshSources();
      expect(repo.accounts, hasLength(2));
      final local = repo.accounts[fundAccountKey(56, old.checksumAddress)]!;
      expect(local.binding.project, c.service);
      expect(local.binding.platform, 'CARDPIE');
      expect(local.binding.purpose, FundPurpose.userDeposit);
      expect(local.collectionSource?.id, startsWith('pool:'));
      final csv = FundSource(
        id: 'wallet:imported',
        kind: 'wallet',
        label: 'CSV',
        chain: 56,
        address: local.address,
        reference: const {'entry': 'imported'},
      );
      expect(
        FundAccount(local.key, [csv], local.binding).collectionSource,
        isNull,
      );
      expect(
        FundAccount(local.key, [
          csv,
          ...local.sources,
        ], local.binding).collectionSource?.id,
        startsWith('pool:'),
      );
      expect(
        FundAccount(
          local.key,
          local.sources,
          FundBinding(
            project: local.binding.project,
            platform: 'another-platform',
            purpose: FundPurpose.userDeposit,
          ),
        ).collectionSource,
        isNull,
      );
      expect(
        (await repo.signingAccount(
          local,
          nativePoolOnly: true,
        )).checksumAddress,
        old.checksumAddress,
      );
      final remote = repo.accounts[fundAccountKey(56, other.checksumAddress)]!;
      expect(remote.signable, false);
      expect(remote.collectionSource, isNull);
      expect(remote.needsRelease, true);
      await expectLater(
        repo.signingAccount(remote),
        throwsA(
          isA<FundsException>().having((e) => e.code, 'code', 'cannot_sign'),
        ),
      );
      wrongSeed = true;
      await expectLater(
        repo.signingAccount(local),
        throwsA(
          isA<FundsException>().having((e) => e.code, 'code', 'key_mismatch'),
        ),
      );
    },
  );
}
