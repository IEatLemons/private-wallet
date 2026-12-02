import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stone_wallet/wallet_core.dart';
import 'package:web3dart/crypto.dart' as ec;
import 'platform_address_pool_maintenance_test.dart' show connection;
import 'widget_test.dart' show MapSecretStore;

final _token = builtinTokens.firstWhere((t) => t.networkId == 56);
final _owner = WalletAccount.fromPrivateKey('1'.padLeft(64, '0'));
final _donor = WalletAccount.fromPrivateKey('2'.padLeft(64, '0'));
const _destination = '0x1111111111111111111111111111111111111111';
String _hex(BigInt v) => '0x${v.toRadixString(16)}';
String _word(BigInt v) => v.toRadixString(16).padLeft(64, '0');
Matcher _code(String code) =>
    isA<FundsException>().having((e) => e.code, 'code', code);

class _Fixture {
  _Fixture({this.openVault, this.openRepository});

  final WalletVault Function(MapSecretStore)? openVault;
  final FundRepository Function(WalletVault)? openRepository;
  final store = MapSecretStore({});
  late final vault = openVault?.call(store) ?? WalletVault(store: store);
  late final repository =
      openRepository?.call(vault) ??
      FundRepository(vault, OmniAddressPools(vault));
  final balances = <String, BigInt>{
    _owner.checksumAddress.toLowerCase(): BigInt.from(1000000),
    _donor.checksumAddress.toLowerCase(): BigInt.from(10000000),
  };
  final holdings = <String, BigInt>{
    _owner.checksumAddress.toLowerCase(): BigInt.from(1000000),
  };
  final receipts = <String, Map<String, Object?>>{};
  bool freezeOnNonce = false;
  bool balanceFailure = false,
      broadcastTimeout = false,
      receiptReady = true,
      failExecution = false,
      omitTransferLog = false;
  int broadcasts = 0;
  late final rpc = EvmNetworkService(
    network: bnbSmartChainNetwork,
    httpClient: MockClient((request) async {
      final q = jsonDecode(request.body) as Map;
      final params = q['params'] as List;
      Object? result;
      switch (q['method']) {
        case 'eth_chainId':
          result = '0x38';
        case 'eth_getBalance':
          if (balanceFailure) return http.Response('synthetic failure', 503);
          result = _hex(
            balances[(params.first as String).toLowerCase()] ?? BigInt.zero,
          );
        case 'eth_getTransactionCount':
          if (freezeOnNonce && params.last == 'pending') {
            await repository.bind(
              [source],
              FundBinding(
                project: 'project-a',
                platform: 'CARDPIE',
                purpose: FundPurpose.wallet,
                frozen: true,
              ),
            );
          }
          result = '0x0';
        case 'eth_gasPrice':
          result = '0x1';
        case 'eth_estimateGas':
          result = '0x5208';
        case 'eth_call':
          final data = (params.first as Map)['data'] as String;
          if (data == '0x313ce567') {
            result = '0x${_word(BigInt.from(18))}';
          } else if (data.startsWith('0x70a08231')) {
            result =
                '0x${_word(holdings['0x${data.substring(data.length - 40)}'] ?? BigInt.zero)}';
          } else {
            result = '0x${_word(BigInt.one)}';
          }
        case 'eth_sendRawTransaction':
          broadcasts++;
          final hash = ec.bytesToHex(
            ec.keccak256(ec.hexToBytes(params.first as String)),
            include0x: true,
          );
          final journal = await repository.store.get('transaction', hash);
          expect(
            journal,
            isNotNull,
            reason: 'Signed bytes must be durable before the RPC is called',
          );
          final stepId = journal!['step'];
          final step = stepId == null
              ? null
              : SweepStep.fromJson(
                  (await repository.store.get('step', stepId as String))!,
                );
          if (step != null) {
            final sender = step.source.substring(step.source.indexOf(':') + 1);
            final units = step.amount;
            if (step.token == null) {
              balances[sender] =
                  (balances[sender] ?? BigInt.zero) -
                  units -
                  BigInt.from(21000);
              balances[step.recipient.toLowerCase()] =
                  (balances[step.recipient.toLowerCase()] ?? BigInt.zero) +
                  units;
            } else {
              holdings[sender] = (holdings[sender] ?? BigInt.zero) - units;
            }
            final logs = <Map<String, Object?>>[];
            if (step.token != null && !omitTransferLog) {
              logs.add({
                'address': step.token!.contract,
                'topics': [
                  '0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef',
                  '0x${sender.substring(2).padLeft(64, '0')}',
                  '0x${step.recipient.substring(2).padLeft(64, '0')}',
                ],
                'data': '0x${_word(units)}',
              });
            }
            receipts[hash] = {
              'transactionHash': hash,
              'blockNumber': '0x10',
              'blockHash': '0xabc',
              'status': failExecution ? '0x0' : '0x1',
              'gasUsed': '0x5208',
              'effectiveGasPrice': '0x1',
              'logs': logs,
            };
          } else {
            receipts[hash] = {
              'transactionHash': hash,
              'blockNumber': '0x10',
              'blockHash': '0xabc',
              'status': '0x1',
              'gasUsed': '0x5208',
              'effectiveGasPrice': '0x1',
              'logs': [],
            };
          }
          if (broadcastTimeout) {
            return http.Response('synthetic timeout after acceptance', 503);
          }
          result = hash;
        case 'eth_getTransactionReceipt':
          result = receiptReady ? receipts[params.first] : null;
        case 'eth_getBlockByNumber':
          result = {'number': '0x11', 'hash': '0xabc'};
        default:
          throw StateError('Unexpected RPC ${q['method']}');
      }
      return http.Response(
        jsonEncode({'jsonrpc': '2.0', 'id': q['id'], 'result': result}),
        200,
      );
    }),
  );
  late final controller = FundController(
    repository: repository,
    makeService: (_) => rpc,
  );
  Future<void> init({bool feeWallet = false, bool classify = true}) async {
    await vault.importPrivateKeyWallet(
      privateKey: '1'.padLeft(64, '0'),
      networkId: 56,
    );
    if (feeWallet) {
      await vault.importPrivateKeyWallet(
        privateKey: '2'.padLeft(64, '0'),
        networkId: 56,
      );
    }
    await controller.initialize();
    if (!classify) return;
    await repository.saveProject('project-a', 'Project A');
    await repository.bind(
      repository.accounts.keys.toList(),
      FundBinding(
        project: 'project-a',
        platform: 'CARDPIE',
        purpose: FundPurpose.wallet,
      ),
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final snapshot = FundSnapshot(
      account: fundAccountKey(56, _owner.checksumAddress),
      chain: 56,
      address: _owner.checksumAddress,
      token: _token,
      units: BigInt.one,
      updatedAt: now,
      attemptedAt: now,
    );
    repository.snapshots[snapshot.key] = snapshot;
    await repository.store.put('snapshot', snapshot.key, snapshot.toJson());
  }

  String get source => fundAccountKey(56, _owner.checksumAddress);
  String get donor => fundAccountKey(56, _donor.checksumAddress);
  String get selected => '$source|${_token.key}';
  Future<void> policy({
    String id = 'p',
    int priority = 1,
    BigInt? retain,
    BigInt? minimum,
    bool topup = false,
  }) => repository.savePolicy(
    SweepPolicy(
      id: id,
      name: id,
      chain: 56,
      recipient: _destination,
      token: _token,
      project: 'project-a',
      platform: 'CARDPIE',
      purpose: FundPurpose.wallet,
      priority: priority,
      enabled: true,
      minimum: minimum,
      retain: retain,
      feeCap: BigInt.from(100000),
      feeAccount: topup ? donor : '',
      topUpCap: BigInt.from(100000),
      dailyCap: BigInt.from(1000000),
    ),
  );
  Future<void> close() async {
    controller.dispose();
    await rpc.dispose();
  }
}

class _AutomaticRepository extends FundRepository {
  _AutomaticRepository(WalletVault vault)
    : super(vault, OmniAddressPools(vault));

  bool stale = false;

  @override
  Future<void> refreshSources() async {
    final source = fundAccountKey(56, _owner.checksumAddress);
    final donor = fundAccountKey(56, _donor.checksumAddress);
    accounts[source] = FundAccount(
      source,
      [
        FundSource(
          id: 'pool:synthetic',
          kind: 'pool',
          label: 'Omni collection address',
          chain: 56,
          address: _owner.checksumAddress,
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.userDeposit,
          state: 'allocated',
          owner: 'synthetic-user',
          reference: const {'seed': 'synthetic-seed'},
        ),
      ],
      FundBinding(
        project: 'project-a',
        platform: 'CARDPIE',
        purpose: FundPurpose.userDeposit,
      ),
    );
    accounts[donor] = FundAccount(
      donor,
      [
        FundSource(
          id: 'wallet:gas',
          kind: 'wallet',
          label: 'GAS',
          chain: 56,
          address: _donor.checksumAddress,
          reference: const {'entry': 'gas'},
        ),
      ],
      FundBinding(
        project: 'project-a',
        platform: 'CARDPIE',
        purpose: FundPurpose.fee,
      ),
    );
  }

  @override
  Future<void> refreshCollectionScope(String project, String platform) async {
    if (stale) throw const FundsException('binding_changed');
  }

  @override
  Future<void> validateCurrent(FundAccount a) async {}

  @override
  Future<WalletAccount> signingAccount(
    FundAccount a, {
    bool nativePoolOnly = false,
  }) async {
    if (nativePoolOnly && a.collectionSource == null) {
      throw const FundsException('omni_source_required');
    }
    return a.address == _owner.checksumAddress ? _owner : _donor;
  }
}

Uint8List _decodeSecret(String text) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  var bits = 0, value = 0;
  final bytes = <int>[];
  for (final character in text.split('')) {
    value = (value << 5) | alphabet.indexOf(character);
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
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'approved automatic collection reserves the daily cap and stops on stale ownership',
    () async {
      final f = _Fixture(
        openVault: (store) => WalletVault(
          store: store,
          useMacWalletDatabase: true,
          requirePassword: true,
        ),
        openRepository: _AutomaticRepository.new,
      );
      final channel = const MethodChannel('asterkeel/wallet_database');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final journal = <String, Map<String, String>>{};
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = Map<String, Object?>.from(call.arguments as Map? ?? {});
        switch (call.method) {
          case 'needsMigration':
            return false;
          case 'security.enroll':
            await f.store.write(
              'stone_wallet.security.v1.envelope',
              args['envelope'] as String,
            );
            return null;
          case 'security.cleanLegacy':
            return true;
          case 'funds.list':
            final records = journal[args['kind']] ?? {};
            return [
              for (final id in records.keys.toList()..sort())
                if (id.compareTo(args['after'] as String) > 0)
                  {'id': id, 'payload': records[id]},
            ];
          case 'funds.get':
            return journal[args['kind']]?[args['id']];
          case 'funds.write':
            for (final row in args['records'] as List) {
              (journal[row['kind'] as String] ??= {})[row['id'] as String] =
                  row['payload'] as String;
            }
            return null;
          default:
            throw StateError('Unexpected native method ${call.method}');
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      addTearDown(f.close);
      const password = 'synthetic-auto-rule-password';
      await f.vault.setUpProtection(password);
      await f.controller.initialize();
      final protection = f.vault.protection!;
      final enrollment = protection.newEnrollment();
      final seed = _decodeSecret(enrollment.secret);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final remainder = timestamp % 30000;
      if (remainder > 22000) {
        await Future<void>.delayed(Duration(milliseconds: 30050 - remainder));
      }
      final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      await protection.bindFactor(
        enrollment,
        password,
        walletTotpCode(seed, now - 1),
      );
      final auto = f.controller.automation;
      final settings = SweepFeeSettings(56, f.donor, BigInt.from(200000));
      await auto.setFees(
        settings,
        approval: await protection.authorize(
          password,
          WalletApprovalPurpose.configure,
          settings.revision,
          code: walletTotpCode(seed, now),
        ),
      );
      final amount = BigInt.from(100000);
      final policy = SweepPolicy(
        id: 'auto',
        name: 'Omni deposits',
        enabled: true,
        chain: 56,
        token: _token,
        project: 'project-a',
        platform: 'CARDPIE',
        purpose: FundPurpose.userDeposit,
        recipient: _destination,
        minimum: BigInt.one,
        maximum: amount,
        feeAccount: f.donor,
        feeCap: BigInt.from(100000),
        dailyCap: BigInt.from(100000),
      );
      await f.repository.savePolicy(policy);
      final rule = auto.prepareRule(policy, amount);
      final trial = await auto.preview(rule);
      expect(trial.steps.single.amount, amount);
      expect(f.broadcasts, 0);

      final executed = Completer<void>();
      void readCompletion() {
        if (auto.statusFor(policy.id) == 'completed' && !executed.isCompleted) {
          executed.complete();
        }
      }

      auto.addListener(readCompletion);
      addTearDown(() => auto.removeListener(readCompletion));
      await auto.enable(
        rule,
        approval: await protection.authorize(
          password,
          WalletApprovalPurpose.configure,
          rule.revision,
          code: walletTotpCode(seed, now + 1),
        ),
      );
      await executed.future.timeout(const Duration(seconds: 15));
      expect(f.broadcasts, 1);

      await auto.run();
      expect(auto.statusFor(policy.id), 'daily_cap');
      expect(f.broadcasts, 1);
      (f.repository as _AutomaticRepository).stale = true;
      await auto.run();
      expect(auto.statusFor(policy.id), 'binding_changed');
      expect(f.broadcasts, 1);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'one-time sweeps require a password and dynamic code on protected wallets',
    () async {
      final f = _Fixture(
        openVault: (store) => WalletVault(store: store, requirePassword: true),
      );
      addTearDown(f.close);
      const password = 'synthetic-one-time-sweep-password';
      await f.vault.setUpProtection(password);
      await f.init(classify: false);
      final plan = await f.controller.previewOneTime(
        preset: FundSweepPreset.tokensOnly,
        targets: {56: (recipient: _destination, feeCap: BigInt.from(21000))},
      );
      expect(plan.steps, hasLength(1));
      await expectLater(
        f.controller.approve(plan),
        throwsA(isA<WalletProtectedException>()),
      );
      expect(plan.state, 'preview');
      expect(f.broadcasts, 0);
      final protection = f.vault.protection!;
      final enrollment = protection.newEnrollment();
      final seed = _decodeSecret(enrollment.secret);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      await protection.bindFactor(
        enrollment,
        password,
        walletTotpCode(seed, now - 1),
      );
      final authorization = await protection.authorize(
        password,
        WalletApprovalPurpose.sweep,
        plan.id,
        code: walletTotpCode(seed, now),
      );
      await f.controller.approve(plan, authorization: authorization);
      await f.controller.execute(plan);
      expect(plan.state, 'completed');
      expect(f.broadcasts, 1);
    },
  );

  test(
    'grouped wallets and Omni use their own destinations in one authorized batch',
    () async {
      const phrase =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
      const otherRecipient = '0x2222222222222222222222222222222222222222';
      final mnemonic = WalletAccount.fromMnemonic(phrase, accountIndex: 3);
      final pool = WalletAccount.fromMnemonic(
        phrase,
        evmPath: "m/44'/60'/2'/0/7",
        tronPath: "m/44'/195'/2'/0/7",
      );
      final project = OmniPoolProject(
        connection: connection(),
        name: 'Fixture project',
        platforms: [const OmniPoolPlatform('CARDPIE', 'CARDPIE')],
      );
      final f = _Fixture(
        openVault: (store) => WalletVault(
          store: store,
          useMacWalletDatabase: true,
          requirePassword: true,
        ),
      );
      final poolKey = fundAccountKey(56, pool.checksumAddress);
      final mnemonicKey = fundAccountKey(56, mnemonic.checksumAddress);
      final donorBalanceKey = _donor.checksumAddress.toLowerCase();
      f.balances[mnemonic.checksumAddress.toLowerCase()] = BigInt.from(1000000);
      f.balances[pool.checksumAddress.toLowerCase()] = BigInt.from(1000000);
      f.holdings[pool.checksumAddress.toLowerCase()] = BigInt.from(1000000);
      await f.store.write(
        'stone_wallet.v1.omni_projects',
        jsonEncode({
          'version': 1,
          'projects': [project.toJson()],
        }),
      );
      final journal = <String, Map<String, String>>{};
      Map<String, Object?> wallet(
        String id,
        WalletKind kind,
        WalletAccount w, {
        int index = 0,
      }) => {
        'id': id,
        'kind': kind.name,
        'name': id,
        'network_id': 56,
        'accounts': [
          {
            'id': '$id-entry',
            'name': id,
            'account_index': index,
            'evm': w.checksumAddress,
            'tron': w.tronAddress,
          },
        ],
      };
      final channel = const MethodChannel('asterkeel/wallet_database');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = Map<String, Object?>.from(call.arguments as Map? ?? {});
        switch (call.method) {
          case 'needsMigration':
            return false;
          case 'security.enroll':
            await f.store.write(
              'stone_wallet.security.v1.envelope',
              args['envelope'] as String,
            );
            return null;
          case 'security.cleanLegacy':
            return true;
          case 'walletPage':
            return [
              wallet('seed-wallet', WalletKind.mnemonic, mnemonic, index: 3),
              wallet('key-wallet', WalletKind.privateKey, _owner),
              wallet('overlapping-wallet', WalletKind.privateKey, pool),
            ];
          case 'aliasPage':
            return args['id'] == 'key-wallet'
                ? [
                    {'id': 1, 'platform': 'CARDPIE', 'uid': 'one'},
                    {'id': 2, 'platform': 'OTHER', 'uid': 'two'},
                  ]
                : [];
          case 'funds.walletAccount':
            switch (args['id']) {
              case 'seed-wallet-entry':
                return {
                  'kind': 'mnemonic',
                  'secret': phrase,
                  'account_index': 3,
                };
              case 'key-wallet-entry':
                return {'kind': 'privateKey', 'secret': _owner.privateKeyHex};
              default:
                fail(
                  'Platform must sign from its native seed, even with a wallet-book alias',
                );
            }
          case 'pool.localPlatforms':
            return ['CARDPIE'];
          case 'pool.snapshot':
            return jsonEncode({
              'synced_at': DateTime.now().toUtc().toIso8601String(),
              'addresses': [
                {
                  'address': pool.checksumAddress,
                  'chain': 'bsc',
                  'state': 'allocated',
                  'kind': 'address',
                  'owner': 'user:1',
                  'wallet_id': 'pool-seed',
                  'batch_id': 'pool-batch',
                },
                {
                  'address': _donor.checksumAddress,
                  'chain': 'bsc',
                  'state': 'allocated',
                  'kind': 'address',
                  'owner': 'user:2',
                },
              ],
            });
          case 'funds.poolBatches':
            return [
              {
                'sequence': 1,
                'id': 'pool-batch',
                'chain': 'bsc',
                'seed': 'pool-seed',
                'first_index': 7,
                'service': project.id,
                'platform': 'CARDPIE',
                'payload': jsonEncode({
                  'addresses': [
                    {'address': pool.checksumAddress},
                  ],
                }),
              },
            ];
          case 'funds.poolSeed':
            expect(args['id'], 'pool-seed');
            expect(args['service'], project.id);
            expect(args['platform'], 'CARDPIE');
            return phrase;
          case 'funds.list':
            final records = journal[args['kind']] ?? {};
            return [
              for (final id in records.keys.toList()..sort())
                if (id.compareTo(args['after'] as String) > 0)
                  {'id': id, 'payload': records[id]},
            ];
          case 'funds.get':
            return journal[args['kind']]?[args['id']];
          case 'funds.write':
            for (final row in args['records'] as List) {
              (journal[row['kind'] as String] ??= {})[row['id'] as String] =
                  row['payload'] as String;
            }
            return null;
          default:
            throw StateError('Unexpected native method ${call.method}');
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      addTearDown(f.close);
      const password = 'synthetic-grouped-sweep-password';
      await f.vault.setUpProtection(password);
      await f.controller.initialize();
      final options = f.repository.sweepSourceOptions;
      final omni = options.singleWhere((o) => o.kind == SweepSourceKind.omni);
      final tags = options.where((o) => o.kind == SweepSourceKind.importTag);
      expect(tags.map((o) => o.label).toSet(), {'CARDPIE', 'OTHER'});
      final tag = tags.singleWhere((o) => o.label == 'CARDPIE');
      final key = options.singleWhere(
        (o) => o.kind == SweepSourceKind.privateKey,
      );
      final seedWallet = options.singleWhere(
        (o) => o.kind == SweepSourceKind.mnemonic,
      );
      final taggedSources = SweepSources.select(options, selected: {tag.key});
      expect(taggedSources.wallets, {f.source});
      expect(taggedSources.platforms, isEmpty);
      final platformSources = SweepSources.select(
        options,
        selected: {omni.key},
      );
      expect(platformSources.wallets, isEmpty);
      expect(platformSources.platforms.keys, containsAll([poolKey, f.donor]));
      final scope = SweepSources.select(
        options,
        selected: {key.key, tag.key, seedWallet.key, omni.key},
      );
      expect(scope.accounts, SweepSources.select(options).accounts);
      expect(scope.wallets, {f.source, mnemonicKey});
      expect(scope.accounts, hasLength(4));

      SweepPolicy policy(
        String id,
        String recipient, [
        TokenDefinition? token,
      ]) => SweepPolicy(
        id: id,
        name: id,
        chain: 56,
        recipient: recipient,
        token: token,
        project: project.id,
        platform: 'CARDPIE',
        purpose: FundPurpose.userDeposit,
        enabled: true,
        feeCap: BigInt.from(100000),
      );
      await f.repository.savePolicy(policy('native-pool', otherRecipient));
      await f.repository.savePolicy(
        policy('token-pool', otherRecipient, _token),
      );
      final onlyOmni = await f.controller.previewOneTime(
        targets: const {},
        assets: {'56:native'},
        sources: platformSources,
      );
      expect(onlyOmni.steps.single.recipient, otherRecipient);
      expect(onlyOmni.skipped['${f.donor}|56:native'], 'cannot_sign');
      final targets = {
        56: (recipient: _destination, feeCap: BigInt.from(50000)),
      };
      final plan = await f.controller.previewOneTime(
        targets: targets,
        sources: scope,
        assets: {'56:native', _token.key},
      );
      expect(f.broadcasts, 0);
      expect(plan.steps.where((s) => s.source == f.source), hasLength(2));
      expect(plan.steps.where((s) => s.source == poolKey), hasLength(2));
      expect(plan.steps.where((s) => s.source == mnemonicKey), hasLength(1));
      expect(plan.steps.map((s) => s.recipient).toSet(), {
        _destination,
        otherRecipient,
      });
      final roundTrip = SweepPlan.fromJson(plan.toJson(), plan.steps);
      expect(roundTrip.platformPolicyIds, {'native-pool', 'token-pool'});

      final protection = f.vault.protection!;
      final enrollment = protection.newEnrollment();
      final factor = _decodeSecret(enrollment.secret);
      final remainder = DateTime.now().millisecondsSinceEpoch % 30000;
      if (remainder > 25000) {
        await Future<void>.delayed(Duration(milliseconds: 30050 - remainder));
      }
      final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      await protection.bindFactor(
        enrollment,
        password,
        walletTotpCode(factor, now - 1),
      );
      await f.controller.approve(
        plan,
        authorization: await protection.authorize(
          password,
          WalletApprovalPurpose.sweep,
          plan.id,
          code: walletTotpCode(factor, now),
        ),
      );
      await f.controller.execute(plan);
      expect(plan.state, 'completed');
      expect(f.broadcasts, 5);
      expect(f.balances[donorBalanceKey], BigInt.from(10000000));

      final recurring = f.controller.recurring;
      final schedule = await recurring.prepare(
        name: 'Grouped balance',
        cadence: RecurringSweepCadence.threshold,
        targets: targets,
        assets: {'56:native', _token.key},
        thresholds: {'56:native': BigInt.one, _token.key: BigInt.one},
        sources: scope,
      );
      expect(
        schedule.platformPolicies.keys,
        containsAll(['native-pool', 'token-pool']),
      );
      expect(schedule.accounts, {f.source, mnemonicKey, poolKey});
      expect(
        RecurringSweepRule.fromJson(schedule.toJson()).revision,
        schedule.revision,
      );
      await recurring.enable(
        schedule,
        await protection.authorize(
          password,
          WalletApprovalPurpose.configure,
          schedule.revision,
          code: walletTotpCode(factor, now + 1),
        ),
      );
      await f.repository.savePolicy(policy('native-pool', _destination));
      await recurring.run();
      expect(recurring.enabled(schedule.id), isFalse);
      expect(recurring.status(schedule.id), 'policy_changed');
      expect(recurring.needsReapproval(schedule.id), isTrue);
      final saved = await f.repository.store.get(
        'recurring_sweep',
        schedule.id,
      );
      expect(saved?['authorization'], isNull);
      expect(saved?['blockedReason'], 'policy_changed');
      expect(f.broadcasts, 5);
    },
  );

  test(
    'authorized recurring thresholds can sweep several currencies once',
    () async {
      final f = _Fixture(
        openVault: (store) => WalletVault(store: store, requirePassword: true),
      );
      addTearDown(f.close);
      const password = 'synthetic-recurring-sweep-password';
      await f.vault.setUpProtection(password);
      await f.init(classify: false);
      final schedule = await f.controller.recurring.prepare(
        name: 'High balance',
        cadence: RecurringSweepCadence.threshold,
        targets: {56: (recipient: _destination, feeCap: BigInt.from(50000))},
        assets: {'56:native', _token.key},
        thresholds: {'56:native': BigInt.one, _token.key: BigInt.one},
      );
      final protection = f.vault.protection!;
      final enrollment = protection.newEnrollment();
      final seed = _decodeSecret(enrollment.secret);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 30000;
      await protection.bindFactor(
        enrollment,
        password,
        walletTotpCode(seed, now - 1),
      );
      await expectLater(
        f.controller.recurring.enable(schedule, null),
        throwsA(isA<WalletProtectedException>()),
      );
      final approval = await protection.authorize(
        password,
        WalletApprovalPurpose.configure,
        schedule.revision,
        code: walletTotpCode(seed, now),
      );
      await f.controller.recurring.enable(schedule, approval);
      expect(f.broadcasts, 0);
      await f.controller.recurring.run();
      final batch = f.controller.batches.values.single;
      expect(batch.recurringRule, schedule.id);
      expect(batch.state, 'completed');
      expect(batch.steps.map((s) => s.token?.key), [_token.key, null]);
      expect(f.broadcasts, 2);
      await f.controller.recurring.run();
      expect(f.broadcasts, 2);
      expect(
        await f.controller.store.get('recurring_next', schedule.id),
        isNotNull,
      );
      await f.controller.recurring.pause(schedule);
      expect(f.controller.recurring.enabled(schedule.id), isFalse);

      final jan = DateTime.utc(2027, 1, 31, 8);
      final monthly = RecurringSweepRule.fromJson({
        ...schedule.toJson(),
        'cadence': 'monthly',
        'createdAt': jan.millisecondsSinceEpoch,
        'timeZoneOffsetMinutes': 0,
      });
      final feb = DateTime.utc(2027, 2, 28, 8);
      expect(
        monthly.nextAfter(jan.millisecondsSinceEpoch),
        feb.millisecondsSinceEpoch,
      );
      expect(
        monthly.nextAfter(feb.millisecondsSinceEpoch),
        DateTime.utc(2027, 3, 31, 8).millisecondsSinceEpoch,
      );
      final weekly = RecurringSweepRule.fromJson({
        ...monthly.toJson(),
        'cadence': 'weekly',
      });
      expect(
        weekly.nextAfter(jan.millisecondsSinceEpoch),
        jan.add(const Duration(days: 7)).millisecondsSinceEpoch,
      );
    },
  );

  test(
    'one-time sweep covers wallet-book addresses without saved policies or scans',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init(feeWallet: true, classify: false);
      await f.repository.bind([
        f.source,
      ], FundBinding(reserved: {'56:native': BigInt.from(100)}));
      final targets = {
        56: (recipient: _destination, feeCap: BigInt.from(21000)),
      };
      final plan = await f.controller.previewOneTime(
        preset: FundSweepPreset.allAssets,
        targets: targets,
      );
      expect(plan.oneTime, isTrue);
      expect(f.repository.policies, isEmpty);
      expect(f.repository.snapshots, isEmpty);
      expect(plan.steps.map((s) => s.source).toSet(), {f.source, f.donor});
      final ownerSteps = plan.steps.where((s) => s.source == f.source).toList();
      expect(ownerSteps.map((s) => s.token?.key), [_token.key, null]);
      expect(ownerSteps.last.amount, BigInt.from(957900));
      expect(f.broadcasts, 0);

      final selected = await f.controller.previewOneTime(
        preset: FundSweepPreset.tokensOnly,
        targets: targets,
        accounts: {f.source},
      );
      expect(selected.steps.single.source, f.source);
      expect(selected.steps.single.token?.key, _token.key);

      await f.repository.bind([f.donor], FundBinding(frozen: true));
      final frozen = await f.controller.previewOneTime(
        preset: FundSweepPreset.allAssets,
        targets: targets,
      );
      expect(frozen.steps.every((s) => s.source == f.source), isTrue);
      expect(frozen.skipped['${f.donor}|56:native'], 'frozen');
    },
  );

  test(
    'gas wallet is reusable, excluded as a source, and pinned at approval',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init(feeWallet: true, classify: false);
      f.balances[_owner.checksumAddress.toLowerCase()] = BigInt.zero;
      final targets = {
        56: (recipient: _destination, feeCap: BigInt.from(100000)),
      };
      final missing = await f.controller.previewOneTime(
        preset: FundSweepPreset.tokensOnly,
        targets: targets,
      );
      expect(missing.skipped[f.selected], 'fee_wallet_required');

      final gas = FundGasWallet(
        account: f.donor,
        topUpCap: BigInt.from(30000),
        dailyCap: BigInt.from(50000),
      );
      await f.repository.configureGasWallet(56, gas);
      final reopened = FundRepository(f.vault, OmniAddressPools(f.vault));
      await reopened.load();
      expect(reopened.gasWallets[56]?.toJson(), gas.toJson());

      final plan = await f.controller.previewOneTime(
        preset: FundSweepPreset.allAssets,
        targets: targets,
      );
      expect(plan.steps.map((s) => (s.kind, s.source)), [
        ('topup', f.donor),
        ('transfer', f.source),
      ]);
      expect(plan.charges.values.single, BigInt.from(42000));
      expect(plan.skipped['${f.donor}|56:native'], 'sweep_fee_wallet');
      expect(f.broadcasts, 0);
      await f.repository.configureGasWallet(56, null);
      await expectLater(
        f.controller.approve(plan),
        throwsA(_code('gas_wallet_changed')),
      );
      await f.repository.configureGasWallet(56, gas);

      await f.controller.approve(plan);
      final saved = await f.repository.store.get('batch', plan.id);
      expect(SweepPlan.fromJson(saved!, plan.steps).oneTime, isTrue);
      await f.controller.execute(plan);
      expect(plan.state, 'completed');
      expect(f.broadcasts, 2);

      f.holdings[_owner.checksumAddress.toLowerCase()] = BigInt.one;
      f.balances[_owner.checksumAddress.toLowerCase()] = BigInt.zero;
      final next = await f.controller.previewOneTime(
        preset: FundSweepPreset.tokensOnly,
        targets: targets,
      );
      expect(next.skipped[f.selected], 'daily_cap');
      expect(next.steps, isEmpty);
    },
  );

  test('an unplanned token transfer leaves native funds for a retry', () async {
    final f = _Fixture();
    addTearDown(f.close);
    await f.init(classify: false);
    final targets = {56: (recipient: _destination, feeCap: BigInt.from(21000))};
    f.balances[_owner.checksumAddress.toLowerCase()] = BigInt.from(20000);
    final plan = await f.controller.previewOneTime(
      preset: FundSweepPreset.allAssets,
      targets: targets,
    );
    expect(plan.steps, isEmpty);
    expect(plan.skipped[f.selected], 'fee_wallet_required');
    expect(plan.skipped['${f.source}|56:native'], 'sweep_native_retained');
  });

  test(
    'project platform purpose chain and exact contract all participate in matching',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy();
      final a = f.repository.accounts[f.source]!;
      expect(
        matchSweepPolicy(a, _token, f.repository.policies.values)?.id,
        'p',
      );
      expect(matchSweepPolicy(a, null, f.repository.policies.values), isNull);
      await f.policy(id: 'second');
      expect(
        () => matchSweepPolicy(a, _token, f.repository.policies.values),
        throwsA(_code('policy_conflict')),
      );
      await f.policy(id: 'specific', priority: 2);
      expect(
        matchSweepPolicy(a, _token, f.repository.policies.values)?.id,
        'specific',
      );
    },
  );
  test(
    'preview re-reads chain quantities and preserves exact reserves and retained amounts',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy(retain: BigInt.from(20));
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          reserved: {_token.key: BigInt.from(30)},
        ),
      );
      final p = await f.controller.preview({f.selected});
      expect(p.steps.single.amount, BigInt.from(999950));
      expect(f.broadcasts, 0);
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          frozen: true,
        ),
      );
      expect(
        (await f.controller.preview({f.selected})).skipped.values,
        contains('frozen'),
      );
    },
  );
  test(
    'orders require a per-batch release; unclassified accounts stay monitoring-only',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.orderDeposit,
        ),
      );
      await f.repository.savePolicy(
        SweepPolicy(
          id: 'order',
          name: 'order',
          chain: 56,
          recipient: _destination,
          token: _token,
          enabled: true,
          feeCap: BigInt.from(100000),
        ),
      );
      expect(
        (await f.controller.preview({f.selected})).skipped.values,
        contains('release_required'),
      );
      expect(
        (await f.controller.preview(
          {f.selected},
          releases: {f.source: 'Settled by operator'},
        )).steps,
        hasLength(1),
      );
    },
  );
  test(
    'BSC sweep journals before sending and reconciles a real transfer log',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy();
      final p = await f.controller.preview({f.selected});
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'completed');
      expect(p.steps.single.state, 'confirmed');
      expect(f.broadcasts, 1);
      expect(f.holdings[_owner.checksumAddress.toLowerCase()], BigInt.zero);
      expect(
        (await f.repository.store.get(
          'transaction',
          p.steps.single.signed!.hash,
        ))!['state'],
        'confirmed',
      );
    },
  );
  test(
    'missing Transfer log cannot be reported as a completed token sweep',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy();
      f.omitTransferLog = true;
      final p = await f.controller.preview({f.selected});
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'failed');
      expect(p.steps.single.error, 'receipt_mismatch');
    },
  );
  test(
    'fee funding is confirmed before a token sweep and reservations release on pre-send cancellation',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init(feeWallet: true);
      await f.policy(topup: true);
      f.balances[_owner.checksumAddress.toLowerCase()] = BigInt.zero;
      final p = await f.controller.preview({f.selected});
      expect(p.steps.map((s) => s.kind), ['topup', 'transfer']);
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'completed');
      expect(f.broadcasts, 2);
      final q = await f.controller.preview({f.selected});
      expect(q.steps, isEmpty);
    },
  );
  test(
    'approved scopes cannot silently follow a changed destination or freeze',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy();
      final p = await f.controller.preview({f.selected});
      await f.controller.approve(p);
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          frozen: true,
        ),
      );
      await f.controller.execute(p);
      expect(p.state, 'paused');
      expect(p.steps.single.error, 'binding_changed');
      expect(f.broadcasts, 0);
      await f.controller.cancel(p);
      expect(p.state, 'cancelled');
    },
  );
  test(
    'an uncertain single send blocks another signature and survives controller restart',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      f.broadcastTimeout = true;
      f.receiptReady = false;
      final review = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.one,
      );
      await expectLater(
        f.controller.submitSingle(review),
        throwsA(isA<RpcBroadcastException>()),
      );
      final second = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.one,
      );
      await expectLater(
        f.controller.submitSingle(second),
        throwsA(_code('source_busy')),
      );
      expect(f.receipts, hasLength(1));
      final attempts = f.broadcasts;
      final restart = FundController(
        repository: FundRepository(f.vault, OmniAddressPools(f.vault)),
        makeService: (_) => f.rpc,
      );
      addTearDown(restart.dispose);
      await restart.initialize();
      final third = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.one,
      );
      await expectLater(
        restart.submitSingle(third),
        throwsA(_code('source_busy')),
      );
      expect(f.broadcasts, attempts);
      f.receiptReady = true;
      await restart.reconcile();
      final tx = await f.repository.store.records('transaction').first;
      expect(tx['state'], 'confirmed');
    },
  );
  test(
    'failed monitoring retains the previous successful quantity and timestamp',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.controller.monitor.scan();
      final key = '${f.source}|56:native', old = f.repository.snapshots[key]!;
      f.balanceFailure = true;
      await f.controller.monitor.scan();
      final current = f.repository.snapshots[key]!;
      expect(current.units, old.units);
      expect(current.updatedAt, old.updatedAt);
      expect(current.failed, true);
    },
  );
  test(
    'a freeze during signing cancels an unsent signature without broadcasting it',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.policy();
      f.freezeOnNonce = true;
      final p = await f.controller.preview({f.selected});
      await f.controller.approve(p);
      await f.controller.execute(p);
      expect(p.state, 'paused');
      expect(p.steps.single.signed, isNotNull);
      expect(p.steps.single.broadcastAttempted, false);
      expect(f.broadcasts, 0);
      await f.controller.cancel(p);
      expect(p.state, 'cancelled');
      expect(f.broadcasts, 0);
      final journal = await f.repository.store.get(
        'transaction',
        p.steps.single.signed!.hash,
      );
      expect(journal!['state'], 'failed');
    },
  );
  test(
    'ordinary sends cannot bypass a fund freeze or a token reserve',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          frozen: true,
        ),
      );
      final frozen = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.one,
      );
      await expectLater(
        f.controller.submitSingle(frozen),
        throwsA(_code('frozen')),
      );
      await f.repository.bind(
        [f.source],
        FundBinding(
          project: 'project-a',
          platform: 'CARDPIE',
          purpose: FundPurpose.wallet,
          reserved: {_token.key: BigInt.from(100)},
        ),
      );
      final reserved = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.from(999950),
        token: _token,
      );
      await expectLater(
        f.controller.submitSingle(reserved),
        throwsA(_code('balance_changed')),
      );
      expect(f.broadcasts, 0);
    },
  );
  test(
    'single-send recovery reuses the durable hash instead of creating a new signature',
    () async {
      final f = _Fixture();
      addTearDown(f.close);
      await f.init();
      f.broadcastTimeout = true;
      f.receiptReady = false;
      final review = await f.rpc.prepareTransfer(
        account: _owner,
        recipient: _destination,
        amount: BigInt.one,
      );
      await expectLater(
        f.controller.submitSingle(review),
        throwsA(isA<RpcBroadcastException>()),
      );
      final hash = f.receipts.keys.single;
      f.broadcastTimeout = false;
      await f.controller.rebroadcastSingle(hash);
      expect(f.receipts.keys.toSet(), {hash});
      expect(f.controller.singleTransactions[hash]!['state'], 'pending');
      f.receiptReady = true;
      await f.controller.reconcile();
      expect(f.controller.singleTransactions[hash]!['state'], 'confirmed');
    },
  );
}
