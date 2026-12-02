part of 'wallet_core.dart';

/// All money in this module is represented in chain atomic units.
class FundsException implements Exception {
  const FundsException(this.code);
  final String code;
  @override
  String toString() => 'FundsException($code)';
}

Map<String, Object?> _fm(Object? value) =>
    Map<String, Object?>.from(value as Map);
BigInt _fb(Object? value) => BigInt.parse((value ?? '0').toString());
int _fi(Object? value, [int fallback = 0]) => value is int ? value : fallback;
String _fs(Object? value) => value is String ? value : '';
String fundAddress(int chain, String address) =>
    chain == tronMainnetNetwork.id ? address : address.toLowerCase();
String fundAccountKey(int chain, String address) =>
    '$chain:${fundAddress(chain, address)}';
EvmNetwork fundNetwork(int id) => id == 56
    ? bnbSmartChainNetwork
    : id == tronMainnetNetwork.id
    ? tronMainnetNetwork
    : throw const FundsException('unsupported_chain');
String fundAssetKey(int chain, TokenDefinition? token) =>
    token?.key ?? '$chain:native';
String _fundID() => _poolID();
String newFundRecordId() => _fundID();
BigInt _minFund(BigInt a, BigInt b) => a < b ? a : b;
BigInt _positive(BigInt a) => a < BigInt.zero ? BigInt.zero : a;

enum FundPurpose {
  unclassified,
  wallet,
  userDeposit,
  orderDeposit,
  treasury,
  fee,
  resource,
}

class FundBinding {
  FundBinding({
    this.project = '',
    this.platform = '',
    this.purpose = FundPurpose.unclassified,
    this.frozen = false,
    Map<String, BigInt>? reserved,
  }) : reserved = reserved ?? {};
  final String project, platform;
  final FundPurpose purpose;
  final bool frozen;
  final Map<String, BigInt> reserved;
  bool get classified =>
      project.isNotEmpty &&
      platform.isNotEmpty &&
      purpose != FundPurpose.unclassified;
  Map<String, Object?> toJson() => {
    'project': project,
    'platform': platform,
    'purpose': purpose.name,
    'frozen': frozen,
    'reserved': reserved.map((k, v) => MapEntry(k, v.toString())),
  };
  factory FundBinding.fromJson(Map<String, Object?> j) => FundBinding(
    project: _fs(j['project']),
    platform: _fs(j['platform']),
    purpose: FundPurpose.values.byName(_fs(j['purpose'])),
    frozen: j['frozen'] == true,
    reserved: _fm(j['reserved']).map((k, v) => MapEntry(k, _fb(v))),
  );
}

class FundSource {
  const FundSource({
    required this.id,
    required this.kind,
    required this.label,
    required this.chain,
    required this.address,
    required this.reference,
    this.project = '',
    this.platform = '',
    this.purpose = FundPurpose.unclassified,
    this.state = '',
    this.owner = '',
    this.signable = true,
    this.archived = false,
  });
  final String id, kind, label, address, project, platform, state, owner;
  final int chain;
  final FundPurpose purpose;
  final bool signable, archived;
  final Map<String, Object?> reference;
  String get accountKey => fundAccountKey(chain, address);
  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    'label': label,
    'chain': chain,
    'address': address,
    'project': project,
    'platform': platform,
    'purpose': purpose.name,
    'state': state,
    'owner': owner,
    'signable': signable,
    'archived': archived,
    'reference': reference,
  };
  factory FundSource.fromJson(Map<String, Object?> j) => FundSource(
    id: _fs(j['id']),
    kind: _fs(j['kind']),
    label: _fs(j['label']),
    chain: j['chain'] as int,
    address: _fs(j['address']),
    project: _fs(j['project']),
    platform: _fs(j['platform']),
    purpose: FundPurpose.values.byName(_fs(j['purpose'])),
    state: _fs(j['state']),
    owner: _fs(j['owner']),
    signable: j['signable'] == true,
    archived: j['archived'] == true,
    reference: _fm(j['reference']),
  );
}

class FundAccount {
  FundAccount(this.key, this.sources, this.binding, {this.conflict = false});
  final String key;
  final List<FundSource> sources;
  final FundBinding binding;
  final bool conflict;
  FundSource get primary => sources.first;
  int get chain => primary.chain;
  String get address => primary.address;
  bool get signable => sources.any((s) => s.signable && !s.archived);

  FundSource? get collectionSource {
    if (conflict || binding.frozen || !binding.classified) return null;
    final native = sources
        .where(
          (s) =>
              s.id.startsWith('pool:') &&
              s.kind == 'pool' &&
              s.signable &&
              !s.archived &&
              s.reference['seed'] is String &&
              s.project == binding.project &&
              s.platform == binding.platform &&
              (s.state == 'allocated' || s.state == 'available'),
        )
        .toList();
    // A local label or manual binding must never resolve conflicting Omni ownership.
    if (native.length != 1 ||
        sources.any(
          (s) =>
              s.kind == 'pool' &&
              !s.archived &&
              (s.project != native.single.project ||
                  s.platform != native.single.platform),
        )) {
      return null;
    }
    return native.single;
  }

  bool get hasWalletSource => sources.any((s) => s.kind == 'wallet');
  bool get hasPoolSource => sources.any((s) => s.kind == 'pool');
  bool get canFundGas =>
      hasWalletSource &&
      signable &&
      !conflict &&
      !binding.frozen &&
      sources.every((s) => s.kind == 'wallet') &&
      binding.purpose != FundPurpose.userDeposit &&
      binding.purpose != FundPurpose.orderDeposit;
  bool get needsRelease =>
      sources.any(
        (s) =>
            s.purpose == FundPurpose.orderDeposit ||
            (s.kind == 'pool' && s.state != 'allocated'),
      ) ||
      binding.purpose == FundPurpose.orderDeposit;
  String get revision => _digest(
    _poolBytes(
      jsonEncode({
        'sources': sources.map((s) => s.toJson()).toList(),
        'binding': binding.toJson(),
      }),
    ),
  );
}

class FundSnapshot {
  FundSnapshot({
    required this.account,
    required this.chain,
    required this.address,
    this.token,
    this.units,
    this.updatedAt,
    required this.attemptedAt,
    this.failed = false,
    this.previousUnits,
  });
  final String account, address;
  final int chain;
  final TokenDefinition? token;
  final BigInt? units, previousUnits;
  final int? updatedAt;
  final int attemptedAt;
  final bool failed;
  String get asset => fundAssetKey(chain, token);
  String get key => '$account|$asset';
  String get symbol => token?.symbol ?? fundNetwork(chain).nativeSymbol;
  int get decimals => token?.decimals ?? fundNetwork(chain).nativeDecimals;
  bool get stale =>
      failed ||
      updatedAt == null ||
      DateTime.now().millisecondsSinceEpoch - updatedAt! > 600000;
  Map<String, Object?> toJson() => {
    'account': account,
    'chain': chain,
    'address': address,
    'token': token?.toJson(),
    'units': units?.toString(),
    'previous': previousUnits?.toString(),
    'updated': updatedAt,
    'attempted': attemptedAt,
    'failed': failed,
  };
  factory FundSnapshot.fromJson(Map<String, Object?> j) => FundSnapshot(
    account: _fs(j['account']),
    chain: j['chain'] as int,
    address: _fs(j['address']),
    token: j['token'] == null
        ? null
        : TokenDefinition.fromJson(
            Map<String, dynamic>.from(j['token'] as Map),
          ),
    units: j['units'] == null ? null : _fb(j['units']),
    previousUnits: j['previous'] == null ? null : _fb(j['previous']),
    updatedAt: j['updated'] as int?,
    attemptedAt: _fi(j['attempted']),
    failed: j['failed'] == true,
  );
}

enum FundSweepPreset { allAssets, tokensOnly }

class FundGasWallet {
  FundGasWallet({
    required this.account,
    required this.topUpCap,
    required this.dailyCap,
  });

  final String account;
  final BigInt topUpCap, dailyCap;

  static ({BigInt topUpCap, BigInt dailyCap}) defaultLimits(int chain) {
    final network = fundNetwork(chain);
    return (
      topUpCap: network.parseAmount(network.isTron ? '50' : '0.003'),
      dailyCap: network.parseAmount(network.isTron ? '500' : '0.03'),
    );
  }

  Map<String, Object?> toJson() => {
    'account': account,
    'topUpCap': topUpCap.toString(),
    'dailyCap': dailyCap.toString(),
  };

  factory FundGasWallet.fromJson(Map<String, Object?> j) => FundGasWallet(
    account: _fs(j['account']),
    topUpCap: _fb(j['topUpCap']),
    dailyCap: _fb(j['dailyCap']),
  );
}

class SweepPolicy {
  SweepPolicy({
    required this.id,
    required this.name,
    required this.chain,
    required this.recipient,
    this.token,
    this.project = '',
    this.platform = '',
    this.purpose,
    this.account = '',
    this.priority = 0,
    this.enabled = false,
    BigInt? minimum,
    BigInt? retain,
    BigInt? maximum,
    BigInt? feeCap,
    BigInt? topUpCap,
    BigInt? dailyCap,
    BigInt? delegationCap,
    this.feeAccount = '',
    this.resourceAccount = '',
    this.rental = '',
    this.resourceOrder = const ['own', 'rental', 'burn'],
    this.version = 1,
  }) : minimum = minimum ?? BigInt.zero,
       retain = retain ?? BigInt.zero,
       maximum = maximum ?? BigInt.zero,
       feeCap = feeCap ?? BigInt.zero,
       topUpCap = topUpCap ?? BigInt.zero,
       dailyCap = dailyCap ?? BigInt.zero,
       delegationCap = delegationCap ?? BigInt.zero;
  final String id,
      name,
      project,
      platform,
      account,
      recipient,
      feeAccount,
      resourceAccount,
      rental;
  final int chain, priority, version;
  final TokenDefinition? token;
  final FundPurpose? purpose;
  final bool enabled;
  final BigInt minimum,
      retain,
      maximum,
      feeCap,
      topUpCap,
      dailyCap,
      delegationCap;
  final List<String> resourceOrder;
  String get asset => fundAssetKey(chain, token);
  bool matches(FundAccount a, TokenDefinition? t) =>
      enabled &&
      chain == a.chain &&
      asset == fundAssetKey(a.chain, t) &&
      (project.isEmpty || project == a.binding.project) &&
      (platform.isEmpty || platform == a.binding.platform) &&
      (purpose == null || purpose == a.binding.purpose) &&
      (account.isEmpty || account == a.key);
  void validate() {
    final n = fundNetwork(chain);
    n.validateAddress(recipient);
    token?.validate(n);
    if (name.trim().isEmpty ||
        [
          minimum,
          retain,
          maximum,
          feeCap,
          topUpCap,
          dailyCap,
          delegationCap,
        ].any((v) => v < BigInt.zero) ||
        (enabled && feeCap <= BigInt.zero) ||
        resourceOrder.toSet().length != resourceOrder.length ||
        resourceOrder.any((x) => !['own', 'rental', 'burn'].contains(x))) {
      throw const FundsException('invalid_policy');
    }
    if (enabled &&
        (feeAccount.isNotEmpty ||
            resourceAccount.isNotEmpty ||
            rental.isNotEmpty) &&
        dailyCap <= BigInt.zero) {
      throw const FundsException('daily_cap_required');
    }
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'chain': chain,
    'recipient': recipient,
    'token': token?.toJson(),
    'project': project,
    'platform': platform,
    'purpose': purpose?.name,
    'account': account,
    'priority': priority,
    'enabled': enabled,
    'minimum': minimum.toString(),
    'retain': retain.toString(),
    'maximum': maximum.toString(),
    'feeCap': feeCap.toString(),
    'topUpCap': topUpCap.toString(),
    'dailyCap': dailyCap.toString(),
    'delegationCap': delegationCap.toString(),
    'feeAccount': feeAccount,
    'resourceAccount': resourceAccount,
    'rental': rental,
    'resourceOrder': resourceOrder,
    'version': version,
  };
  factory SweepPolicy.fromJson(Map<String, Object?> j) => SweepPolicy(
    id: _fs(j['id']),
    name: _fs(j['name']),
    chain: j['chain'] as int,
    recipient: _fs(j['recipient']),
    token: j['token'] == null
        ? null
        : TokenDefinition.fromJson(
            Map<String, dynamic>.from(j['token'] as Map),
          ),
    project: _fs(j['project']),
    platform: _fs(j['platform']),
    purpose: j['purpose'] == null
        ? null
        : FundPurpose.values.byName(j['purpose'] as String),
    account: _fs(j['account']),
    priority: _fi(j['priority']),
    enabled: j['enabled'] == true,
    minimum: _fb(j['minimum']),
    retain: _fb(j['retain']),
    maximum: _fb(j['maximum']),
    feeCap: _fb(j['feeCap']),
    topUpCap: _fb(j['topUpCap']),
    dailyCap: _fb(j['dailyCap']),
    delegationCap: _fb(j['delegationCap']),
    feeAccount: _fs(j['feeAccount']),
    resourceAccount: _fs(j['resourceAccount']),
    rental: _fs(j['rental']),
    resourceOrder: (j['resourceOrder'] as List).cast<String>(),
    version: _fi(j['version'], 1),
  );
}

SweepPolicy? matchSweepPolicy(
  FundAccount account,
  TokenDefinition? token,
  Iterable<SweepPolicy> policies,
) {
  final matches = policies.where((p) => p.matches(account, token)).toList()
    ..sort((a, b) => b.priority.compareTo(a.priority));
  if (matches.length > 1 && matches[0].priority == matches[1].priority) {
    throw const FundsException('policy_conflict');
  }
  return matches.firstOrNull;
}

/// Typed records are stored in SQLCipher. A secure-store fallback is used in isolated tests.
class FundStore {
  FundStore(this.vault);
  final WalletVault vault;
  Future<Map<String, Object?>?> get(String kind, String id) async {
    final raw = vault._database != null
        ? await vault._macCall<String>('funds.get', {'kind': kind, 'id': id})
        : await vault._store.read('stone_wallet.funds.$kind.$id');
    return raw == null ? null : _fm(jsonDecode(raw));
  }

  Stream<Map<String, Object?>> records(String kind) async* {
    if (vault._database != null) {
      var after = '';
      while (true) {
        final rows = await vault._macRows('funds.list', {
          'kind': kind,
          'after': after,
        });
        for (final row in rows.take(200)) {
          yield _fm(jsonDecode(row['payload'] as String));
          after = row['id'] as String;
        }
        if (rows.length <= 200) break;
      }
    } else {
      final ids =
          jsonDecode(
                await vault._store.read('stone_wallet.funds.index.$kind') ??
                    '[]',
              )
              as List;
      for (final id in ids) {
        final row = await get(kind, id as String);
        if (row != null) yield row;
      }
    }
  }

  Future<void> put(String kind, String id, Map<String, Object?> row) => write([
    {'kind': kind, 'id': id, 'payload': jsonEncode(row)},
  ]);
  Future<void> write(
    List<Map<String, Object?>> rows, {
    String? lockBatch,
    List<String> sources = const [],
    String? releaseBatch,
  }) => vault._serialize(() async {
    if (vault._database != null) {
      await vault._macCall<void>('funds.write', {
        'records': rows,
        'time': DateTime.now().millisecondsSinceEpoch,
        'lock_batch': ?lockBatch,
        'sources': sources,
        'release_batch': ?releaseBatch,
      });
    } else {
      // Fallback deliberately writes the journal before any network operation.
      for (final row in rows) {
        final kind = row['kind'] as String, id = row['id'] as String;
        await vault._store.write(
          'stone_wallet.funds.$kind.$id',
          row['payload'] as String,
        );
        final ids =
            (jsonDecode(
                      await vault._store.read(
                            'stone_wallet.funds.index.$kind',
                          ) ??
                          '[]',
                    )
                    as List)
                .cast<String>()
                .toSet()
              ..add(id);
        await vault._store.write(
          'stone_wallet.funds.index.$kind',
          jsonEncode(ids.toList()),
        );
      }
    }
  });
  Future<bool> claimRental(SweepStep step, int time) {
    if (vault._database != null) {
      return vault._serialize(
        () async =>
            await vault._macCall<bool>('funds.claimRental', {
              'id': step.id,
              'time': time,
            }) ==
            true,
      );
    }
    return vault._serialize(() async {
      final row = await get('step', step.id);
      if (row == null || row['kind'] != 'rentOrder') {
        throw const FundsException('journal_corrupt');
      }
      if (row['requestStarted'] == true) return false;
      await vault._store.write(
        'stone_wallet.funds.step.${step.id}',
        jsonEncode({
          ...row,
          'requestStarted': true,
          'startedAt': time,
          'state': 'uncertain',
        }),
      );
      return true;
    });
  }

  Future<void> remove(String kind, String id) => vault._serialize(() async {
    if (vault._database != null) {
      await vault._macCall<void>('funds.delete', {'kind': kind, 'id': id});
    } else {
      final ids =
          (jsonDecode(
                  await vault._store.read('stone_wallet.funds.index.$kind') ??
                      '[]',
                )
                as List)
            ..remove(id);
      await vault._store.delete('stone_wallet.funds.$kind.$id');
      await vault._store.write(
        'stone_wallet.funds.index.$kind',
        jsonEncode(ids),
      );
    }
  });
}

class FundRepository {
  FundRepository(this.vault, this.pools) : store = FundStore(vault);
  final WalletVault vault;
  final OmniAddressPools pools;
  final FundStore store;
  final Map<String, FundAccount> accounts = {};
  Map<String, ({WalletKind kind, String name, Set<String> tags})>
  _sweepWalletGroups = {};
  Map<SweepPlatform, String> _sweepPlatformNames = {};

  List<SweepSourceOption> get sweepSourceOptions {
    final options = <SweepSourceKey, SweepSourceOption>{};
    void add(
      SweepSourceKey key,
      String label,
      String account, {
      SweepPlatform? platform,
    }) {
      final option = options.putIfAbsent(
        key,
        () => SweepSourceOption._(key, label, platform),
      );
      option._accounts.add(account);
    }

    for (final account in accounts.values) {
      for (final source in account.sources.where((s) => !s.archived)) {
        if (source.kind == 'pool') {
          final owner = (project: source.project, code: source.platform);
          final label = _sweepPlatformNames[owner];
          if (label != null) {
            add(
              (SweepSourceKind.omni, jsonEncode([owner.project, owner.code])),
              label,
              account.key,
              platform: owner,
            );
          }
        } else if (source.kind == 'wallet' && !account.hasPoolSource) {
          final id = _fs(source.reference['group']);
          final group = _sweepWalletGroups[id];
          if (group == null) continue;
          add(
            (
              group.kind == WalletKind.mnemonic
                  ? SweepSourceKind.mnemonic
                  : SweepSourceKind.privateKey,
              id,
            ),
            group.name,
            account.key,
          );
          for (final tag in group.tags.where((tag) => tag.isNotEmpty)) {
            add((SweepSourceKind.importTag, tag), tag, account.key);
          }
        }
      }
    }
    return options.values.toList()..sort((a, b) {
      final kind = a.kind.index.compareTo(b.kind.index);
      return kind != 0 ? kind : a.label.compareTo(b.label);
    });
  }

  final Map<String, FundSnapshot> snapshots = {};
  final Map<String, SweepPolicy> policies = {};
  final Map<int, FundGasWallet> gasWallets = {};
  final Map<String, String> projects = {};
  final Map<String, Map<String, Object?>> settings = {};

  Future<void> load() async {
    snapshots.clear();
    policies.clear();
    projects.clear();
    settings.clear();
    gasWallets.clear();
    for (final chain in [56, tronMainnetNetwork.id]) {
      final wallet = await readGasWallet(chain);
      if (wallet != null) gasWallets[chain] = wallet;
    }
    await for (final row in store.records('snapshot')) {
      final s = FundSnapshot.fromJson(row);
      snapshots[s.key] = s;
    }
    policies.addAll(await _readPolicies());
    await for (final row in store.records('project')) {
      projects[row['id'] as String] = row['name'] as String;
    }
    await for (final row in store.records('monitor')) {
      settings[row['id'] as String] = row;
    }
    await refreshSources();
  }

  Future<void> saveProject(String id, String name) async {
    if (name.trim().isEmpty) throw const FundsException('project_required');
    await store.put('project', id, {'id': id, 'name': name.trim()});
    projects[id] = name.trim();
  }

  Future<Map<String, SweepPolicy>> _readPolicies() async {
    final result = <String, SweepPolicy>{};
    await for (final row in store.records('policy')) {
      final policy = SweepPolicy.fromJson(row);
      result[policy.id] = policy;
    }
    return result;
  }

  Future<void> savePolicy(SweepPolicy p) async {
    p.validate();
    await store.put('policy', p.id, p.toJson());
    policies[p.id] = p;
  }

  Future<FundGasWallet?> readGasWallet(int chain) async {
    final row = await store.get('gas_wallet', '$chain');
    return row == null ? null : FundGasWallet.fromJson(row);
  }

  Future<void> createGasWallet(
    int chain,
    WalletAccount generated, {
    required String name,
    required String accountName,
  }) async {
    final network = fundNetwork(chain);
    final current = await readGasWallet(chain);
    final defaults = FundGasWallet.defaultLimits(chain);
    final wallet = FundGasWallet(
      account: fundAccountKey(chain, generated.addressFor(network)),
      topUpCap: current?.topUpCap ?? defaults.topUpCap,
      dailyCap: current?.dailyCap ?? defaults.dailyCap,
    );
    final rows = [
      WalletImportRow(chain: '$chain', privateKey: generated.privateKeyHex),
    ];
    final native = vault._database != null;
    final result = native
        ? await vault._macImportPrivateRows(
            rows,
            [network],
            selectImported: false,
            nameForWallet: (_) => name,
            accountName: accountName,
            gasWallet: wallet,
          )
        : await vault.importPrivateKeyRows(
            rows,
            nameForWallet: (_) => name,
            accountName: accountName,
          );
    final failure = result.errors.firstOrNull?.message;
    if (failure != null) {
      // A retry may see the same wallet if its save already committed.
      if (failure.code != MessageCode.msgDuplicateEntrySkipped ||
          (native && (await readGasWallet(chain))?.account != wallet.account)) {
        throw WalletInputException.fromMessage(failure);
      }
    }
    if (native) {
      gasWallets[chain] = wallet;
    } else {
      await configureGasWallet(chain, wallet);
    }
  }

  Future<void> configureGasWallet(int chain, FundGasWallet? wallet) async {
    fundNetwork(chain);
    if (wallet == null) {
      await store.remove('gas_wallet', '$chain');
      gasWallets.remove(chain);
      return;
    }
    await refreshSources();
    final account = accounts[wallet.account];
    if (account == null || account.chain != chain || !account.canFundGas) {
      throw const FundsException('invalid_sponsor');
    }
    if (wallet.topUpCap <= BigInt.zero || wallet.dailyCap < wallet.topUpCap) {
      throw const FundsException('invalid_gas_limits');
    }
    await signingAccount(account);
    await store.put('gas_wallet', '$chain', wallet.toJson());
    gasWallets[chain] = wallet;
  }

  Future<void> bind(Iterable<String> keys, FundBinding binding) async {
    if (binding.project.isNotEmpty && !projects.containsKey(binding.project)) {
      throw const FundsException('project_required');
    }
    await store.write([
      for (final key in keys)
        {'kind': 'binding', 'id': key, 'payload': jsonEncode(binding.toJson())},
    ]);
    await refreshSources();
  }

  Future<void> configureMonitor(
    String project,
    bool enabled, {
    int seconds = 300,
  }) async {
    if (seconds < 30 || seconds > 86400) {
      throw const FundsException('invalid_interval');
    }
    final row = <String, Object?>{
      'id': project,
      'enabled': enabled,
      'seconds': seconds,
    };
    await store.put('monitor', project, row);
    settings[project] = row;
  }

  Future<void> refreshSources() async {
    final sources = <String, List<FundSource>>{};
    void add(FundSource s) {
      (sources[s.accountKey] ??= []).add(s);
    }

    final walletGroups =
        <String, ({WalletKind kind, String name, Set<String> tags})>{};
    final platformNames = <SweepPlatform, String>{};
    if (vault._workerGrant case final grant?) {
      grant.sponsors.forEach(add);
    } else {
      await for (final entry in vault.walletBalanceEntries()) {
        if (!walletGroups.containsKey(entry.groupId)) {
          final names = <String>{};
          if (vault._database != null) {
            var after = 0;
            while (true) {
              final page = await vault.loadWalletAliases(
                entry.groupId,
                after: after,
              );
              for (final a in page.take(50)) {
                names.add(a.platform);
                after = a.id;
              }
              if (page.length <= 50) break;
            }
          }
          walletGroups[entry.groupId] = (
            kind: entry.kind,
            name: entry.groupName,
            tags: names,
          );
        }
        for (final chain in [56, tronMainnetNetwork.id]) {
          if (entry.preferredNetworkId != null &&
              entry.preferredNetworkId != chain) {
            continue;
          }
          final aliases = walletGroups[entry.groupId]!.tags;
          add(
            FundSource(
              id: 'wallet:${entry.id}',
              kind: 'wallet',
              label: entry.displayName,
              chain: chain,
              address: entry.addressFor(fundNetwork(chain)),
              platform: aliases.length == 1 ? aliases.single : '',
              signable: !entry.legacyAddressMode,
              reference: {'entry': entry.id, 'group': entry.groupId},
            ),
          );
        }
      }
    }
    if (vault._database != null) {
      final poolProjects = await pools.projects();
      final byService = {for (final p in poolProjects) p.id: p};
      final remote = <String, Map<String, Object?>>{};
      for (final p in poolProjects) {
        projects[p.id] = p.name;
        if (!p.archived) {
          for (final platform in p.platforms) {
            platformNames[(project: p.id, code: platform.code)] =
                '${p.name} · ${platform.name}';
          }
        }
        final platforms = {
          ...p.platforms.map((v) => v.code),
          ...await pools._db<List<Object?>>('localPlatforms', {
                'service': p.id,
              }) ??
              [],
        };
        for (final platform in platforms) {
          final snap = await pools.snapshot(p.connection, platform as String);
          for (final raw in (snap['addresses'] as List? ?? [])) {
            final r = _fm(raw);
            remote['${p.id}|$platform|${r['chain']}|${r['address']}'] = r;
          }
        }
      }
      var after = 0;
      while (true) {
        final rows = await vault._macRows('funds.poolBatches', {
          'after': after,
        });
        for (final r in rows) {
          after = r['sequence'] as int;
          final service = r['service'] as String,
              platform = r['platform'] as String;
          final p = byService[service];
          final chain = r['chain'] == 'bsc' ? 56 : tronMainnetNetwork.id;
          final payload = _fm(jsonDecode(r['payload'] as String));
          final addresses = (payload['addresses'] as List).map(_fm).toList();
          for (final (i, a) in addresses.indexed) {
            final address = a['address'] as String;
            final status = remote['$service|$platform|${r['chain']}|$address'];
            final state = _fs(status?['state']);
            final purpose = status?['kind'] == 'collection_order'
                ? FundPurpose.orderDeposit
                : state == 'allocated'
                ? FundPurpose.userDeposit
                : FundPurpose.unclassified;
            add(
              FundSource(
                id: 'pool:${r['id']}:$i',
                kind: 'pool',
                label: '${p?.name ?? service} · $platform',
                chain: chain,
                address: address,
                project: service,
                platform: platform,
                purpose: purpose,
                state: state,
                owner: _fs(status?['owner']),
                archived: p == null || p.archived,
                reference: {
                  'service': service,
                  'platform': platform,
                  'seed': r['seed'],
                  'index': (r['first_index'] as int) + i,
                  'batch': r['id'],
                },
              ),
            );
          }
        }
        if (rows.length < 100) break;
      }
      // Remote public addresses can be monitored even when this device has no seed.
      for (final r in remote.entries) {
        final parts = r.key.split('|');
        final chain = r.value['chain'] == 'bsc' ? 56 : tronMainnetNetwork.id;
        final address = r.value['address'] as String;
        if (sources[fundAccountKey(chain, address)]?.any(
              (s) =>
                  s.kind == 'pool' &&
                  s.project == parts[0] &&
                  s.platform == parts[1],
            ) ==
            true) {
          continue;
        }
        add(
          FundSource(
            id: 'remote:${_digest(_poolBytes(r.key))}',
            kind: 'pool',
            label: '${projects[parts[0]] ?? parts[0]} · ${parts[1]}',
            chain: chain,
            address: address,
            project: parts[0],
            platform: parts[1],
            state: _fs(r.value['state']),
            owner: _fs(r.value['owner']),
            purpose: r.value['kind'] == 'collection_order'
                ? FundPurpose.orderDeposit
                : r.value['state'] == 'allocated'
                ? FundPurpose.userDeposit
                : FundPurpose.unclassified,
            signable: false,
            archived: byService[parts[0]]?.archived ?? true,
            reference: {},
          ),
        );
      }
    }
    final bindings = <String, FundBinding>{};
    final freshAccounts = <String, FundAccount>{};
    for (final e in sources.entries) {
      final raw = await store.get('binding', e.key);
      if (raw != null) bindings[e.key] = FundBinding.fromJson(raw);
      final pool = e.value.where((s) => s.kind == 'pool').toList();
      final inferred = pool
          .map((s) => '${s.project}|${s.platform}|${s.purpose.name}')
          .toSet();
      final first = pool.firstOrNull ?? e.value.first;
      final binding =
          bindings[e.key] ??
          FundBinding(
            project: first.project,
            platform: first.platform,
            purpose: first.purpose,
          );
      freshAccounts[e.key] = FundAccount(
        e.key,
        e.value,
        binding,
        conflict: raw == null && inferred.length > 1,
      );
    }
    accounts
      ..clear()
      ..addAll(freshAccounts);
    _sweepWalletGroups = walletGroups;
    _sweepPlatformNames = platformNames;
  }

  Future<void> refreshCollectionScope(String project, String platform) async {
    final connection = (await pools.projects())
        .where((entry) => entry.id == project && !entry.archived)
        .firstOrNull;
    if (connection == null ||
        !connection.platforms.any((entry) => entry.code == platform)) {
      throw const FundsException('binding_changed');
    }
    try {
      await pools.sync(connection.connection, platform);
    } on AddressPoolException {
      throw const FundsException('binding_changed');
    }
  }

  Future<void> validateCurrent(FundAccount a) async {
    final raw = await store.get('binding', a.key);
    final inferred =
        a.sources.where((s) => s.kind == 'pool').firstOrNull ?? a.primary;
    final current = raw == null
        ? FundBinding(
            project: inferred.project,
            platform: inferred.platform,
            purpose: inferred.purpose,
          )
        : FundBinding.fromJson(raw);
    if (jsonEncode(current.toJson()) != jsonEncode(a.binding.toJson()) ||
        current.frozen) {
      throw const FundsException('binding_changed');
    }
    if (vault._database == null) return;
    final registered = await pools.projects();
    if (registered.any((p) => p.id == a.binding.project && p.archived)) {
      throw const FundsException('binding_changed');
    }
    for (final source in a.sources.where(
      (s) => s.kind == 'pool' && s.signable,
    )) {
      final project = registered
          .where((p) => p.id == source.project)
          .firstOrNull;
      if (project == null ||
          project.archived ||
          !project.platforms.any(
            (platform) => platform.code == source.platform,
          )) {
        throw const FundsException('binding_changed');
      }
      var snapshot = await pools.snapshot(project.connection, source.platform);
      final syncedAt = DateTime.tryParse(_fs(snapshot['synced_at']));
      final age = syncedAt == null ? null : DateTime.now().difference(syncedAt);
      if (age == null || age.isNegative || age > const Duration(minutes: 2)) {
        await refreshCollectionScope(source.project, source.platform);
        snapshot = await pools.snapshot(project.connection, source.platform);
      }
      final row = (snapshot['addresses'] as List? ?? [])
          .map(_fm)
          .where(
            (r) =>
                r['chain'] == (source.chain == 56 ? 'bsc' : 'tron') &&
                fundAddress(source.chain, _fs(r['address'])) ==
                    fundAddress(source.chain, source.address),
          )
          .firstOrNull;
      if ((row?['kind'] == 'collection_order') !=
              (source.purpose == FundPurpose.orderDeposit) ||
          _fs(row?['state']) != source.state ||
          _fs(row?['owner']) != source.owner ||
          (row?['wallet_id'] != null &&
              row?['wallet_id'] != source.reference['seed']) ||
          (row?['batch_id'] != null &&
              row?['batch_id'] != source.reference['batch'])) {
        throw const FundsException('binding_changed');
      }
    }
  }

  Future<WalletAccount> signingAccount(
    FundAccount account, {
    bool nativePoolOnly = false,
  }) async {
    if (!account.signable) throw const FundsException('cannot_sign');
    final sources = nativePoolOnly
        ? [?account.collectionSource]
        : account.sources.where((s) => s.signable && !s.archived);
    for (final s in sources) {
      WalletAccount? key;
      if (s.kind == 'wallet') {
        key = await vault.signingWalletAccount(s.reference['entry'] as String);
      } else {
        final phrase = await vault._macCall<String>('funds.poolSeed', {
          'id': s.reference['seed'],
          'service': s.reference['service'],
          'platform': s.reference['platform'],
        });
        if (phrase != null) {
          final i = s.reference['index'] as int;
          key = WalletAccount.fromMnemonic(
            phrase,
            evmPath: "m/44'/60'/2'/0/$i",
            tronPath: "m/44'/195'/2'/0/$i",
          );
        }
      }
      if (key != null &&
          !key.legacyAddressMode &&
          fundAccountKey(
                account.chain,
                key.addressFor(fundNetwork(account.chain)),
              ) ==
              account.key) {
        return key;
      }
    }
    throw const FundsException('key_mismatch');
  }
}

class FundMonitor extends ChangeNotifier {
  FundMonitor(this.repository, this.makeService);
  final FundRepository repository;
  final EvmNetworkService Function(int) makeService;
  bool running = false, stopped = false;
  int checked = 0, total = 0;
  Timer? _timer;
  final Map<String, DateTime> _next = {};
  Future<void> start() async {
    stopped = false;
    _timer ??= Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(tick().catchError((Object _) {})),
    );
  }

  Future<void> tick() async {
    if (running || stopped) return;
    for (final e in repository.settings.entries.toList()) {
      if (e.value['enabled'] == true &&
          !DateTime.now().isBefore(_next[e.key] ?? DateTime(2000))) {
        _next[e.key] = DateTime.now().add(
          Duration(seconds: _fi(e.value['seconds'], 300)),
        );
        await scan(project: e.key);
      }
    }
  }

  Future<void> scan({String? project}) async {
    if (running || stopped) return;
    running = true;
    checked = 0;
    notifyListeners();
    try {
      await repository.refreshSources();
      final accounts = repository.accounts.values
          .where(
            (a) =>
                (project == null || a.binding.project == project) &&
                a.sources.any((s) => !s.archived),
          )
          .toList();
      total = accounts.length;
      final tokens = await repository.vault.loadTokens();
      for (var offset = 0; offset < accounts.length && !stopped; offset += 3) {
        await Future.wait(
          accounts.skip(offset).take(3).map((a) async {
            final catalog = <String, TokenDefinition>{
              for (final t in [
                ...tokens,
                ...repository.policies.values
                    .map((p) => p.token)
                    .whereType<TokenDefinition>(),
              ])
                if (t.networkId == a.chain) t.key: t,
            };
            for (final token in <TokenDefinition?>[null, ...catalog.values]) {
              if (stopped) break;
              final id = '${a.key}|${fundAssetKey(a.chain, token)}',
                  old = repository.snapshots[id];
              final now = DateTime.now().millisecondsSinceEpoch;
              BigInt? units;
              var failed = false;
              try {
                final rpc = makeService(a.chain);
                units = token == null
                    ? (await rpc.getNativeBalanceForAddress(a.address)).getInWei
                    : await rpc.getTokenBalanceForAddress(a.address, token);
              } catch (_) {
                failed = true;
              }
              final snap = FundSnapshot(
                account: a.key,
                chain: a.chain,
                address: a.address,
                token: token,
                units: failed ? old?.units : units,
                updatedAt: failed ? old?.updatedAt : now,
                attemptedAt: now,
                failed: failed,
                previousUnits: old?.units,
              );
              await repository.store.put('snapshot', id, snap.toJson());
              repository.snapshots[id] = snap;
            }
            checked++;
          }),
        );
        if (!stopped) notifyListeners();
      }
    } finally {
      running = false;
      if (!stopped) notifyListeners();
    }
  }

  void stop() {
    stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
