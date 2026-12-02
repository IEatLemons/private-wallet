part of 'wallet_core.dart';

class SweepStep {
  SweepStep({
    required this.id,
    required this.batch,
    required this.kind,
    required this.source,
    required this.recipient,
    required this.policy,
    required this.beneficiary,
    required this.amount,
    required this.feeLimit,
    this.token,
    this.resource = '',
    this.quote,
    this.baseline,
    this.state = 'ready',
    this.signed,
    this.orderId = '',
    this.error = '',
    this.actualFee,
    this.requestStarted = false,
    this.orderRef = '',
    this.startedAt,
    this.estimatedFee,
    this.broadcastAttempted = false,
    this.manualReason = '',
  });
  final String id,
      batch,
      kind,
      source,
      recipient,
      policy,
      beneficiary,
      resource,
      orderRef;
  final BigInt amount, feeLimit;
  final BigInt? estimatedFee;
  final TokenDefinition? token;
  final ResourceQuote? quote;
  final BigInt? baseline;
  String state, error, orderId, manualReason;
  bool requestStarted;
  bool broadcastAttempted;
  SignedChainTransaction? signed;
  BigInt? actualFee;
  int? startedAt;
  bool get terminal => ['confirmed', 'cancelled', 'failed'].contains(state);
  bool get resourceStep => kind == 'delegate' || kind == 'reclaim';
  Map<String, Object?> toJson() => {
    'id': id,
    'batch': batch,
    'kind': kind,
    'source': source,
    'recipient': recipient,
    'policy': policy,
    'beneficiary': beneficiary,
    'amount': amount.toString(),
    'feeLimit': feeLimit.toString(),
    'token': token?.toJson(),
    'resource': resource,
    'quote': quote?.toJson(),
    'baseline': baseline?.toString(),
    'state': state,
    'signed': signed?.toJson(),
    'orderId': orderId,
    'manualReason': manualReason,
    'orderRef': orderRef,
    'error': error,
    'actualFee': actualFee?.toString(),
    'requestStarted': requestStarted,
    'broadcastAttempted': broadcastAttempted,
    'startedAt': startedAt,
    'estimatedFee': estimatedFee?.toString(),
  };
  factory SweepStep.fromJson(Map<String, Object?> j) => SweepStep(
    id: _fs(j['id']),
    batch: _fs(j['batch']),
    kind: _fs(j['kind']),
    source: _fs(j['source']),
    recipient: _fs(j['recipient']),
    policy: _fs(j['policy']),
    beneficiary: _fs(j['beneficiary']),
    amount: _fb(j['amount']),
    feeLimit: _fb(j['feeLimit']),
    token: j['token'] == null
        ? null
        : TokenDefinition.fromJson(
            Map<String, dynamic>.from(j['token'] as Map),
          ),
    resource: _fs(j['resource']),
    quote: j['quote'] == null ? null : ResourceQuote.fromJson(_fm(j['quote'])),
    baseline: j['baseline'] == null ? null : _fb(j['baseline']),
    state: _fs(j['state']),
    signed: j['signed'] == null
        ? null
        : SignedChainTransaction.fromJson(_fm(j['signed'])),
    orderId: _fs(j['orderId']),
    manualReason: _fs(j['manualReason']),
    error: _fs(j['error']),
    actualFee: j['actualFee'] == null ? null : _fb(j['actualFee']),
    requestStarted: j['requestStarted'] == true,
    broadcastAttempted: j.containsKey('broadcastAttempted')
        ? j['broadcastAttempted'] == true
        : j['signed'] != null,
    orderRef: _fs(j['orderRef']),
    startedAt: j['startedAt'] as int?,
    estimatedFee: j['estimatedFee'] == null ? null : _fb(j['estimatedFee']),
  );
}

class SweepPlan {
  SweepPlan({
    required this.id,
    required this.createdAt,
    required this.steps,
    required this.bindings,
    required this.policies,
    required this.skipped,
    required this.releases,
    this.state = 'preview',
    this.automaticRule = '',
    this.automaticRevision = '',
    this.recurringRule = '',
    this.recurringRevision = '',
    this.oneTime = false,
    this.platformPolicyIds = const {},
    Map<String, BigInt>? charges,
  }) : charges = charges ?? {};
  final String id,
      automaticRule,
      automaticRevision,
      recurringRule,
      recurringRevision;
  final int createdAt;
  final bool oneTime;
  final Set<String> platformPolicyIds;

  bool _usesWalletPolicy(String id) =>
      oneTime && !platformPolicyIds.contains(id);
  final List<SweepStep> steps;
  final Map<String, String> bindings, skipped, releases;
  final Map<String, Map<String, Object?>> policies;
  final Map<String, BigInt> charges;
  String state;
  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt,
    'automaticRule': automaticRule,
    'automaticRevision': automaticRevision,
    if (recurringRule.isNotEmpty) 'recurringRule': recurringRule,
    if (recurringRule.isNotEmpty) 'recurringRevision': recurringRevision,
    'steps': steps.map((s) => s.id).toList(),
    'bindings': bindings,
    'policies': policies,
    'skipped': skipped,
    'releases': releases,
    'state': state,
    if (oneTime) 'oneTime': true,
    if (platformPolicyIds.isNotEmpty)
      'platformPolicyIds': platformPolicyIds.toList()..sort(),
    'charges': charges.map((k, v) => MapEntry(k, v.toString())),
  };
  factory SweepPlan.fromJson(Map<String, Object?> j, List<SweepStep> steps) =>
      SweepPlan(
        id: _fs(j['id']),
        createdAt: j['createdAt'] as int,
        automaticRule: _fs(j['automaticRule']),
        automaticRevision: _fs(j['automaticRevision']),
        recurringRule: _fs(j['recurringRule']),
        recurringRevision: _fs(j['recurringRevision']),
        steps: steps,
        bindings: _fm(j['bindings']).map((k, v) => MapEntry(k, v as String)),
        policies: _fm(j['policies']).map((k, v) => MapEntry(k, _fm(v))),
        skipped: _fm(j['skipped']).map((k, v) => MapEntry(k, v as String)),
        releases: _fm(j['releases']).map((k, v) => MapEntry(k, v as String)),
        state: _fs(j['state']),
        oneTime: j['oneTime'] == true,
        platformPolicyIds: (j['platformPolicyIds'] as List? ?? const [])
            .cast<String>()
            .toSet(),
        charges: _fm(j['charges']).map((k, v) => MapEntry(k, _fb(v))),
      );
}

class FundController extends ChangeNotifier {
  FundController({
    required this.repository,
    required this.makeService,
    http.Client Function()? providerClient,
  }) : monitor = FundMonitor(repository, makeService),
       _providerClient = providerClient;
  final FundRepository repository;
  final EvmNetworkService Function(int) makeService;
  final http.Client Function()? _providerClient;
  final FundMonitor monitor;
  late final automation = FundAutomation(this);
  final Map<String, SweepPlan> batches = {};
  final Map<String, RentalProviderConfig> providers = {};
  final Map<String, Map<String, Object?>> singleTransactions = {};
  final _submissionLocks = <String>{};
  late final recurring = FundRecurringSweeps(this);
  Timer? _poll;
  bool initialized = false,
      busy = false,
      _polling = false,
      _closed = false,
      _cancel = false;
  String error = '';
  FundStore get store => repository.store;
  Future<void>? _initializing;
  Future<void> initialize() => initialized
      ? Future.value()
      : _initializing ??= _initialize().whenComplete(
          () => _initializing = null,
        );
  Future<void> _initialize() async {
    final vault = repository.vault;
    final managed = await vault.background._managed();
    await repository.load();
    await for (final row in store.records('provider')) {
      final p = RentalProviderConfig.fromJson(row);
      providers[p.id] = p;
    }
    final allSteps = <String, SweepStep>{};
    await for (final row in store.records('step')) {
      final s = SweepStep.fromJson(row);
      allSteps[s.id] = s;
    }
    await for (final row in store.records('batch')) {
      final steps = (row['steps'] as List)
          .map((id) => allSteps[id])
          .whereType<SweepStep>()
          .toList();
      if (steps.length != (row['steps'] as List).length) {
        throw const FundsException('journal_corrupt');
      }
      final plan = SweepPlan.fromJson(row, steps);
      if (!vault._workerMode &&
          !managed.contains(OmniBackground.sweepId(plan.automaticRule)) &&
          ['running', 'approved', 'waiting'].contains(plan.state)) {
        plan.state = plan.recurringRule.isEmpty ? 'paused' : 'waiting';
        await store.put('batch', plan.id, plan.toJson());
      }
      batches[plan.id] = plan;
    }
    await for (final row in store.records('transaction')) {
      if (row['step'] == null) singleTransactions[row['hash'] as String] = row;
    }
    if (_closed) return;
    await automation._load();
    if (_closed) return;
    automation.addListener(_changed);
    initialized = true;
    if (vault._workerMode) return;
    monitor.addListener(_changed);
    await monitor.start();
    await recurring._load();
    if (_closed) return;
    _poll = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_pollFunds().catchError((Object _) {})),
    );
    unawaited(_pollFunds().catchError((Object _) {}));
    _changed();
  }

  Future<void> _pollFunds() async {
    await reconcile();
    await recurring.run();
  }

  void _changed() {
    if (!_closed) notifyListeners();
  }

  Future<void> saveProvider(RentalProviderConfig p, String? apiKey) async {
    p.validate();
    final affected = automation.rules
        .where((rule) => rule.policy.rental == p.id)
        .map((rule) => rule.policy.id)
        .toList();
    for (final id in affected) {
      await automation.disable(id);
    }
    for (final rule
        in recurring.rules
            .where(
              (rule) =>
                  recurring.enabled(rule.id) &&
                  rule.platformProviders.containsKey(p.id),
            )
            .toList()) {
      await recurring.pause(rule, reason: 'policy_changed');
    }
    if (apiKey != null) {
      await repository.vault._store.write(
        'stone_wallet.funds.provider_key.${p.id}',
        apiKey,
      );
    }
    await store.put('provider', p.id, p.toJson());
    providers[p.id] = p;
    _changed();
  }

  Future<HttpResourceProvider> _provider(String id) async {
    final p = providers[id];
    if (p == null || !p.enabled) {
      throw const FundsException('provider_unconfigured');
    }
    return HttpResourceProvider(
      p,
      apiKey:
          await repository.vault._store.read(
            'stone_wallet.funds.provider_key.$id',
          ) ??
          '',
      client: _providerClient?.call(),
    );
  }

  FundAccount _account(String id) =>
      repository.accounts[id] ?? (throw const FundsException('source_missing'));
  Future<void> _saveStep(SweepStep s) async {
    await store.put('step', s.id, s.toJson());
    _changed();
  }

  Future<void> _savePlan(SweepPlan p) async {
    await store.put('batch', p.id, p.toJson());
    _changed();
  }

  Future<bool> _pending(String source, {String? hash}) async {
    await for (final r in store.records('transaction')) {
      if (r['source'] == source &&
          r['hash'] != hash &&
          !['confirmed', 'failed'].contains(r['state'])) {
        return true;
      }
    }
    return false;
  }

  Future<void> _validateSingle(PreparedWalletTransfer transfer) async {
    final source = fundAccountKey(transfer.network.id, transfer.sender),
        a = repository
            .accounts[fundAccountKey(transfer.network.id, transfer.sender)];
    if (a == null) return;
    if (a.binding.frozen) throw const FundsException('frozen');
    await repository.validateCurrent(a);
    if (a.needsRelease) throw const FundsException('release_required');
    final rpc = makeService(transfer.network.id),
        asset = fundAssetKey(transfer.network.id, transfer.token);
    final raw = transfer.token == null
        ? (await rpc.getNativeBalanceForAddress(transfer.sender)).getInWei
        : await rpc.getTokenBalanceForAddress(transfer.sender, transfer.token!);
    if (raw - transfer.amount < (a.binding.reserved[asset] ?? BigInt.zero)) {
      throw const FundsException('balance_changed');
    }
    final native = (await rpc.getNativeBalanceForAddress(
      transfer.sender,
    )).getInWei;
    final value = transfer.token == null ? transfer.amount : BigInt.zero;
    if (native -
            value -
            _minFund(_positive(native - value), transfer.maximumFee) <
        (a.binding.reserved[fundAssetKey(a.chain, null)] ?? BigInt.zero)) {
      throw const FundsException('balance_changed');
    }
    assert(source == a.key);
  }

  Future<void> _saveSingle(
    Map<String, Object?> row, {
    bool lock = false,
  }) async {
    final source = row['source'] as String;
    final terminal = ['confirmed', 'failed'].contains(row['state']);
    await store.write(
      [
        {'kind': 'transaction', 'id': row['hash'], 'payload': jsonEncode(row)},
      ],
      lockBatch: lock ? 'single:${row['hash']}' : null,
      sources: [
        source,
        ...?repository.accounts[source]?.sources
            .where((s) => s.kind == 'wallet')
            .map((s) => s.id),
      ],
      releaseBatch: terminal ? 'single:${row['hash']}' : null,
    );
    singleTransactions[row['hash'] as String] = row;
    _changed();
  }

  Future<String> submitSingle(PreparedWalletTransfer transfer) async {
    if (!initialized) throw const FundsException('journal_corrupt');
    final source = fundAccountKey(transfer.network.id, transfer.sender);
    if (_submissionLocks.contains(source)) {
      throw const FundsException('source_busy');
    }
    _submissionLocks.add(source);
    try {
      if (await _pending(source) ||
          batches.values.any(
            (p) =>
                !['completed', 'cancelled', 'failed'].contains(p.state) &&
                p.bindings.containsKey(source),
          )) {
        throw const FundsException('source_busy');
      }
      await repository.refreshSources();
      await _validateSingle(transfer);
      if (_closed) throw const FundsException('batch_state');
      final signed = await transfer.sign();
      final record = <String, Object?>{
        'id': signed.hash,
        'hash': signed.hash,
        'source': source,
        'state': 'signed',
        'signed': signed.toJson(),
        'recipient': transfer.recipient,
        'amount': transfer.amount.toString(),
        'token': transfer.token?.toJson(),
        'feeCap': transfer.maximumFee.toString(),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'broadcastAttempted': false,
      };
      await _saveSingle(record, lock: true);
      try {
        if (_closed) throw const FundsException('batch_state');
        await _validateSingle(transfer);
        record['broadcastAttempted'] = true;
        await _saveSingle(record);
        if (_closed) throw const FundsException('batch_state');
        transfer.checkSigningAuthorization();
        await makeService(transfer.network.id).broadcastSigned(signed);
        record['state'] = 'pending';
      } catch (_) {
        record['state'] = record['broadcastAttempted'] == true
            ? 'uncertain'
            : 'failed';
        await _saveSingle(record);
        rethrow;
      }
      await _saveSingle(record);
      return signed.hash;
    } finally {
      _submissionLocks.remove(source);
    }
  }

  Future<void> rebroadcastSingle(
    String hash, {
    WalletApproval? authorization,
  }) async {
    _protection?.consume(authorization, WalletApprovalPurpose.transfer, hash);
    if (!initialized) throw const FundsException('journal_corrupt');
    final row = await store.get('transaction', hash);
    if (row == null ||
        row['step'] != null ||
        ['confirmed', 'failed'].contains(row['state'])) {
      throw const FundsException('batch_state');
    }
    final signed = SignedChainTransaction.fromJson(_fm(row['signed'])),
        source = row['source'] as String;
    if (_submissionLocks.contains(source) ||
        await _pending(source, hash: hash)) {
      throw const FundsException('source_busy');
    }
    _submissionLocks.add(source);
    try {
      final rpc = makeService(signed.networkId),
          token = row['token'] == null
              ? null
              : TokenDefinition.fromJson(
                  Map<String, dynamic>.from(row['token'] as Map),
                );
      final receipt = await rpc.fundReceipt(
        signed,
        recipient: row['recipient'] as String?,
        amount: _fb(row['amount']),
        token: token,
      );
      if (receipt.state != 'pending') {
        row['state'] = receipt.state == 'mismatch' ? 'failed' : receipt.state;
        await _saveSingle(row);
        return;
      }
      if (signed.expiration != null &&
          signed.expiration! <= DateTime.now().millisecondsSinceEpoch) {
        throw const FundsException('preview_expired');
      }
      await repository.refreshSources();
      final review = PreparedWalletTransfer._(
        fee: BigInt.zero,
        maximumFee: _fb(row['feeCap']),
        network: rpc.network,
        sender: signed.sender,
        recipient: _fs(row['recipient']),
        amount: _fb(row['amount']),
        token: token,
        sign: () async => signed,
        broadcast: rpc.broadcastSigned,
      );
      await _validateSingle(review);
      if (_closed) throw const FundsException('batch_state');
      row['broadcastAttempted'] = true;
      await _saveSingle(row);
      try {
        _protection?.checkSession(authorization);
        await rpc.broadcastSigned(signed);
        row['state'] = 'pending';
      } catch (_) {
        row['state'] = 'uncertain';
        await _saveSingle(row);
        rethrow;
      }
      await _saveSingle(row);
    } finally {
      _submissionLocks.remove(source);
    }
  }

  Future<BigInt> _dailyUsed(String policy) async {
    var total = BigInt.zero;
    final today = DateTime.now();
    await for (final r in store.records('budget')) {
      final date = DateTime.fromMillisecondsSinceEpoch(r['time'] as int);
      if (r['policy'] == policy &&
          r['released'] != true &&
          date.year == today.year &&
          date.month == today.month &&
          date.day == today.day) {
        total += _fb(r['amount']);
      }
    }
    return total;
  }

  String _budgetID(String batch, String policy) {
    final now = DateTime.now();
    return '$batch:$policy:${now.year}-${now.month}-${now.day}';
  }

  Future<void> _ensureDailyBudget(SweepPlan plan, String policyID) async {
    final id = _budgetID(plan.id, policyID);
    if (await store.get('budget', id) != null) return;
    var remaining = BigInt.zero;
    for (final s in plan.steps.where(
      (s) => s.policy == policyID && !s.terminal && s.signed == null,
    )) {
      if (s.kind == 'topup' || s.kind == 'rentalPayment') {
        remaining += s.amount + s.feeLimit;
      }
      if (s.resourceStep) {
        remaining += s.feeLimit;
      }
      if (s.kind == 'rentOrder' &&
          !s.requestStarted &&
          s.quote!.paymentMode == 'prepaid') {
        remaining += s.amount;
      }
    }
    if (remaining == BigInt.zero) return;
    final policy =
        repository.policies[policyID] ??
        SweepPolicy.fromJson(plan.policies[policyID]!);
    if (await _dailyUsed(policyID) + remaining > policy.dailyCap) {
      throw const FundsException('daily_cap');
    }
    await store.put('budget', id, {
      'id': id,
      'batch': plan.id,
      'policy': policyID,
      'amount': remaining.toString(),
      'time': DateTime.now().millisecondsSinceEpoch,
      'released': false,
    });
  }

  Future<SweepPlan> preview(
    Set<String> snapshotKeys, {
    Map<String, String> releases = const {},
  }) => _preview(
    snapshotKeys
        .map((key) => repository.snapshots[key])
        .whereType<FundSnapshot>(),
    releases: releases,
  );

  Future<SweepPlan> previewOneTime({
    FundSweepPreset preset = FundSweepPreset.allAssets,
    required SweepTargets targets,
    Set<String>? accounts,
    Set<String>? assets,
    SweepSources? sources,
  }) async {
    if (targets.isEmpty && (sources?.platforms.isEmpty ?? true)) {
      throw const FundsException('sweep_target_required');
    }
    final catalog = await sweepAssets({...targets.keys, ...?sources?.chains});
    final selected = assets == null
        ? {
            for (final e in catalog.entries)
              if (preset == FundSweepPreset.allAssets || e.value != null)
                e.key: e.value,
          }
        : _selectSweepAssets(catalog, assets);
    sources?._validateTargets(selected.keys, targets);
    return _preview(
      const {},
      targets: targets,
      assets: selected,
      accounts: sources?.accounts ?? accounts,
      sources: sources,
    );
  }

  Future<SweepPlan> _preview(
    Iterable<FundSnapshot> snapshots, {
    Map<String, String> releases = const {},
    AutomaticSweepRule? automatic,
    SweepTargets targets = const {},
    Map<String, TokenDefinition?> assets = const {},
    Set<String>? accounts,
    SweepSources? sources,
    RecurringSweepRule? recurringRule,
  }) async {
    if (!initialized) throw const FundsException('journal_corrupt');
    if (busy || _approving) throw const FundsException('busy');
    busy = true;
    _changed();
    try {
      await repository.refreshSources();
      final oneTime =
          targets.isNotEmpty || sources != null || recurringRule != null;
      final platformAccounts =
          sources?.platforms.keys.toSet() ??
          recurringRule?.platformBindings.keys.toSet() ??
          const <String>{};
      final oneTimePolicies = <int, SweepPolicy>{};
      for (final entry in targets.entries) {
        final chain = entry.key, target = entry.value;
        final gas = await repository.readGasWallet(chain);
        if (recurringRule != null &&
            recurringRule.gas[chain] != jsonEncode(gas?.toJson())) {
          throw const FundsException('gas_wallet_changed');
        }
        // Both presets and all assets on this chain share the sponsor's daily budget.
        final policy = SweepPolicy(
          id: 'one-time:$chain:${gas?.account ?? ''}',
          name: 'One-time sweep',
          chain: chain,
          recipient: target.recipient,
          feeCap: target.feeCap,
          enabled: true,
          feeAccount: gas?.account ?? '',
          topUpCap: gas?.topUpCap,
          dailyCap: gas?.dailyCap,
          resourceOrder: const ['burn'],
        );
        policy.validate();
        oneTimePolicies[chain] = policy;
      }
      final id = _fundID(),
          steps = <SweepStep>[],
          skipped = <String, String>{},
          bindings = <String, String>{};
      final policies = <String, Map<String, Object?>>{},
          charges = <String, BigInt>{};
      final virtualResources = <String, BigInt>{},
          plannedCosts = <String, BigInt>{};
      final remaining = <String, BigInt>{},
          topUps = <String, BigInt>{},
          delegations = <String, BigInt>{};
      final selected = oneTime
          ? _oneTimeSnapshots(
              assets,
              targets.keys.toSet(),
              accounts,
              platformAccounts,
              platformAssignments: recurringRule?.platformAssignments,
            )
          : snapshots.toList();
      final platformPolicies = <String, SweepPolicy>{};
      final platformErrors = <String, String>{};
      if (platformAccounts.isNotEmpty) {
        final currentPolicies = await repository._readPolicies();
        for (final snapshot in selected.where(
          (s) => platformAccounts.contains(s.account),
        )) {
          try {
            final a = _account(snapshot.account);
            final owner = a._standalonePlatformSource;
            final allowed = sources?.platforms[a.key];
            if (owner == null) {
              throw FundsException(a._standalonePlatformError);
            }
            if (allowed != null && !allowed.contains(_sweepOwner(owner))) {
              throw const FundsException('binding_changed');
            }
            final p = _platformPolicy(
              a,
              snapshot.token,
              currentPolicies.values,
            );
            if (recurringRule != null) {
              if (a.revision != recurringRule.platformBindings[a.key] ||
                  recurringRule.platformAssignments[snapshot.key] != p.id ||
                  jsonEncode(recurringRule.platformPolicies[p.id]?.toJson()) !=
                      jsonEncode(p.toJson())) {
                throw const FundsException('policy_changed');
              }
            }
            platformPolicies[snapshot.key] = p;
          } on FundsException catch (error) {
            if (recurringRule != null) rethrow;
            platformErrors[snapshot.key] = error.code;
          }
        }
      }
      selected.sort((a, b) {
        final key = a.account.compareTo(b.account);
        if (key != 0) return key;
        if (a.token == null) return b.token == null ? 0 : 1;
        return b.token == null ? -1 : a.asset.compareTo(b.asset);
      });
      final sponsors = {
        for (final p in oneTimePolicies.values) p.feeAccount,
        for (final p in platformPolicies.values) ...[
          p.feeAccount,
          p.resourceAccount,
        ],
      };
      final busySources = oneTime ? await _sweepBusySources() : null;
      final dailyUsed = <String, BigInt>{};
      String? previousAccount;
      var pendingTokens = false;
      final reclaim = <String, List<SweepStep>>{};
      Future<BigInt> native(FundAccount a) async =>
          remaining[a.key] ??= (await makeService(
            a.chain,
          ).getNativeBalanceForAddress(a.address)).getInWei;
      Future<FundAccount> sponsor(
        String key,
        int chain,
        bool walletPolicy,
      ) async {
        final a = _account(key);
        if (a.chain != chain ||
            a.conflict ||
            a.binding.frozen ||
            !a.signable ||
            (walletPolicy ? !a.canFundGas : !a.binding.classified)) {
          throw const FundsException('invalid_sponsor');
        }
        if (busySources?.contains(a.key) == true) {
          throw const FundsException('source_busy');
        }
        await repository.signingAccount(a);
        bindings[a.key] = a.revision;
        return a;
      }

      SweepStep step(
        String kind,
        FundAccount source,
        String recipient,
        BigInt amount,
        BigInt fee,
        SweepPolicy p,
        String beneficiary, {
        String resource = '',
        ResourceQuote? quote,
        BigInt? baseline,
        TokenDefinition? token,
        String orderRef = '',
        BigInt? estimatedFee,
      }) => SweepStep(
        id: _fundID(),
        batch: id,
        kind: kind,
        source: source.key,
        recipient: recipient,
        policy: p.id,
        beneficiary: beneficiary,
        amount: amount,
        feeLimit: fee,
        token: token,
        resource: resource,
        quote: quote,
        baseline: baseline,
        orderRef: orderRef,
        estimatedFee: estimatedFee,
      );
      for (final snapshot in selected) {
        final platform = platformAccounts.contains(snapshot.account);
        final walletPolicy = oneTime && !platform;
        if (oneTime && snapshot.account != previousAccount) {
          // A source is visited once. Only sponsor balances carry across sources.
          remaining.removeWhere((key, _) => !sponsors.contains(key));
          virtualResources.clear();
          topUps.clear();
          pendingTokens = false;
          previousAccount = snapshot.account;
        }
        final initialSteps = steps.length;
        final beforeResources = Map<String, BigInt>.from(virtualResources),
            beforeCosts = Map<String, BigInt>.from(plannedCosts);
        final beforeRemaining = Map<String, BigInt>.from(remaining),
            beforeTopUps = Map<String, BigInt>.from(topUps),
            beforeDelegations = Map<String, BigInt>.from(delegations),
            beforeCharges = Map<String, BigInt>.from(charges);
        final beforeReclaim = {
          for (final e in reclaim.entries) e.key: List<SweepStep>.from(e.value),
        };
        try {
          final a = _account(snapshot.account);
          final platformError = platformErrors[snapshot.key];
          if (platformError != null) throw FundsException(platformError);
          if (a.conflict) throw const FundsException('binding_conflict');
          if (!oneTime && !a.binding.classified) {
            throw const FundsException('unclassified');
          }
          if (oneTime &&
              (sponsors.contains(a.key) ||
                  a.binding.purpose == FundPurpose.fee ||
                  a.binding.purpose == FundPurpose.resource)) {
            throw const FundsException('sweep_fee_wallet');
          }
          if (a.binding.frozen) throw const FundsException('frozen');
          if (a.needsRelease && _fs(releases[a.key]).trim().isEmpty) {
            throw const FundsException('release_required');
          }
          if (!a.signable) throw const FundsException('cannot_sign');
          if (walletPolicy && a.hasPoolSource) {
            throw const FundsException('sweep_managed_source');
          }
          if (!oneTime && nativeCollectionsOnly && a.collectionSource == null) {
            throw const FundsException('omni_source_required');
          }
          if (busySources?.contains(a.key) ?? await _sweepSourceBusy(a.key)) {
            throw const FundsException('source_busy');
          }
          if (automatic != null && !automation._matches(automatic, a)) {
            throw const FundsException('omni_source_required');
          }
          final p = switch ((platform, walletPolicy)) {
            (true, _) => platformPolicies[snapshot.key],
            (_, true) => oneTimePolicies[a.chain],
            _ =>
              automatic?.policy ??
                  matchSweepPolicy(
                    a,
                    snapshot.token,
                    repository.policies.values,
                  ),
          };
          if (p == null) throw const FundsException('no_policy');
          if (!walletPolicy) p.validate();
          if (platform) await repository.validateCurrent(a);
          if (fundAccountKey(a.chain, p.recipient) == a.key) {
            throw const FundsException('self_transfer');
          }
          final rpc = makeService(snapshot.chain);
          final actual = snapshot.token == null
              ? await native(a)
              : await rpc.getTokenBalanceForAddress(a.address, snapshot.token!);
          if (oneTime && actual == BigInt.zero) continue;
          if (oneTime && snapshot.token == null && pendingTokens) {
            throw const FundsException('sweep_native_retained');
          }
          final reserved = a.binding.reserved[snapshot.asset] ?? BigInt.zero;
          var amount = _positive(actual - reserved - p.retain);
          if (p.maximum > BigInt.zero) amount = _minFund(amount, p.maximum);
          if (amount <= BigInt.zero || amount < p.minimum) {
            throw const FundsException('below_minimum');
          }
          final account = await repository.signingAccount(
            a,
            nativePoolOnly: platform || (!oneTime && nativeCollectionsOnly),
          );
          bindings[a.key] = a.revision;
          policies[p.id] = p.toJson();
          var prepared = await rpc.prepareTransfer(
            account: account,
            recipient: p.recipient,
            amount: amount,
            token: snapshot.token,
            requireFeeBalance: false,
          );
          var fee = prepared.fee,
              feeCeiling = prepared.maximumFee,
              cost = BigInt.zero,
              charge = BigInt.zero;
          final prerequisites = <SweepStep>[];
          if (a.chain == tronMainnetNetwork.id && snapshot.token != null) {
            final resources = await rpc.fundResources(a.address);
            var availableEnergy = virtualResources.putIfAbsent(
              '${a.key}|ENERGY',
              () => resources.remaining('ENERGY'),
            );
            var availableBandwidth = virtualResources.putIfAbsent(
              '${a.key}|BANDWIDTH',
              () => resources.remaining('BANDWIDTH'),
            );
            var availableFree = virtualResources.putIfAbsent(
              '${a.key}|FREE',
              () => resources.freeBandwidth,
            );
            var coveredEnergy = availableEnergy >= prepared.energy!;
            var coveredBandwidth =
                availableBandwidth >= BigInt.from(350) ||
                availableFree >= BigInt.from(350);
            for (final type in ['ENERGY', 'BANDWIDTH']) {
              if (type == 'ENERGY' ? coveredEnergy : coveredBandwidth) continue;
              final needed = type == 'ENERGY'
                  ? _positive(prepared.energy! - availableEnergy)
                  : BigInt.from(350);
              var supplied = false;
              for (final mode in p.resourceOrder) {
                if (mode == 'burn') {
                  supplied = true;
                  break;
                }
                if (mode == 'own' && p.resourceAccount.isNotEmpty) {
                  try {
                    final owner = await sponsor(
                      p.resourceAccount,
                      a.chain,
                      walletPolicy,
                    );
                    if (owner.key == a.key) {
                      throw const FundsException('invalid_sponsor');
                    }
                    final donor = await repository.signingAccount(owner);
                    final balance = await rpc.fundDelegationAmount(
                      owner.address,
                      type,
                      needed,
                    );
                    final dk = '${owner.key}|$type';
                    final reservedStake =
                        (delegations[dk] ?? BigInt.zero) + balance;
                    // Check the combined plan against the live maximum, not just one recipient.
                    final tron = rpc as TronNetworkService;
                    final max = await tron._withTronFailover(
                      (i) => tron._post(i, 'wallet/getcandelegatedmaxsize', {
                        'owner_address': owner.address,
                        'type': type == 'ENERGY' ? 1 : 0,
                        'visible': true,
                      }),
                    );
                    if (balance > p.delegationCap ||
                        reservedStake > _tronResource(max['max_size'])) {
                      throw const FundsException('resource_insufficient');
                    }
                    final original = await rpc.fundDelegated(
                      owner.address,
                      a.address,
                      type,
                    );
                    final existing = (reclaim[a.key] ?? [])
                        .where(
                          (s) => s.source == owner.key && s.resource == type,
                        )
                        .fold<BigInt>(BigInt.zero, (sum, s) => sum + s.amount);
                    final delegation = await rpc.prepareResource(
                      account: donor,
                      receiver: a.address,
                      resource: type,
                      balance: balance,
                      requireActivated: false,
                      conservativeFee: true,
                    );
                    final donorHold =
                        owner.binding.reserved[fundAssetKey(
                          owner.chain,
                          null,
                        )] ??
                        BigInt.zero;
                    final donorFee = delegation.fee * BigInt.two;
                    if (await native(owner) < donorFee + donorHold) {
                      throw const FundsException('sponsor_insufficient');
                    }
                    remaining[owner.key] = (await native(owner)) - donorFee;
                    delegations[dk] = reservedStake;
                    prerequisites.add(
                      step(
                        'delegate',
                        owner,
                        a.address,
                        balance,
                        delegation.fee,
                        p,
                        a.key,
                        resource: type,
                        baseline: original + existing,
                      ),
                    );
                    (reclaim[a.key] ??= []).insert(
                      0,
                      step(
                        'reclaim',
                        owner,
                        a.address,
                        balance,
                        delegation.fee,
                        p,
                        a.key,
                        resource: type,
                        baseline: original + existing,
                      ),
                    );
                    cost += donorFee;
                    charge += donorFee;
                    supplied = true;
                    if (type == 'ENERGY') {
                      coveredEnergy = true;
                      availableEnergy = prepared.energy!;
                    } else {
                      coveredBandwidth = true;
                      availableBandwidth = BigInt.from(350);
                    }
                    break;
                  } on FundsException {
                    /* Try the next explicitly configured path. */
                  }
                }
                if (mode == 'rental' && p.rental.isNotEmpty) {
                  final provider = await _provider(p.rental);
                  try {
                    final q = await provider.quote(
                      a.address,
                      type,
                      needed,
                      3600,
                    );
                    if (q.price > p.feeCap) {
                      throw const FundsException('fee_cap');
                    }
                    final payer = await sponsor(
                      p.feeAccount,
                      a.chain,
                      walletPolicy,
                    );
                    final order = step(
                      'rentOrder',
                      payer,
                      a.address,
                      q.price,
                      BigInt.zero,
                      p,
                      a.key,
                      resource: type,
                      quote: q,
                    );
                    prerequisites.add(order);
                    if (q.paymentMode == 'onchain') {
                      final payerKey = await repository.signingAccount(payer);
                      final pay = await rpc.prepareTransfer(
                        account: payerKey,
                        recipient: q.paymentAddress,
                        amount: q.price,
                      );
                      final hold =
                          payer.binding.reserved[fundAssetKey(
                            payer.chain,
                            null,
                          )] ??
                          BigInt.zero;
                      if (await native(payer) <
                          q.price + pay.maximumFee + hold) {
                        throw const FundsException('sponsor_insufficient');
                      }
                      remaining[payer.key] =
                          (await native(payer)) - q.price - pay.maximumFee;
                      prerequisites.add(
                        step(
                          'rentalPayment',
                          payer,
                          q.paymentAddress,
                          q.price,
                          pay.maximumFee,
                          p,
                          a.key,
                          quote: q,
                          orderRef: order.id,
                        ),
                      );
                      cost += pay.maximumFee;
                      charge += pay.maximumFee;
                    }
                    prerequisites.add(
                      step(
                        'rentWait',
                        payer,
                        a.address,
                        needed,
                        BigInt.zero,
                        p,
                        a.key,
                        resource: type,
                        quote: q,
                        orderRef: order.id,
                      ),
                    );
                    cost += q.price;
                    charge += q.price;
                    supplied = true;
                    if (type == 'ENERGY') {
                      coveredEnergy = true;
                      availableEnergy = prepared.energy!;
                    } else {
                      coveredBandwidth = true;
                      availableBandwidth = BigInt.from(350);
                    }
                    break;
                  } finally {
                    provider.close();
                  }
                }
              }
              if (!supplied) {
                throw const FundsException('resource_insufficient');
              }
            }
            final tron = rpc as TronNetworkService;
            final params = await tron._withTronFailover(
              tron._tronFeeParameters,
            );
            fee =
                (coveredEnergy
                    ? BigInt.zero
                    : _positive(prepared.energy! - availableEnergy) *
                          _tronParameter(params, 'getEnergyFee')) +
                (coveredBandwidth
                    ? BigInt.zero
                    : BigInt.from(350) *
                          _tronParameter(params, 'getTransactionFee'));
            virtualResources['${a.key}|ENERGY'] = _positive(
              availableEnergy - prepared.energy!,
            );
            if (availableBandwidth >= BigInt.from(350)) {
              availableBandwidth -= BigInt.from(350);
            } else if (availableFree >= BigInt.from(350)) {
              availableFree -= BigInt.from(350);
            }
            virtualResources['${a.key}|BANDWIDTH'] = availableBandwidth;
            virtualResources['${a.key}|FREE'] = availableFree;
          }
          if (snapshot.token == null) {
            amount = _positive(
              _minFund(
                amount,
                (await native(a)) - reserved - p.retain - feeCeiling,
              ),
            );
            if (amount <= BigInt.zero || amount < p.minimum) {
              throw const FundsException('below_minimum');
            }
            prepared = await rpc.prepareTransfer(
              account: account,
              recipient: p.recipient,
              amount: amount,
              requireFeeBalance: false,
            );
            fee = prepared.fee;
            feeCeiling = prepared.maximumFee;
            if (rpc.network.isTron) {
              final tron = rpc as TronNetworkService;
              final params = await tron._withTronFailover(
                tron._tronFeeParameters,
              );
              final conservative =
                  BigInt.from(350) *
                  _tronParameter(params, 'getTransactionFee');
              if (conservative > fee) fee = conservative;
              amount = _positive(
                _minFund(
                  amount,
                  (await native(a)) - reserved - p.retain - feeCeiling,
                ),
              );
              if (amount <= BigInt.zero || amount < p.minimum) {
                throw const FundsException('below_minimum');
              }
            }
            if (amount + feeCeiling + reserved + p.retain > await native(a)) {
              throw const FundsException('balance_changed');
            }
          } else {
            if ((await native(a)) <
                (a.binding.reserved[fundAssetKey(a.chain, null)] ??
                    BigInt.zero)) {
              throw const FundsException('balance_changed');
            }
            var gap = _positive(
              fee +
                  (a.binding.reserved[fundAssetKey(a.chain, null)] ??
                      BigInt.zero) -
                  (await native(a)),
            );
            if (a.chain == tronMainnetNetwork.id &&
                !(await rpc.fundResources(a.address)).activated &&
                gap == BigInt.zero) {
              gap = BigInt.one;
            }
            if (gap > BigInt.zero) {
              if (p.feeAccount.isEmpty) {
                throw const FundsException('fee_wallet_required');
              }
              final topKey = '${p.id}|${a.key}',
                  total = (topUps[topKey] ?? BigInt.zero) + gap;
              if (total > p.topUpCap) throw const FundsException('topup_cap');
              final owner = await sponsor(p.feeAccount, a.chain, walletPolicy);
              if (owner.key == a.key) {
                throw const FundsException('invalid_sponsor');
              }
              final donor = await repository.signingAccount(owner);
              final topup = await rpc.prepareTransfer(
                account: donor,
                recipient: a.address,
                amount: gap,
              );
              final hold =
                  owner.binding.reserved[fundAssetKey(owner.chain, null)] ??
                  BigInt.zero;
              if (await native(owner) < gap + topup.maximumFee + hold) {
                throw const FundsException('sponsor_insufficient');
              }
              remaining[owner.key] =
                  (await native(owner)) - gap - topup.maximumFee;
              remaining[a.key] = (await native(a)) + gap;
              topUps[topKey] = total;
              steps.add(
                step(
                  'topup',
                  owner,
                  a.address,
                  gap,
                  topup.maximumFee,
                  p,
                  a.key,
                ),
              );
              cost += topup.maximumFee;
              charge += gap + topup.maximumFee;
            }
          }
          final nativeReserve =
              a.binding.reserved[fundAssetKey(a.chain, null)] ?? BigInt.zero;
          final nativeRisk = _minFund(await native(a), feeCeiling);
          if (snapshot.token != null &&
              (await native(a)) - nativeRisk < nativeReserve) {
            throw const FundsException('balance_changed');
          }
          cost += feeCeiling;
          final totalCost = (plannedCosts[p.id] ?? BigInt.zero) + cost;
          if (totalCost > p.feeCap) throw const FundsException('fee_cap');
          if (!walletPolicy || recurringRule != null) {
            plannedCosts[p.id] = totalCost;
          }
          final totalCharge = (charges[p.id] ?? BigInt.zero) + charge;
          if (charge > BigInt.zero) {
            final used = dailyUsed[p.id] ??= await _dailyUsed(p.id);
            if (used + totalCharge > p.dailyCap) {
              throw const FundsException('daily_cap');
            }
            charges[p.id] = totalCharge;
          }
          steps.addAll(prerequisites);
          steps.add(
            step(
              'transfer',
              a,
              p.recipient,
              amount,
              feeCeiling,
              p,
              a.key,
              token: snapshot.token,
              estimatedFee: fee,
            ),
          );
          remaining[a.key] =
              (await native(a)) -
              _minFund(await native(a), feeCeiling) -
              (snapshot.token == null ? amount : BigInt.zero);
        } catch (e) {
          steps.removeRange(initialSteps, steps.length);
          virtualResources
            ..clear()
            ..addAll(beforeResources);
          plannedCosts
            ..clear()
            ..addAll(beforeCosts);
          remaining
            ..clear()
            ..addAll(beforeRemaining);
          topUps
            ..clear()
            ..addAll(beforeTopUps);
          delegations
            ..clear()
            ..addAll(beforeDelegations);
          charges
            ..clear()
            ..addAll(beforeCharges);
          reclaim
            ..clear()
            ..addAll(beforeReclaim);
          final reason = e is FundsException
              ? e.code
              : e is WalletInputException
              ? e.code.name
              : 'query_failed';
          skipped[snapshot.key] = reason;
          if (oneTime && snapshot.token != null && reason != 'below_minimum') {
            pendingTokens = true;
          }
        }
      }
      for (final list in reclaim.values) {
        steps.addAll(list);
      }
      final used = steps.expand((s) => [s.source, s.beneficiary]).toSet();
      bindings.removeWhere((k, _) => !used.contains(k));
      if (oneTime) {
        final usedPolicies = steps.map((s) => s.policy).toSet();
        policies.removeWhere((id, _) => !usedPolicies.contains(id));
      }
      return SweepPlan(
        id: id,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        steps: steps,
        automaticRule: automatic?.policy.id ?? '',
        automaticRevision: automatic?.revision ?? '',
        recurringRule: recurringRule?.id ?? '',
        recurringRevision: recurringRule?.revision ?? '',
        bindings: bindings,
        policies: policies,
        skipped: skipped,
        releases: Map.from(releases),
        oneTime: oneTime,
        platformPolicyIds: {
          for (final p in platformPolicies.values)
            if (policies.containsKey(p.id)) p.id,
        },
        charges: charges,
      );
    } finally {
      busy = false;
      _changed();
    }
  }

  Iterable<SweepPlan> get _activeSweeps => batches.values.where(
    (b) => !['completed', 'failed', 'cancelled'].contains(b.state),
  );

  Future<bool> _sweepSourceBusy(String key) async =>
      _submissionLocks.contains(key) ||
      await _pending(key) ||
      _activeSweeps.any((b) => b.bindings.containsKey(key));

  Future<Set<String>> _sweepBusySources() async {
    final sources = <String>{};
    await for (final row in store.records('transaction')) {
      final source = row['source'];
      if (source is String && !['confirmed', 'failed'].contains(row['state'])) {
        sources.add(source);
      }
    }
    return {
      ...sources,
      ..._submissionLocks,
      for (final batch in _activeSweeps) ...batch.bindings.keys,
    };
  }

  Future<Map<String, TokenDefinition?>> sweepAssets(
    Iterable<int> chains,
  ) async {
    final enabled = chains.toSet();
    return {
      for (final chain in enabled) fundAssetKey(chain, null): null,
      for (final t in [
        ...builtinTokens,
        ...repository.policies.values
            .map((p) => p.token)
            .whereType<TokenDefinition>(),
        ...await repository.vault.loadTokens(),
      ])
        if (enabled.contains(t.networkId)) t.key: t,
    };
  }

  Map<String, TokenDefinition?> _selectSweepAssets(
    Map<String, TokenDefinition?> catalog,
    Set<String> assets,
  ) {
    if (assets.isEmpty || !assets.every(catalog.containsKey)) {
      throw const FundsException('sweep_assets_required');
    }
    final keys = assets.toList()..sort();
    return {for (final key in keys) key: catalog[key]};
  }

  List<FundSnapshot> _oneTimeSnapshots(
    Map<String, TokenDefinition?> assets,
    Set<int> chains,
    Set<String>? scope,
    Set<String> platformAccounts, {
    Map<String, String>? platformAssignments,
  }) {
    final accounts = repository.accounts.values
        .where(
          (a) =>
              (platformAccounts.contains(a.key) ||
                  (a.hasWalletSource && chains.contains(a.chain))) &&
              (scope == null || scope.contains(a.key)),
        )
        .toList();
    if (accounts.isEmpty) throw const FundsException('no_sweep_wallets');
    return [
      for (final a in accounts)
        for (final entry in assets.entries)
          if (entry.key.startsWith('${a.chain}:') &&
              (!platformAccounts.contains(a.key) ||
                  platformAssignments == null ||
                  platformAssignments.containsKey('${a.key}|${entry.key}')))
            FundSnapshot(
              account: a.key,
              chain: a.chain,
              address: a.address,
              token: entry.value,
              attemptedAt: 0,
            ),
    ];
  }

  bool _approving = false;
  final _manualApprovals = <String, WalletApproval>{};
  WalletProtection? get _protection => repository.vault.protection;
  bool get nativeCollectionsOnly => repository.vault.supportsOmniVaultImport;

  void _approveForSession(SweepPlan plan, WalletApproval? approval) {
    final protection = _protection;
    if (protection == null) return;
    protection.consume(approval, WalletApprovalPurpose.sweep, plan.id);
    _manualApprovals[plan.id] = approval!;
  }

  void _checkSweepSession(SweepPlan plan) {
    if (plan.recurringRule.isNotEmpty) {
      recurring._checkPlan(plan);
      return;
    }
    final automatic = automation.ruleFor(plan.automaticRule);
    if (plan.automaticRule.isEmpty) {
      _protection?.checkSession(_manualApprovals[plan.id]);
    } else {
      if (automatic == null || automatic.revision != plan.automaticRevision) {
        throw const FundsException('policy_changed');
      }
      automation._check(automatic, automation._generation);
      automation._validateBudget(automatic, plan);
    }
  }

  Future<void> _approveAutomatic(
    SweepPlan plan,
    AutomaticSweepRule rule,
    int generation,
  ) async {
    await repository.vault._checkWorker();
    automation._check(rule, generation);
    if (_approving || busy) throw const FundsException('busy');
    _approving = true;
    try {
      await _approve(plan);
    } finally {
      _approving = false;
    }
  }

  Future<void> approve(SweepPlan plan, {WalletApproval? authorization}) async {
    if (!initialized ||
        plan.automaticRule.isNotEmpty ||
        plan.recurringRule.isNotEmpty) {
      throw const FundsException('batch_state');
    }
    if (_approving || busy) throw const FundsException('busy');
    _approving = true;
    try {
      _approveForSession(plan, authorization);
      await _approve(plan);
    } catch (_) {
      _manualApprovals.remove(plan.id);
      if (!batches.containsKey(plan.id)) plan.state = 'preview';
      rethrow;
    } finally {
      _approving = false;
    }
  }

  Future<void> _approve(
    SweepPlan plan, {
    Map<String, Object?>? recurringUpdate,
  }) async {
    if (plan.state != 'preview' ||
        plan.steps.isEmpty ||
        DateTime.now().millisecondsSinceEpoch - plan.createdAt > 120000) {
      throw const FundsException('preview_expired');
    }
    await repository.refreshSources();
    await _validate(plan);
    for (final e in plan.charges.entries) {
      final p = SweepPolicy.fromJson(plan.policies[e.key]!);
      if (e.value > BigInt.zero &&
          await _dailyUsed(e.key) + e.value > p.dailyCap) {
        throw const FundsException('daily_cap');
      }
    }
    final busySources = await _sweepBusySources();
    if (plan.bindings.keys.any(busySources.contains)) {
      throw const FundsException('source_busy');
    }
    plan.state = 'approved';
    final locks = <String>{
      ...plan.bindings.keys,
      for (final key in plan.bindings.keys)
        for (final s in _account(key).sources)
          s.id.startsWith('wallet:')
              ? s.id
              : 'pool-seed:${s.reference['seed']}',
    };
    final rows = <Map<String, Object?>>[
      ?recurringUpdate,
      {'kind': 'batch', 'id': plan.id, 'payload': jsonEncode(plan.toJson())},
      for (final s in plan.steps)
        {'kind': 'step', 'id': s.id, 'payload': jsonEncode(s.toJson())},
      for (final e in plan.charges.entries)
        {
          'kind': 'budget',
          'id': _budgetID(plan.id, e.key),
          'payload': jsonEncode({
            'id': _budgetID(plan.id, e.key),
            'batch': plan.id,
            'policy': e.key,
            'amount': e.value.toString(),
            'time': DateTime.now().millisecondsSinceEpoch,
            'released': false,
          }),
        },
    ];
    _checkSweepSession(plan);
    await store.write(rows, lockBatch: plan.id, sources: locks.toList());
    batches[plan.id] = plan;
    _changed();
  }

  Future<void> _validate(SweepPlan plan, {SweepStep? step}) async {
    if (step?.kind == 'reclaim') {
      final donor = _account(step!.source);
      await repository.validateCurrent(donor);
      if (donor.binding.frozen || donor.sources.every((s) => s.archived)) {
        throw const FundsException('binding_changed');
      }
      return;
    }
    final keys = step == null
        ? plan.bindings.keys
        : {step.source, step.beneficiary};
    for (final key in keys) {
      final a = _account(key);
      await repository.validateCurrent(a);
      if (a.revision != plan.bindings[key] ||
          a.binding.frozen ||
          a.conflict ||
          a.sources.every((s) => s.archived)) {
        throw const FundsException('binding_changed');
      }
    }
    final ids = step == null ? plan.policies.keys : [step.policy];
    final currentPlatformPolicies = ids.any(plan.platformPolicyIds.contains)
        ? await repository._readPolicies()
        : const <String, SweepPolicy>{};
    for (final id in ids) {
      if (plan._usesWalletPolicy(id)) {
        final policy = SweepPolicy.fromJson(plan.policies[id]!);
        final gas = await repository.readGasWallet(policy.chain);
        if (policy.feeAccount != (gas?.account ?? '') ||
            policy.topUpCap != (gas?.topUpCap ?? BigInt.zero) ||
            policy.dailyCap != (gas?.dailyCap ?? BigInt.zero)) {
          throw const FundsException('gas_wallet_changed');
        }
      } else if (plan.platformPolicyIds.contains(id)) {
        final recurringRule = recurring._rules[plan.recurringRule];
        final rental = _fs(plan.policies[id]?['rental']);
        final provider = recurringRule?.platformProviders[rental];
        if (provider != null &&
            await recurring._providerRevision(rental) != provider) {
          throw const FundsException('policy_changed');
        }
        final transfers = step == null
            ? plan.steps.where((s) => s.policy == id && s.kind == 'transfer')
            : plan.steps.where(
                (s) =>
                    s.policy == id &&
                    s.kind == 'transfer' &&
                    s.beneficiary == step.beneficiary,
              );
        for (final transfer in transfers) {
          final account = _account(transfer.source);
          if (account._standalonePlatformSource == null) {
            throw const FundsException('binding_changed');
          }
          final policy = _platformPolicy(
            account,
            transfer.token,
            currentPlatformPolicies.values,
          );
          if (policy.id != id ||
              jsonEncode(policy.toJson()) != jsonEncode(plan.policies[id])) {
            throw const FundsException('policy_changed');
          }
        }
      } else if (jsonEncode(repository.policies[id]?.toJson()) !=
          jsonEncode(plan.policies[id])) {
        throw const FundsException('policy_changed');
      }
    }
  }

  Future<void> execute(SweepPlan plan, {WalletApproval? authorization}) async {
    if (!initialized) throw const FundsException('journal_corrupt');
    await _requireForegroundOwnership(plan);
    await repository.vault._checkWorker();
    if (busy || _closed || _approving) throw const FundsException('busy');
    if (!['approved', 'paused', 'running', 'waiting'].contains(plan.state)) {
      throw const FundsException('batch_state');
    }
    if (authorization != null && plan.recurringRule.isEmpty) {
      _approveForSession(plan, authorization);
    }
    _checkSweepSession(plan);
    busy = true;
    error = '';
    _cancel = false;
    plan.state = 'running';
    try {
      await _savePlan(plan);
      await repository.refreshSources();
      for (final s in plan.steps) {
        if (s.terminal) continue;
        if (_cancel || _closed) {
          plan.state = 'paused';
          break;
        }
        if (s.kind != 'reclaim' &&
            s.signed == null &&
            !s.requestStarted &&
            plan.steps.any(
              (x) => x.beneficiary == s.beneficiary && x.state == 'failed',
            )) {
          s.state = 'cancelled';
          await _saveStep(s);
          continue;
        }
        try {
          // Signed transactions must still be reconciled even if current policy changed.
          if (s.signed == null) {
            _checkSweepSession(plan);
            await _validate(plan, step: s);
          }
          await repository.vault.background._activity(
            OmniBackgroundPhase.collecting,
          );
          final complete = await _executeStep(plan, s);
          if (!complete) {
            plan.state = _cancel || s.state == 'paused' ? 'paused' : 'waiting';
            break;
          }
        } catch (e) {
          s.error = e is FundsException
              ? e.code
              : e is WalletInputException
              ? e.code.name
              : 'operation_failed';
          if (s.state != 'uncertain') s.state = 'paused';
          await _saveStep(s);
          plan.state = 'paused';
          final rule = recurring._rules[plan.recurringRule];
          if (rule != null &&
              plan.platformPolicyIds.contains(s.policy) &&
              recurring._requiresPlatformReapproval(s.error)) {
            await recurring.pause(rule, reason: s.error);
          }
          break;
        }
      }
      if (plan.steps.every((s) => s.terminal)) {
        plan.state = plan.steps.any((s) => s.state == 'failed')
            ? 'failed'
            : 'completed';
        await _release(plan);
      }
      await _savePlan(plan);
    } catch (e) {
      plan.state = 'paused';
      error = e is FundsException ? e.code : 'operation_failed';
      try {
        await _savePlan(plan);
      } catch (_) {}
    } finally {
      busy = false;
      _changed();
    }
  }

  Future<bool> _executeStep(SweepPlan plan, SweepStep s) async {
    if (s.signed == null) await _ensureDailyBudget(plan, s.policy);
    if (['rentOrder', 'rentWait'].contains(s.kind)) return _rentalStep(plan, s);
    final a = _account(s.source), rpc = makeService(a.chain);
    if (s.signed != null) {
      final receipt = await rpc.fundReceipt(
        s.signed!,
        recipient: s.resourceStep ? null : s.recipient,
        amount: s.amount,
        token: s.token,
      );
      if (receipt.state == 'pending') {
        if (!_closed &&
            !_cancel &&
            !a.binding.frozen &&
            a.sources.any((s) => !s.archived) &&
            (s.signed!.expiration == null ||
                DateTime.now().millisecondsSinceEpoch <
                    s.signed!.expiration!)) {
          await _validate(plan, step: s);
          s.broadcastAttempted = true;
          await store.write([
            {'kind': 'step', 'id': s.id, 'payload': jsonEncode(s.toJson())},
            {
              'kind': 'transaction',
              'id': s.signed!.hash,
              'payload': jsonEncode(_transaction(s, 'signed')),
            },
          ]);
          await repository.vault._checkWorker();
          _checkSweepSession(plan);
          try {
            await rpc.broadcastSigned(s.signed!);
          } catch (_) {}
        }
        s.state = 'pending';
        await _saveStep(s);
        return false;
      }
      if (receipt.state == 'mismatch') {
        s.state = 'failed';
        s.error = 'receipt_mismatch';
        s.actualFee = receipt.fee;
        await _saveTransaction(s, 'confirmed');
        await _saveStep(s);
        return true;
      }
      s.actualFee = receipt.fee;
      s.state = receipt.state;
      await _saveTransaction(s, receipt.state);
      await _saveStep(s);
      return true;
    }
    if (await _pending(s.source) || _submissionLocks.contains(s.source)) {
      throw const FundsException('source_busy');
    }
    final account = await repository.signingAccount(
      a,
      nativePoolOnly:
          s.kind == 'transfer' &&
          (plan.platformPolicyIds.contains(s.policy) ||
              (!plan.oneTime && nativeCollectionsOnly)),
    );
    if (s.kind == 'rentalPayment') {
      final order = plan.steps.firstWhere((x) => x.id == s.orderRef);
      if (order.state != 'confirmed' || order.orderId.isEmpty) {
        throw const FundsException('provider_order_uncertain');
      }
      final provider = await _provider(s.quote!.provider);
      try {
        if (s.quote!.configDigest !=
            _digest(_poolBytes(jsonEncode(provider.definition.toJson())))) {
          throw const FundsException('policy_changed');
        }
        final status = await provider.query(s.quote!, order.id, order.orderId);
        if (_fs(status['orderId']).isNotEmpty &&
            status['orderId'] != order.orderId) {
          throw const FundsException('provider_order_changed');
        }
        if ((status['price'] != null && _fb(status['price']) != s.amount) ||
            (status['paymentAddress'] != null &&
                status['paymentAddress'] != s.recipient)) {
          throw const FundsException('provider_order_changed');
        }
        final state = provider.status(status['status']);
        if (state == 'unknown') throw const FundsException('provider_response');
        if (state == 'failed') {
          s.state = 'failed';
          s.error = 'provider_response';
          await _saveStep(s);
          return true;
        }
        if (state == 'ready') {
          s.state = 'cancelled';
          await _saveStep(s);
          return true;
        }
      } finally {
        provider.close();
      }
    }
    if (s.kind == 'transfer') {
      final amount = s.token == null
          ? (await rpc.getNativeBalanceForAddress(a.address)).getInWei
          : await rpc.getTokenBalanceForAddress(a.address, s.token!);
      final p = SweepPolicy.fromJson(plan.policies[s.policy]!);
      if (amount - s.amount <
          (a.binding.reserved[fundAssetKey(a.chain, s.token)] ?? BigInt.zero) +
              p.retain) {
        throw const FundsException('balance_changed');
      }
    }
    PreparedWalletTransfer transfer;
    if (s.resourceStep) {
      final current = await rpc.fundDelegated(
        a.address,
        s.recipient,
        s.resource,
      );
      if (s.kind == 'reclaim' && current != s.baseline! + s.amount) {
        throw const FundsException('delegation_changed');
      }
      if (s.kind == 'delegate' && current != s.baseline!) {
        throw const FundsException('delegation_changed');
      }
      transfer = await rpc.prepareResource(
        account: account,
        receiver: s.recipient,
        resource: s.resource,
        balance: s.amount,
        reclaim: s.kind == 'reclaim',
      );
    } else {
      transfer = await rpc.prepareTransfer(
        account: account,
        recipient: s.recipient,
        amount: s.amount,
        token: s.token,
      );
    }
    if (transfer.maximumFee > s.feeLimit ||
        (s.estimatedFee != null && transfer.fee > s.estimatedFee!)) {
      throw const FundsException('fee_changed');
    }
    final native = (await rpc.getNativeBalanceForAddress(a.address)).getInWei;
    final nativeValue = s.token == null && !s.resourceStep
        ? s.amount
        : BigInt.zero;
    final maximumBurn = _minFund(
      _positive(native - nativeValue),
      transfer.maximumFee,
    );
    if (native - nativeValue - maximumBurn <
        (a.binding.reserved[fundAssetKey(a.chain, null)] ?? BigInt.zero)) {
      throw const FundsException('balance_changed');
    }
    _submissionLocks.add(s.source);
    try {
      if (_closed || _cancel) throw const FundsException('batch_state');
      await _validate(plan, step: s);
      await repository.vault._checkWorker();
      _checkSweepSession(plan);
      s.startedAt = DateTime.now().millisecondsSinceEpoch;
      s.signed = await transfer.sign();
      s.state = 'signed';
      s.error = '';
      await store.write([
        {'kind': 'step', 'id': s.id, 'payload': jsonEncode(s.toJson())},
        {
          'kind': 'transaction',
          'id': s.signed!.hash,
          'payload': jsonEncode(_transaction(s, 'signed')),
        },
      ]);
      if (_closed || _cancel) {
        await _saveStep(s);
        return false;
      }
      await _validate(plan, step: s);
      s.broadcastAttempted = true;
      await _saveStep(s);
      await repository.vault._checkWorker();
      _checkSweepSession(plan);
      try {
        await rpc.broadcastSigned(s.signed!);
        s.state = 'pending';
      } catch (_) {
        s.state = 'uncertain';
      }
      await _saveTransaction(s, s.state);
      await _saveStep(s);
      // Poll in bounded intervals; UI remains responsive and exit leaves a durable journal.
      for (var i = 0; i < 4 && !_closed && !_cancel; i++) {
        final receipt = await rpc.fundReceipt(
          s.signed!,
          recipient: s.resourceStep ? null : s.recipient,
          amount: s.amount,
          token: s.token,
        );
        if (receipt.state != 'pending') {
          if (receipt.state == 'mismatch') {
            s.state = 'failed';
            s.error = 'receipt_mismatch';
            s.actualFee = receipt.fee;
            await _saveTransaction(s, 'confirmed');
            await _saveStep(s);
            return true;
          }
          s.state = receipt.state;
          s.actualFee = receipt.fee;
          await _saveTransaction(s, s.state);
          await _saveStep(s);
          return true;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      return false;
    } finally {
      _submissionLocks.remove(s.source);
    }
  }

  Map<String, Object?> _transaction(SweepStep s, String state) => {
    'id': s.signed!.hash,
    'hash': s.signed!.hash,
    'source': s.source,
    'state': state,
    'signed': s.signed!.toJson(),
    'step': s.id,
    'recipient': s.resourceStep ? null : s.recipient,
    'amount': s.amount.toString(),
    'token': s.token?.toJson(),
  };
  Future<void> _saveTransaction(SweepStep s, String state) =>
      store.put('transaction', s.signed!.hash, _transaction(s, state));
  Future<bool> _rentalStep(SweepPlan plan, SweepStep s) async {
    final q = s.quote!, provider = await _provider(q.provider);
    try {
      if (q.configDigest !=
          _digest(_poolBytes(jsonEncode(provider.definition.toJson())))) {
        throw const FundsException('policy_changed');
      }
      final order = s.kind == 'rentOrder'
          ? s
          : plan.steps.firstWhere((x) => x.id == s.orderRef);
      if (s.kind == 'rentOrder' && !s.requestStarted) {
        if (DateTime.now().millisecondsSinceEpoch >= q.expiresAt) {
          throw const FundsException('quote_expired');
        }
        if (_closed || _cancel) return false;
        await _validate(plan, step: s);
        await repository.vault._checkWorker();
        _checkSweepSession(plan);
        if (_closed || _cancel) return false;
        final time = DateTime.now().millisecondsSinceEpoch;
        final claimed = await store.claimRental(s, time);
        s.requestStarted = true;
        s.startedAt = time;
        s.state = 'uncertain';
        // Once claimed, a crash or cancellation always reconciles the original
        // request ID. An uncertain claim must never issue a second purchase.
        if (!claimed || _closed || _cancel) return false;
        await repository.vault._checkWorker();
        _checkSweepSession(plan);
        final r = await provider.create(q, s.id);
        s.orderId = _fs(r['orderId']);
        if (s.orderId.isEmpty) {
          throw const FundsException('provider_order_uncertain');
        }
        if (r['price'] != null && _fb(r['price']) != q.price ||
            r['paymentAddress'] != null &&
                r['paymentAddress'] != q.paymentAddress) {
          throw const FundsException('provider_order_changed');
        }
        s.state = provider.status(r['status']) == 'failed'
            ? 'failed'
            : 'confirmed';
        await _saveStep(s);
        return true;
      }
      if (s.kind == 'rentOrder' &&
          s.orderId.isEmpty &&
          !provider.definition.recoverable) {
        throw const FundsException('provider_order_uncertain');
      }
      final r = await provider.query(q, order.id, order.orderId);
      final orderId = _fs(r['orderId']);
      if (order.orderId.isNotEmpty &&
          orderId.isNotEmpty &&
          orderId != order.orderId) {
        throw const FundsException('provider_order_changed');
      }
      if ((r['price'] != null && _fb(r['price']) != q.price) ||
          (r['paymentAddress'] != null &&
              r['paymentAddress'] != q.paymentAddress)) {
        throw const FundsException('provider_order_changed');
      }
      if (order.orderId.isEmpty && orderId.isNotEmpty) {
        order.orderId = orderId;
        await _saveStep(order);
      }
      if (order.orderId.isEmpty) {
        throw const FundsException('provider_order_uncertain');
      }
      if (provider.status(r['status']) == 'unknown') {
        throw const FundsException('provider_response');
      }
      if (s.kind == 'rentOrder') {
        s.state = provider.status(r['status']) == 'failed'
            ? 'failed'
            : 'confirmed';
        await _saveStep(s);
        return true;
      }
      final status = provider.status(r['status']);
      if (status == 'failed') {
        s.state = 'failed';
        await _saveStep(s);
        return true;
      }
      if (status != 'ready') {
        s.state = 'pending';
        await _saveStep(s);
        return false;
      }
      final resources = await makeService(
        tronMainnetNetwork.id,
      ).fundResources(q.receiver);
      final staked = resources.remaining(q.resource);
      final remaining =
          q.resource == 'BANDWIDTH' && resources.freeBandwidth > staked
          ? resources.freeBandwidth
          : staked;
      if (remaining < s.amount) {
        s.state = 'pending';
        s.error = 'resource_not_received';
        await _saveStep(s);
        return false;
      }
      s.state = 'confirmed';
      s.error = '';
      await _saveStep(s);
      return true;
    } finally {
      provider.close();
    }
  }

  Future<void> _readBackgroundActivity(Set<String>? managed) async {
    final steps = <String, SweepStep>{};
    await for (final row in store.records('step')) {
      final step = SweepStep.fromJson(row);
      steps[step.id] = step;
    }
    await for (final row in store.records('batch')) {
      final rule = _fs(row['automaticRule']);
      if (rule.isEmpty ||
          (managed != null &&
              !managed.contains(OmniBackground.sweepId(rule)))) {
        continue;
      }
      final ids = (row['steps'] as List).cast<String>();
      if (!ids.every(steps.containsKey)) {
        continue; // A new batch may have committed between reads.
      }
      final plan = SweepPlan.fromJson(
        row,
        ids.map((id) => steps[id]!).toList(),
      );
      batches[plan.id] = plan;
    }
  }

  Future<void> _requireForegroundOwnership(SweepPlan plan) async {
    if (!repository.vault._workerMode &&
        plan.automaticRule.isNotEmpty &&
        (await repository.vault.background._managed()).contains(
          OmniBackground.sweepId(plan.automaticRule),
        )) {
      throw const FundsException('background_owned');
    }
  }

  Future<void> reconcile() async {
    if (_polling || busy || _closed || _approving) return;
    _polling = true;
    final vault = repository.vault;
    var managed = <String>{};
    bool owns(SweepPlan plan) => vault._workerMode
        ? plan.automaticRule == vault._workerGrant?.rule
        : !managed.contains(OmniBackground.sweepId(plan.automaticRule));
    try {
      managed = await vault.background._managed();
      if (managed.isNotEmpty) await _readBackgroundActivity(managed);
      final steps = {
        for (final plan in batches.values.where(owns))
          ...plan.steps.map((step) => step.id),
      };
      await for (final r in store.records('transaction')) {
        if (r['step'] == null) {
          if (vault._workerMode) continue;
          singleTransactions[r['hash'] as String] = r;
        } else if (!steps.contains(r['step'])) {
          continue;
        }
        if (['confirmed', 'failed'].contains(r['state'])) continue;
        try {
          final tx = SignedChainTransaction.fromJson(_fm(r['signed']));
          final token = r['token'] == null
              ? null
              : TokenDefinition.fromJson(
                  Map<String, dynamic>.from(r['token'] as Map),
                );
          final receipt = await makeService(tx.networkId).fundReceipt(
            tx,
            recipient: r['recipient'] as String?,
            amount: r['amount'] == null ? null : _fb(r['amount']),
            token: token,
          );
          if (!['confirmed', 'failed', 'mismatch'].contains(receipt.state)) {
            continue;
          }
          r['state'] = receipt.state == 'mismatch'
              ? 'confirmed'
              : receipt.state;
          if (r['step'] == null) {
            if (receipt.state == 'mismatch') {
              r['state'] = 'failed';
              r['error'] = 'receipt_mismatch';
            }
            await _saveSingle(r);
          } else {
            await store.put('transaction', tx.hash, r);
          }
          for (final plan in batches.values.where(owns)) {
            for (final s in plan.steps.where(
              (s) => s.signed?.hash == tx.hash,
            )) {
              s.state = receipt.state == 'mismatch' ? 'failed' : receipt.state;
              if (receipt.state == 'mismatch') s.error = 'receipt_mismatch';
              s.actualFee = receipt.fee;
              await _saveStep(s);
            }
          }
        } catch (_) {
          /* Unknown is not failure; retain the original hash. */
        }
      }
      if (vault._workerMode) {
        for (final plan in batches.values.where(owns)) {
          for (final step in plan.steps.where(
            (step) =>
                step.kind == 'rentOrder' &&
                step.requestStarted &&
                !step.terminal,
          )) {
            try {
              // This branch can only query an already claimed request. It can
              // reconcile across a daily budget boundary and while paused.
              await _rentalStep(plan, step);
            } catch (_) {
              // Retain the original request ID for the next read-only attempt.
            }
          }
        }
      }
      for (final plan in batches.values.where(owns)) {
        if (!['completed', 'cancelled', 'failed'].contains(plan.state) &&
            plan.steps.every((s) => s.terminal)) {
          plan.state = plan.steps.any((s) => s.state == 'failed')
              ? 'failed'
              : 'completed';
          await _release(plan);
          await _savePlan(plan);
        }
      }
    } finally {
      _polling = false;
      _changed();
    }
    if (vault._workerMode) return;
    final waiting = batches.values
        .where((p) => owns(p) && p.state == 'waiting')
        .firstOrNull;
    if (waiting != null && !busy && !_closed && !_approving) {
      try {
        await execute(waiting);
      } on WalletProtectedException {
        waiting.state = 'paused';
        await _savePlan(waiting);
        _changed();
      } on FundsException catch (error) {
        waiting.state = 'paused';
        this.error = error.code;
        await _savePlan(waiting);
        _changed();
      }
    }
  }

  Future<void> resolveRental(
    SweepPlan plan,
    SweepStep step, {
    required String reason,
    String orderId = '',
    bool failed = false,
  }) async {
    await _requireForegroundOwnership(plan);
    if (!initialized ||
        busy ||
        !plan.steps.contains(step) ||
        step.kind != 'rentOrder' ||
        !step.requestStarted ||
        step.terminal) {
      throw const FundsException('batch_state');
    }
    if (reason.trim().isEmpty) {
      throw const FundsException('manual_reason_required');
    }
    if (!failed && orderId.trim().isEmpty) {
      throw const FundsException('provider_order_uncertain');
    }
    step.manualReason = reason.trim();
    if (failed) {
      step.state = 'failed';
      step.error = 'manual_failed';
    } else {
      step.orderId = orderId.trim();
      step.state = 'paused';
      step.error = '';
    }
    plan.state = 'paused';
    final audit = _fundID();
    await store.write([
      {'kind': 'step', 'id': step.id, 'payload': jsonEncode(step.toJson())},
      {'kind': 'batch', 'id': plan.id, 'payload': jsonEncode(plan.toJson())},
      {
        'kind': 'resolution',
        'id': audit,
        'payload': jsonEncode({
          'id': audit,
          'batch': plan.id,
          'step': step.id,
          'reason': step.manualReason,
          'orderId': step.orderId,
          'failed': failed,
          'time': DateTime.now().millisecondsSinceEpoch,
        }),
      },
    ]);
    _changed();
  }

  void pause() {
    _cancel = true;
    for (final p in batches.values.where(
      (p) => p.state == 'waiting' && p.automaticRule.isEmpty,
    )) {
      p.state = 'paused';
      unawaited(_savePlan(p).catchError((Object _) {}));
    }
  }

  Future<void> cancel(SweepPlan plan) async {
    await _requireForegroundOwnership(plan);
    if (busy) throw const FundsException('busy');
    for (final s in plan.steps) {
      if (s.signed != null && !s.broadcastAttempted) {
        await _saveTransaction(s, 'failed');
        if (s.kind == 'reclaim') {
          s.signed = null;
          s.startedAt = null;
          s.state = 'ready';
        } else {
          s.state = 'cancelled';
        }
        await _saveStep(s);
      }
      if (s.signed == null && !s.requestStarted && s.kind != 'reclaim') {
        s.state = 'cancelled';
        await _saveStep(s);
      }
      if (s.kind == 'reclaim') {
        final delegated = plan.steps
            .where(
              (d) =>
                  d.kind == 'delegate' &&
                  d.source == s.source &&
                  d.recipient == s.recipient &&
                  d.resource == s.resource &&
                  d.baseline == s.baseline,
            )
            .firstOrNull;
        if (delegated?.state != 'confirmed') {
          s.state = 'cancelled';
          await _saveStep(s);
        }
      }
    }
    plan.state = plan.steps.every((s) => s.terminal) ? 'cancelled' : 'paused';
    if (plan.state == 'cancelled') await _release(plan);
    await _savePlan(plan);
  }

  Future<void> _release(SweepPlan p) async {
    _manualApprovals.remove(p.id);
    final rows = <Map<String, Object?>>[];
    await for (final row in store.records('budget')) {
      if (row['batch'] != p.id) continue;
      final day = DateTime.fromMillisecondsSinceEpoch(row['time'] as int);
      var consumed = BigInt.zero;
      for (final s in p.steps.where(
        (s) => s.policy == row['policy'] && s.startedAt != null,
      )) {
        final started = DateTime.fromMillisecondsSinceEpoch(s.startedAt!);
        if (started.year != day.year ||
            started.month != day.month ||
            started.day != day.day) {
          continue;
        }
        if (s.kind == 'rentOrder' &&
            s.requestStarted &&
            s.quote!.paymentMode == 'prepaid') {
          consumed += s.amount;
        }
        if (s.signed != null &&
            s.broadcastAttempted &&
            (s.kind == 'topup' ||
                s.kind == 'rentalPayment' ||
                s.resourceStep)) {
          consumed += s.actualFee ?? s.feeLimit;
          if (s.state == 'confirmed' &&
              (s.kind == 'topup' || s.kind == 'rentalPayment')) {
            consumed += s.amount;
          }
        }
      }
      row['reserved'] = row['reserved'] ?? row['amount'];
      row['amount'] = consumed.toString();
      row['released'] = consumed == BigInt.zero;
      rows.add({'kind': 'budget', 'id': row['id'], 'payload': jsonEncode(row)});
    }
    await store.write(rows, releaseBatch: p.id);
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _cancel = true;
    _poll?.cancel();
    automation.dispose();
    monitor.removeListener(_changed);
    monitor.dispose();
    super.dispose();
  }
}
