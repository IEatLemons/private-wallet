import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stone_wallet/wallet_core.dart';
import 'package:web3dart/crypto.dart' as ec;
import 'widget_test.dart' show MapSecretStore;
import 'tron_test.dart' show fields, headBlock;

final _owner = WalletAccount.fromPrivateKey('1'.padLeft(64, '0'));
final _sponsor = WalletAccount.fromPrivateKey('2'.padLeft(64, '0'));
final _recipient = WalletAccount.fromPrivateKey(
  '3'.padLeft(64, '0'),
).tronAddress;
final _merchant = WalletAccount.fromPrivateKey(
  '4'.padLeft(64, '0'),
).tronAddress;
final _token = builtinTokens.firstWhere(
  (t) => t.networkId == tronMainnetNetwork.id,
);
String _addressWord(String address) =>
    ec.bytesToHex(decodeTronAddress(address).sublist(1)).padLeft(64, '0');
Map<String, Object?> _config({bool onchain = false}) => {
  'enabled': true,
  'paymentMode': onchain ? 'onchain' : 'prepaid',
  'resources': ['ENERGY', 'BANDWIDTH'],
  'queryByClientRequestId': true,
  'headers': {'X-API-Key': r'${apiKey}'},
  'paymentAddresses': onchain ? [_merchant] : <String>[],
  'quote': {
    'method': 'POST',
    'url': 'https://resource.example/quote',
    'request': {
      'receiver': r'${receiver}',
      'resource': r'${resource}',
      'units': r'${units}',
      'duration': r'${duration}',
    },
    'fields': {
      'id': 'data.id',
      'units': 'data.units',
      'price': 'data.price',
      'expiresAt': 'data.expires',
      'paymentAddress': 'data.payment',
    },
  },
  'create': {
    'method': 'POST',
    'url': 'https://resource.example/create',
    'request': {
      'quote': r'${quoteId}',
      'receiver': r'${receiver}',
      'resource': r'${resource}',
      'units': r'${units}',
      'client': r'${clientRequestId}',
    },
    'fields': {'orderId': 'data.order', 'status': 'data.status'},
  },
  'query': {
    'method': 'GET',
    'url': 'https://resource.example/query',
    'request': {'order': r'${orderId}', 'client': r'${clientRequestId}'},
    'fields': {'orderId': 'data.order', 'status': 'data.status'},
  },
  'statusMap': {
    'ready': ['done'],
    'failed': ['failed'],
    'pending': ['pending'],
  },
};

class _TronFixture {
  final store = MapSecretStore({});
  late final vault = WalletVault(store: store);
  late final repository = FundRepository(vault, OmniAddressPools(vault));
  final delegated = <String, BigInt>{};
  final energy = <String, int>{},
      bandwidth = <String, int>{},
      energyUsed = <String, int>{},
      netUsed = <String, int>{};
  final txs = <String, Map<String, dynamic>>{},
      infos = <String, Map<String, dynamic>>{};
  final orders = <String, Map<String, Object?>>{};
  bool failFirstCreate = false, onchainRental = false, unknownStatus = false;
  void deliver(Map<String, Object?> order) {
    final units = int.parse(order['units'] as String);
    if (order['resource'] == 'ENERGY') {
      energy[_owner.tronAddress] = (energy[_owner.tronAddress] ?? 0) + units;
    } else {
      bandwidth[_owner.tronAddress] =
          (bandwidth[_owner.tronAddress] ?? 0) +
          (partialBandwidth ? 150 : units);
    }
  }

  int creates = 0, transferCount = 0, sourceFree = 0;
  bool partialBandwidth = false;
  final controlContracts = <Map<String, dynamic>>[];
  http.Response reply(Object? value) => http.Response(jsonEncode(value), 200);
  late final rpc = EvmNetworkService(
    network: tronMainnetNetwork,
    httpClient: MockClient((request) async {
      final path = request.url.pathSegments.last,
          b = jsonDecode(request.body) as Map;
      final address = b['address'] as String? ?? '';
      switch (path) {
        case 'getblockbynum':
          return reply({'blockID': TronNetworkService.genesisBlockId});
        case 'getnowblock':
          return reply(headBlock());
        case 'getaccount':
          return reply({
            'address': address,
            'balance': address == _owner.tronAddress ? 10000000 : 1000000000,
          });
        case 'getaccountresource':
          return reply({
            'EnergyLimit': energy[address] ?? 0,
            'EnergyUsed': energyUsed[address] ?? 0,
            'NetLimit': bandwidth[address] ?? 0,
            'NetUsed': netUsed[address] ?? 0,
            'freeNetLimit': address == _sponsor.tronAddress ? 5000 : sourceFree,
            'freeNetUsed': 0,
            'TotalEnergyWeight': 1000000,
            'TotalEnergyLimit': 1000000000,
            'TotalNetWeight': 1000000,
            'TotalNetLimit': 1000000000,
          });
        case 'getchainparameters':
          return reply({
            'chainParameter': [
              {'key': 'getEnergyFee', 'value': 100},
              {'key': 'getTransactionFee', 'value': 1000},
              {'key': 'getMaxFeeLimit', 'value': 1000000000},
              {
                'key': 'getCreateNewAccountFeeInSystemContract',
                'value': 1000000,
              },
              {'key': 'getCreateNewAccountBandwidthRate', 'value': 1},
              {'key': 'getCreateAccountFee', 'value': 100000},
            ],
          });
        case 'getcandelegatedmaxsize':
          return reply({'max_size': 1000000000});
        case 'getdelegatedresourcev2':
          return reply({
            'delegatedResource': [
              {
                'frozen_balance_for_energy':
                    (delegated['${b['fromAddress']}|${b['toAddress']}|ENERGY'] ??
                            BigInt.zero)
                        .toInt(),
                'frozen_balance_for_bandwidth':
                    (delegated['${b['fromAddress']}|${b['toAddress']}|BANDWIDTH'] ??
                            BigInt.zero)
                        .toInt(),
              },
            ],
          });
        case 'triggerconstantcontract':
          final function = b['function_selector'];
          final value = function == 'decimals()'
              ? BigInt.from(6)
              : function == 'balanceOf(address)'
              ? BigInt.from(1000000)
              : BigInt.one;
          return reply({
            'result': {'result': true},
            'constant_result': [value.toRadixString(16).padLeft(64, '0')],
            'energy_used': function == 'transfer(address,uint256)' ? 65000 : 0,
          });
        case 'broadcasttransaction':
          final hash = b['txID'] as String;
          expect(await repository.store.get('transaction', hash), isNotNull);
          txs[hash] = Map<String, dynamic>.from(b)
            ..['ret'] = [
              {'contractRet': 'SUCCESS'},
            ];
          final contract =
              ((b['raw_data'] as Map)['contract'] as List).single as Map;
          final value = Map<String, dynamic>.from(
            ((contract['parameter'] as Map)['value'] as Map),
          );
          final log = <Map<String, Object?>>[];
          if (contract['type'] == 'DelegateResourceContract' ||
              contract['type'] == 'UnDelegateResourceContract') {
            controlContracts.add(Map.from(contract));
            final owner = ec.bytesToHex(
              decodeTronAddress(_sponsor.tronAddress),
            );
            expect(value['owner_address'], owner);
            final resource = value['resource'] as String,
                receiver = _owner.tronAddress;
            final key = '${_sponsor.tronAddress}|$receiver|$resource';
            final amount = BigInt.from(value['balance'] as int),
                delta = contract['type'] == 'DelegateResourceContract'
                    ? amount
                    : -amount;
            delegated[key] = (delegated[key] ?? BigInt.zero) + delta;
            final capacity =
                (delta * BigInt.from(1000000000) ~/ BigInt.from(1000000000000))
                    .toInt();
            if (resource == 'ENERGY') {
              energy[receiver] = (energy[receiver] ?? 0) + capacity;
            } else {
              bandwidth[receiver] = (bandwidth[receiver] ?? 0) + capacity;
            }
            final decoded = fields(ec.hexToBytes(b['raw_data_hex'] as String));
            final contractBytes = fields(decoded[11] as List<int>);
            expect(
              contractBytes[1],
              BigInt.from(
                contract['type'] == 'DelegateResourceContract' ? 57 : 58,
              ),
            );
            final params = fields(
              fields(contractBytes[2] as List<int>)[2] as List<int>,
            );
            expect(params[3], amount);
            expect(params[4], decodeTronAddress(receiver));
            expect(
              params.containsKey(5),
              false,
              reason: 'Delegation must not lock the resource',
            );
          } else if (contract['type'] == 'TransferContract') {
            expect(
              value['to_address'],
              ec.bytesToHex(decodeTronAddress(_merchant)),
            );
            expect(value['amount'], 50000);
            final order = orders.values.firstWhere(
              (o) => o['status'] == 'pending',
            );
            order['status'] = 'done';
            deliver(order);
          } else if (contract['type'] == 'TriggerSmartContract') {
            transferCount++;
            expect(
              (energy[_owner.tronAddress] ?? 0) -
                  (energyUsed[_owner.tronAddress] ?? 0),
              greaterThanOrEqualTo(65000),
            );
            expect(
              (bandwidth[_owner.tronAddress] ?? 0) -
                  (netUsed[_owner.tronAddress] ?? 0),
              greaterThanOrEqualTo(350),
            );
            energyUsed[_owner.tronAddress] =
                (energyUsed[_owner.tronAddress] ?? 0) + 65000;
            netUsed[_owner.tronAddress] =
                (netUsed[_owner.tronAddress] ?? 0) + 350;
            log.add({
              'address': ec.bytesToHex(
                decodeTronAddress(_token.contract).sublist(1),
              ),
              'topics': [
                'ddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef',
                _addressWord(_owner.tronAddress),
                _addressWord(_recipient),
              ],
              'data': BigInt.from(1000000).toRadixString(16).padLeft(64, '0'),
            });
          }
          infos[hash] = {
            'id': hash,
            'blockNumber': 12345,
            'fee': 0,
            'receipt': {'result': 'SUCCESS'},
            'log': log,
          };
          return reply({'result': true, 'txid': hash});
        case 'gettransactionbyid':
          return reply(txs[b['value']] ?? {});
        case 'gettransactioninfobyid':
          return reply(infos[b['value']] ?? {});
        default:
          throw StateError('Unexpected TRON call $path');
      }
    }),
  );
  http.Client provider() => MockClient((request) async {
    expect(request.headers['X-API-Key'], 'synthetic-api-key');
    expect(request.url.toString(), isNot(contains('synthetic-api-key')));
    if (request.url.path == '/quote') {
      final b = jsonDecode(request.body) as Map;
      return reply({
        'data': {
          'id': 'quote-${b['resource']}',
          'units': b['units'],
          'price': '50000',
          'expires': DateTime.now().millisecondsSinceEpoch + 120000,
          if (onchainRental) 'payment': _merchant,
        },
      });
    }
    if (request.url.path == '/create') {
      creates++;
      final b = Map<String, Object?>.from(jsonDecode(request.body) as Map),
          id = 'order-$creates';
      final order = <String, Object?>{
        'order': id,
        'status': unknownStatus
            ? 'unmapped'
            : onchainRental
            ? 'pending'
            : 'done',
        'resource': b['resource'],
        'units': b['units'],
      };
      orders[b['client'] as String] = order;
      if (!onchainRental) deliver(order);
      if (failFirstCreate && creates == 1) {
        return http.Response('synthetic timeout after debit', 503);
      }
      return reply({'data': orders[b['client']]});
    }
    return reply({'data': orders[request.url.queryParameters['client']]});
  });
  late FundController controller = _newController();

  FundController _newController() => FundController(
    repository: repository,
    makeService: (_) => rpc,
    providerClient: provider,
  );

  Future<void> restart() async {
    controller.dispose();
    controller = _newController();
    await controller.initialize();
  }

  Future<void> init({bool rental = false, bool onchain = false}) async {
    onchainRental = onchain;
    await vault.importPrivateKeyWallet(
      privateKey: '1'.padLeft(64, '0'),
      networkId: tronMainnetNetwork.id,
    );
    await vault.importPrivateKeyWallet(
      privateKey: '2'.padLeft(64, '0'),
      networkId: tronMainnetNetwork.id,
    );
    await controller.initialize();
    await repository.saveProject('p', 'Project');
    await repository.bind(
      repository.accounts.keys.toList(),
      FundBinding(
        project: 'p',
        platform: 'CARDPIE',
        purpose: FundPurpose.wallet,
      ),
    );
    if (rental) {
      await controller.saveProvider(
        RentalProviderConfig(
          id: 'rental',
          name: 'Synthetic provider',
          config: _config(onchain: onchain),
        ),
        'synthetic-api-key',
      );
    }
    await repository.savePolicy(
      SweepPolicy(
        id: 'policy',
        name: 'TRON',
        chain: tronMainnetNetwork.id,
        recipient: _recipient,
        token: _token,
        enabled: true,
        feeCap: BigInt.from(10000000),
        feeAccount: fundAccountKey(tronMainnetNetwork.id, _sponsor.tronAddress),
        dailyCap: BigInt.from(100000000),
        resourceAccount: rental
            ? ''
            : fundAccountKey(tronMainnetNetwork.id, _sponsor.tronAddress),
        delegationCap: BigInt.from(100000000),
        rental: rental ? 'rental' : '',
        resourceOrder: rental ? ['rental'] : ['own'],
      ),
    );
    final snapshot = FundSnapshot(
      account: fundAccountKey(tronMainnetNetwork.id, _owner.tronAddress),
      chain: tronMainnetNetwork.id,
      address: _owner.tronAddress,
      token: _token,
      units: BigInt.from(1000000),
      attemptedAt: DateTime.now().millisecondsSinceEpoch,
    );
    repository.snapshots[snapshot.key] = snapshot;
  }

  Future<SweepPlan> preview() =>
      controller.preview(repository.snapshots.keys.toSet());
  Future<void> close() async {
    controller.dispose();
    await rpc.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'TRON one-time sweep plans TRC20 before TRX with network fees reserved',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init();
      final chain = tronMainnetNetwork.id;
      final owner = fundAccountKey(chain, _owner.tronAddress);
      final sponsor = fundAccountKey(chain, _sponsor.tronAddress);
      await f.repository.configureGasWallet(
        chain,
        FundGasWallet(
          account: sponsor,
          topUpCap: BigInt.from(50000000),
          dailyCap: BigInt.from(500000000),
        ),
      );
      final plan = await f.controller.previewOneTime(
        preset: FundSweepPreset.allAssets,
        targets: {
          chain: (recipient: _recipient, feeCap: BigInt.from(100000000)),
        },
      );
      expect(plan.steps.map((s) => (s.kind, s.source, s.token?.key)), [
        ('transfer', owner, _token.key),
        ('transfer', owner, null),
      ]);
      expect(plan.steps.first.feeLimit, BigInt.from(8150000));
      expect(plan.steps.last.amount, BigInt.from(1500000));
      expect(plan.skipped['$sponsor|$chain:native'], 'sweep_fee_wallet');
      expect(f.transferCount, 0);
    },
  );

  test(
    'TRON own resources: delegate energy and bandwidth, sweep, reclaim only new shares',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init();
      final p = await f.preview();
      expect(p.skipped, isEmpty);
      expect(p.steps.map((s) => s.kind), [
        'delegate',
        'delegate',
        'transfer',
        'reclaim',
        'reclaim',
      ]);
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'completed');
      expect(f.transferCount, 1);
      expect(f.controlContracts, hasLength(4));
      final transfer = p.steps.firstWhere((s) => s.kind == 'transfer');
      expect(transfer.estimatedFee, BigInt.zero);
      expect(transfer.feeLimit, BigInt.from(8150000));
      expect(f.delegated.values.every((v) => v == BigInt.zero), true);
    },
  );
  test(
    'prepaid HTTP rental waits for energy and bandwidth on chain before signing transfer',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true);
      final p = await f.preview();
      expect(p.skipped, isEmpty);
      expect(p.steps.map((s) => s.kind), [
        'rentOrder',
        'rentWait',
        'rentOrder',
        'rentWait',
        'transfer',
      ]);
      expect(f.creates, 0, reason: 'Preview must not create a paid order');
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'completed');
      expect(f.creates, 2);
      expect(f.transferCount, 1);
      final config = await f.repository.store.get('provider', 'rental');
      expect(jsonEncode(config), isNot(contains('synthetic-api-key')));
    },
  );
  test(
    'a rental debit timeout followed by restart reconciles the original order',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true);
      f.failFirstCreate = true;
      final p = await f.preview();
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'paused');
      expect(p.steps.first.state, 'uncertain');
      expect(f.creates, 1);
      expect(f.transferCount, 0);
      await f.restart();
      final restored = f.controller.batches[p.id]!;
      expect(restored.steps.first.id, p.steps.first.id);
      expect(restored.steps.first.requestStarted, isTrue);
      await f.controller.execute(restored);
      expect(restored.state, 'completed');
      expect(
        f.creates,
        2,
        reason: 'Only one energy order and one bandwidth order may be charged',
      );
      expect(f.transferCount, 1);
    },
  );
  test(
    'on-chain rental payment is separately signed before resources and token sweep',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true, onchain: true);
      final p = await f.preview();
      expect(p.skipped, isEmpty);
      expect(p.steps.map((s) => s.kind), [
        'rentOrder',
        'rentalPayment',
        'rentWait',
        'rentOrder',
        'rentalPayment',
        'rentWait',
        'transfer',
      ]);
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'completed');
      expect(f.creates, 2);
      expect(f.transferCount, 1);
    },
  );
  test(
    'delegated energy cannot permit burning reserved TRX if resources vanish',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init();
      final key = fundAccountKey(tronMainnetNetwork.id, _owner.tronAddress);
      await f.repository.bind(
        [key],
        FundBinding(
          project: 'p',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          reserved: {
            fundAssetKey(tronMainnetNetwork.id, null): BigInt.from(2000000),
          },
        ),
      );
      final p = await f.preview();
      expect(p.steps, isEmpty);
      expect(p.skipped.values, contains('balance_changed'));
      expect(f.transferCount, 0);
      expect(f.creates, 0);
    },
  );
  test(
    'a failed rental recovered by request ID cannot proceed to payment or sweep',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true, onchain: true);
      f.failFirstCreate = true;
      final p = await f.preview();
      await f.controller.approve(p);
      await f.controller.execute(p);
      f.orders.values.single['status'] = 'failed';
      await f.controller.execute(p);
      expect(p.state, 'failed');
      expect(f.creates, 1);
      expect(f.transferCount, 0);
      expect(
        p.steps
            .where((s) => s.kind == 'rentalPayment')
            .every((s) => s.signed == null),
        true,
      );
    },
  );
  test(
    'partial staked and free Bandwidth cannot be combined to claim resource delivery',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true);
      f.partialBandwidth = true;
      f.sourceFree = 200;
      final p = await f.preview();
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'waiting');
      expect(f.transferCount, 0);
      expect(p.steps.lastWhere((s) => s.kind == 'rentWait').state, 'pending');
    },
  );
  test(
    'manual verification of a missing rental order stops dependent charges and releases its source',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true);
      f.failFirstCreate = true;
      final p = await f.preview();
      await f.controller.approve(p);
      await f.controller.execute(p);
      await f.controller.resolveRental(
        p,
        p.steps.first,
        reason: 'Provider verified that this request failed',
        failed: true,
      );
      await f.controller.execute(p);
      expect(p.state, 'failed');
      expect(f.transferCount, 0);
      expect(f.creates, 1);
      expect((await f.preview()).steps, isNotEmpty);
      expect(await f.repository.store.records('resolution').length, 1);
    },
  );
  test(
    'an unmapped provider state cannot authorize an on-chain rental payment',
    () async {
      final f = _TronFixture();
      addTearDown(f.close);
      await f.init(rental: true, onchain: true);
      f.unknownStatus = true;
      final p = await f.preview();
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'paused');
      expect(
        p.steps.firstWhere((s) => s.kind == 'rentalPayment').signed,
        isNull,
      );
      expect(f.transferCount, 0);
    },
  );
  test(
    'provider configuration rejects missing status maps before making requests',
    () {
      final config = _config()..remove('statusMap');
      expect(
        () =>
            RentalProviderConfig(id: 'p', name: 'p', config: config).validate(),
        throwsA(isA<FundsException>()),
      );
    },
  );
  test(
    'HTTP field maps reject unapproved on-chain payment addresses and fractional atomic prices',
    () async {
      final cfg = _config()
        ..['paymentMode'] = 'onchain'
        ..['paymentAddresses'] = [_recipient];
      final provider = HttpResourceProvider(
        RentalProviderConfig(id: 'test', name: 'Test', config: cfg),
        apiKey: '',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'data': {
                'id': 'q',
                'units': '78000',
                'price': '0.5',
                'expires': DateTime.now().millisecondsSinceEpoch + 60000,
                'payment': 'wrong',
              },
            }),
            200,
          ),
        ),
      );
      addTearDown(provider.close);
      await expectLater(
        provider.quote(_owner.tronAddress, 'ENERGY', BigInt.from(78000), 3600),
        throwsA(isA<FundsException>()),
      );
    },
  );
}
