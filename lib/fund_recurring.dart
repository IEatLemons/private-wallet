part of 'wallet_core.dart';

typedef SweepTargets = Map<int, ({String recipient, BigInt feeCap})>;

enum RecurringSweepCadence { weekly, monthly, threshold }

class RecurringSweepRule {
  RecurringSweepRule._({
    required this.id,
    required this.name,
    required this.cadence,
    required this.createdAt,
    required this.timeZoneOffsetMinutes,
    required SweepTargets targets,
    required Map<String, TokenDefinition?> assets,
    required Set<String> accounts,
    required Map<String, BigInt> thresholds,
    required Map<int, String> gas,
    Map<String, String> platformBindings = const {},
    Map<String, String> platformAssignments = const {},
    Map<String, SweepPolicy> platformPolicies = const {},
    Map<String, String> platformProviders = const {},
    Map<String, String> skipped = const {},
  }) : platformBindings = Map.unmodifiable(platformBindings),
       platformAssignments = Map.unmodifiable(platformAssignments),
       platformPolicies = Map.unmodifiable(platformPolicies),
       platformProviders = Map.unmodifiable(platformProviders),
       skipped = Map.unmodifiable(skipped),
       targets = Map.unmodifiable(targets),
       assets = Map.unmodifiable(assets),
       accounts = Set.unmodifiable(accounts),
       thresholds = Map.unmodifiable(thresholds),
       gas = Map.unmodifiable(gas);

  final String id, name;
  final RecurringSweepCadence cadence;
  final int createdAt, timeZoneOffsetMinutes;
  final SweepTargets targets;
  final Map<String, TokenDefinition?> assets;
  final Set<String> accounts;
  final Map<String, BigInt> thresholds;
  final Map<int, String> gas;
  final Map<String, String> platformBindings,
      platformAssignments,
      platformProviders;
  final Map<String, SweepPolicy> platformPolicies;
  final Map<String, String> skipped;

  factory RecurringSweepRule.fromJson(Map<String, Object?> row) =>
      RecurringSweepRule._(
        id: _fs(row['id']),
        name: _fs(row['name']),
        cadence: RecurringSweepCadence.values.byName(_fs(row['cadence'])),
        createdAt: row['createdAt'] as int,
        timeZoneOffsetMinutes: _fi(row['timeZoneOffsetMinutes']),
        targets: _fm(row['targets']).map((key, value) {
          final data = _fm(value);
          return MapEntry(int.parse(key), (
            recipient: _fs(data['recipient']),
            feeCap: _fb(data['feeCap']),
          ));
        }),
        assets: _fm(row['assets']).map(
          (key, value) => MapEntry(
            key,
            value == null
                ? null
                : TokenDefinition.fromJson(
                    Map<String, dynamic>.from(value as Map),
                  ),
          ),
        ),
        accounts: (row['accounts'] as List).cast<String>().toSet(),
        thresholds: _fm(row['thresholds']).map((k, v) => MapEntry(k, _fb(v))),
        gas: _fm(row['gas']).map((k, v) => MapEntry(int.parse(k), _fs(v))),
        platformBindings: _fm(
          row['platformBindings'] ?? const {},
        ).cast<String, String>(),
        platformAssignments: _fm(
          row['platformAssignments'] ?? const {},
        ).cast<String, String>(),
        platformPolicies: _fm(
          row['platformPolicies'] ?? const {},
        ).map((id, data) => MapEntry(id, SweepPolicy.fromJson(_fm(data)))),
        platformProviders: _fm(
          row['platformProviders'] ?? const {},
        ).cast<String, String>(),
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'cadence': cadence.name,
    'createdAt': createdAt,
    'timeZoneOffsetMinutes': timeZoneOffsetMinutes,
    'targets': targets.map(
      (key, value) => MapEntry('$key', {
        'recipient': value.recipient,
        'feeCap': value.feeCap.toString(),
      }),
    ),
    'assets': assets.map((k, v) => MapEntry(k, v?.toJson())),
    'accounts': accounts.toList()..sort(),
    'thresholds': thresholds.map((k, v) => MapEntry(k, v.toString())),
    'gas': gas.map((k, v) => MapEntry('$k', v)),
    if (platformBindings.isNotEmpty) ...{
      'platformBindings': platformBindings,
      'platformAssignments': platformAssignments,
      'platformPolicies': platformPolicies.map(
        (id, p) => MapEntry(id, p.toJson()),
      ),
      'platformProviders': platformProviders,
    },
  };

  String get revision => _digest(_poolBytes(jsonEncode(toJson())));

  int nextAfter(int millis) {
    if (cadence == RecurringSweepCadence.threshold) {
      return millis + const Duration(minutes: 5).inMilliseconds;
    }
    if (cadence == RecurringSweepCadence.weekly) {
      const week = Duration(days: 7);
      return createdAt +
          ((millis - createdAt) ~/ week.inMilliseconds + 1) *
              week.inMilliseconds;
    }
    // Anchor the day of month to the offset selected at authorization.
    final offset = Duration(minutes: timeZoneOffsetMinutes).inMilliseconds;
    final anchor = DateTime.fromMillisecondsSinceEpoch(
      createdAt + offset,
      isUtc: true,
    );
    final now = DateTime.fromMillisecondsSinceEpoch(
      millis + offset,
      isUtc: true,
    );
    final month = (now.year - anchor.year) * 12 + now.month - anchor.month;
    DateTime occurrence(int offset) {
      final last = DateTime.utc(anchor.year, anchor.month + offset + 1, 0).day;
      return DateTime.utc(
        anchor.year,
        anchor.month + offset,
        min(anchor.day, last),
        anchor.hour,
        anchor.minute,
        anchor.second,
        anchor.millisecond,
      );
    }

    final candidate = occurrence(month);
    return (candidate.isAfter(now) ? candidate : occurrence(month + 1))
            .millisecondsSinceEpoch -
        offset;
  }
}

class FundRecurringSweeps {
  FundRecurringSweeps(this._controller);

  final FundController _controller;
  FundRepository get _repository => _controller.repository;
  FundStore get _store => _controller.store;
  WalletProtection? get _protection => _controller._protection;

  final _rules = <String, RecurringSweepRule>{};
  final _proofs = <String, String>{};
  final _progress = <String, ({int next, Set<String> high})>{};
  final _status = <String, String>{};
  final _retryAfter = <String, int>{};
  bool _running = false;

  bool get supported => _protection != null && !_repository.vault._workerMode;
  Iterable<RecurringSweepRule> get rules => _rules.values;
  bool enabled(String id) => _proofs.containsKey(id);
  int? nextRun(String id) => _progress[id]?.next;
  String? status(String id) => _status[id];
  bool needsReapproval(String id) =>
      !enabled(id) && _requiresPlatformReapproval(_status[id] ?? '');

  Future<void> _load() async {
    if (!supported) return;
    await for (final row in _store.records('recurring_sweep')) {
      final rule = RecurringSweepRule.fromJson(row);
      _rules[rule.id] = rule;
      final proof = _fs(row['authorization']);
      if (proof.isNotEmpty) _proofs[rule.id] = proof;
      final reason = _fs(row['blockedReason']);
      if (_requiresPlatformReapproval(reason)) _status[rule.id] = reason;
      final saved = await _store.get('recurring_next', rule.id);
      _progress[rule.id] = (
        next: _fi(saved?['next'], rule.createdAt),
        high: (saved?['high'] as List? ?? const []).cast<String>().toSet(),
      );
    }
  }

  static bool _eligible(FundAccount a) =>
      a.hasWalletSource &&
      a.sources.every((source) => source.kind == 'wallet') &&
      !a.binding.frozen &&
      !a.conflict &&
      a.signable &&
      !a.needsRelease &&
      a.binding.purpose != FundPurpose.fee &&
      a.binding.purpose != FundPurpose.resource;

  Future<RecurringSweepRule> prepare({
    required String name,
    required RecurringSweepCadence cadence,
    required SweepTargets targets,
    required Set<String> assets,
    required Map<String, BigInt> thresholds,
    Set<String>? accounts,
    SweepSources? sources,
  }) async {
    if (!supported) throw const FundsException('recurring_unavailable');
    if (targets.isEmpty && (sources?.platforms.isEmpty ?? true)) {
      throw const FundsException('sweep_target_required');
    }
    await _repository.refreshSources();
    final catalog = _controller._selectSweepAssets(
      await _controller.sweepAssets({...targets.keys, ...?sources?.chains}),
      assets,
    );
    sources?._validateTargets(catalog.keys, targets);
    if (cadence == RecurringSweepCadence.threshold &&
        (thresholds.length != catalog.length ||
            catalog.keys.any(
              (key) => (thresholds[key] ?? BigInt.zero) <= BigInt.zero,
            ))) {
      throw const FundsException('sweep_threshold_required');
    }
    final gas = <int, String>{};
    final scope = <String>{};
    final platformBindings = <String, String>{};
    final platformAssignments = <String, String>{};
    final platformPolicies = <String, SweepPolicy>{};
    final platformProviders = <String, String>{};
    final skipped = <String, String>{};
    final platformScope = sources?.platforms ?? const {};
    final policies = platformScope.isEmpty
        ? const <String, SweepPolicy>{}
        : await _repository._readPolicies();
    for (final e in platformScope.entries) {
      final account = _repository.accounts[e.key];
      if (account == null) {
        skipped[e.key] = 'source_missing';
        continue;
      }
      final owner = account._standalonePlatformSource;
      for (final asset in catalog.entries.where(
        (asset) => asset.key.startsWith('${account.chain}:'),
      )) {
        final pair = '${account.key}|${asset.key}';
        try {
          if (owner == null) {
            throw FundsException(account._standalonePlatformError);
          }
          if (!e.value.contains(_sweepOwner(owner))) {
            throw const FundsException('binding_changed');
          }
          await _repository.validateCurrent(account);
          final p = _platformPolicy(account, asset.value, policies.values);
          if (fundAccountKey(account.chain, p.recipient) == account.key) {
            throw const FundsException('self_transfer');
          }
          if (p.rental.isNotEmpty && p.resourceOrder.contains('rental')) {
            platformProviders[p.rental] =
                platformProviders[p.rental] ??
                await _providerRevision(p.rental);
          }
          platformBindings[account.key] = account.revision;
          platformAssignments[pair] = p.id;
          platformPolicies[p.id] = p;
        } on FundsException catch (error) {
          skipped[pair] = error.code;
        }
      }
    }
    final sponsors = {
      for (final p in platformPolicies.values) ...[
        p.feeAccount,
        p.resourceAccount,
      ],
    };
    final walletScope = sources?.wallets ?? accounts;
    for (final e in targets.entries) {
      final network = fundNetwork(e.key);
      network.validateAddress(e.value.recipient);
      if (e.value.feeCap <= BigInt.zero) {
        throw const FundsException('invalid_policy');
      }
      final station = await _repository.readGasWallet(e.key);
      gas[e.key] = jsonEncode(station?.toJson());
      final recipient = fundAccountKey(e.key, e.value.recipient);
      final eligible = _repository.accounts.values.where(
        (a) =>
            a.chain == e.key &&
            _eligible(a) &&
            a.key != station?.account &&
            a.key != recipient &&
            !sponsors.contains(a.key) &&
            (walletScope == null || walletScope.contains(a.key)),
      );
      if (sources == null && eligible.isEmpty) {
        throw const FundsException('no_sweep_wallets');
      }
      scope.addAll(eligible.map((a) => a.key));
      if (sources != null) {
        for (final key in sources.wallets.where(
          (key) => key.startsWith('${e.key}:'),
        )) {
          if (scope.contains(key)) continue;
          final a = _repository.accounts[key];
          skipped[key] = switch (a) {
            null => 'source_missing',
            _ when key == recipient => 'self_transfer',
            _
                when key == station?.account ||
                    sponsors.contains(key) ||
                    a.binding.purpose == FundPurpose.fee ||
                    a.binding.purpose == FundPurpose.resource =>
              'sweep_fee_wallet',
            _ when a.hasPoolSource => 'sweep_managed_source',
            _ => a._standalonePlatformError,
          };
        }
      }
    }
    scope.addAll(platformBindings.keys);
    if (scope.isEmpty) {
      throw FundsException(skipped.values.firstOrNull ?? 'no_sweep_wallets');
    }
    final created = DateTime.now();
    return RecurringSweepRule._(
      id: _fundID(),
      name: name.trim(),
      cadence: cadence,
      createdAt: created.millisecondsSinceEpoch,
      timeZoneOffsetMinutes: created.timeZoneOffset.inMinutes,
      targets: targets,
      assets: catalog,
      accounts: scope,
      thresholds: thresholds,
      gas: gas,
      platformBindings: platformBindings,
      platformAssignments: platformAssignments,
      platformPolicies: platformPolicies,
      platformProviders: platformProviders,
      skipped: skipped,
    );
  }

  Future<String> _providerRevision(String id) async {
    final row = await _store.get('provider', id);
    final p = row == null ? null : RentalProviderConfig.fromJson(row);
    if (p == null || !p.enabled || !p.canReconcileAutomaticOrder) {
      throw const FundsException('automatic_rule_invalid');
    }
    return _digest(_poolBytes(jsonEncode(p.toJson())));
  }

  bool _requiresPlatformReapproval(String reason) => const {
    'policy_changed',
    'binding_changed',
    'no_policy',
    'policy_conflict',
    'invalid_policy',
    'invalid_provider',
    'automatic_rule_invalid',
  }.contains(reason);

  Future<void> _validatePlatformScope(RecurringSweepRule rule) async {
    if (rule.platformBindings.isEmpty) return;
    final policies = await _repository._readPolicies();
    for (final e in rule.platformBindings.entries) {
      final a = _repository.accounts[e.key];
      if (a == null ||
          a.revision != e.value ||
          a._standalonePlatformSource == null) {
        throw const FundsException('binding_changed');
      }
      await _repository.validateCurrent(a);
    }
    for (final e in rule.platformAssignments.entries) {
      final parts = e.key.split('|');
      final a = _repository.accounts[parts.first]!;
      final current = _platformPolicy(
        a,
        rule.assets[parts.last],
        policies.values,
      );
      if (current.id != e.value ||
          jsonEncode(current.toJson()) !=
              jsonEncode(rule.platformPolicies[e.value]?.toJson())) {
        throw const FundsException('policy_changed');
      }
    }
    for (final e in rule.platformProviders.entries) {
      if (await _providerRevision(e.key) != e.value) {
        throw const FundsException('policy_changed');
      }
    }
  }

  Future<void> enable(RecurringSweepRule rule, WalletApproval? approval) async {
    final protection = _protection;
    if (!supported || protection == null) {
      throw const FundsException('recurring_unavailable');
    }
    protection.consume(
      approval,
      WalletApprovalPurpose.configure,
      rule.revision,
    );
    if (rule.platformBindings.isNotEmpty) {
      await _repository.refreshSources();
      try {
        await _validatePlatformScope(rule);
      } on FundsException catch (error) {
        if (_rules.containsKey(rule.id) &&
            _requiresPlatformReapproval(error.code)) {
          await pause(rule, reason: error.code);
        }
        rethrow;
      }
    }
    final proof = WalletProtection._seal(
      protection._requireSessionKey(),
      utf8.encode(rule.revision),
      'recurring_sweep:${rule.id}',
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final progress = (
      next: rule.cadence == RecurringSweepCadence.threshold
          ? now
          : rule.nextAfter(now),
      high: _progress[rule.id]?.high ?? <String>{},
    );
    await _store.write([
      _record('recurring_sweep', rule.id, {
        ...rule.toJson(),
        'authorization': proof,
      }),
      _progressRecord(rule.id, progress),
    ]);
    _rules[rule.id] = rule;
    _proofs[rule.id] = proof;
    _progress[rule.id] = progress;
    _status.remove(rule.id);
    _retryAfter.remove(rule.id);
    _controller._changed();
  }

  Future<void> pause(RecurringSweepRule rule, {String? reason}) async {
    _proofs.remove(rule.id);
    if (reason != null) _status[rule.id] = reason;
    await _store.put('recurring_sweep', rule.id, {
      ...rule.toJson(),
      'blockedReason': ?reason,
    });
    _controller._changed();
  }

  Map<String, Object?> _record(
    String kind,
    String id,
    Map<String, Object?> row,
  ) => {'kind': kind, 'id': id, 'payload': jsonEncode(row)};

  Map<String, Object?> _progressRecord(
    String id,
    ({int next, Set<String> high}) progress,
  ) => _record('recurring_next', id, {
    'next': progress.next,
    'high': progress.high.toList(),
  });

  void _check(RecurringSweepRule rule) {
    final proof = _proofs[rule.id];
    final protection = _protection;
    if (!supported ||
        protection?.unlocked != true ||
        _controller._closed ||
        _controller.automation.paused ||
        proof == null) {
      throw const FundsException('recurring_paused');
    }
    final revision = WalletProtection._open(
      protection!._requireSessionKey(),
      proof,
      'recurring_sweep:${rule.id}',
    );
    if (utf8.decode(revision) != rule.revision) {
      throw const FundsException('policy_changed');
    }
  }

  void _checkPlan(SweepPlan plan) {
    final rule = _rules[plan.recurringRule];
    if (rule == null || rule.revision != plan.recurringRevision) {
      throw const FundsException('policy_changed');
    }
    _check(rule);
  }

  Future<Set<String>> _aboveThreshold(RecurringSweepRule rule) async {
    final totals = <String, BigInt>{};
    final accounts = _repository.accounts.values
        .where(
          (a) =>
              rule.accounts.contains(a.key) &&
              (_eligible(a) || rule.platformBindings.containsKey(a.key)),
        )
        .toList();
    for (final a in accounts) {
      _check(rule);
      final service = _controller.makeService(a.chain);
      for (final e in rule.assets.entries.where(
        (e) =>
            e.key.startsWith('${a.chain}:') &&
            (!rule.platformBindings.containsKey(a.key) ||
                rule.platformAssignments.containsKey('${a.key}|${e.key}')),
      )) {
        final token = e.value;
        final units = token == null
            ? (await service.getNativeBalanceForAddress(a.address)).getInWei
            : await service.getTokenBalanceForAddress(a.address, token);
        final available = _positive(
          units - (a.binding.reserved[e.key] ?? BigInt.zero),
        );
        totals.update(
          e.key,
          (sum) => sum + available,
          ifAbsent: () => available,
        );
      }
    }
    return {
      for (final e in rule.thresholds.entries)
        if ((totals[e.key] ?? BigInt.zero) > e.value) e.key,
    };
  }

  Future<void> run() async {
    if (!supported ||
        _running ||
        _controller.busy ||
        _controller._approving ||
        _controller._closed ||
        _protection?.unlocked != true ||
        _proofs.isEmpty ||
        _controller.automation.paused) {
      return;
    }
    _running = true;
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final rule in _rules.values.toList()) {
        final previous = _progress[rule.id];
        if (!enabled(rule.id) ||
            previous == null ||
            previous.next > now ||
            (_retryAfter[rule.id] ?? 0) > now ||
            _controller._activeSweeps.any((p) => p.recurringRule == rule.id)) {
          continue;
        }
        _retryAfter.remove(rule.id);
        try {
          _check(rule);
          // Verify pinned sponsors even when a threshold check is read-only.
          for (final e in rule.gas.entries) {
            if (jsonEncode(
                  (await _repository.readGasWallet(e.key))?.toJson(),
                ) !=
                e.value) {
              throw const FundsException('gas_wallet_changed');
            }
          }
          var selected = rule.assets;
          Set<String> high = const {};
          if (rule.cadence == RecurringSweepCadence.threshold ||
              rule.platformBindings.isNotEmpty) {
            await _repository.refreshSources();
          }
          await _validatePlatformScope(rule);
          if (rule.cadence == RecurringSweepCadence.threshold) {
            high = await _aboveThreshold(rule);
            selected = {
              for (final key in high.difference(previous.high))
                key: rule.assets[key],
            };
          }
          final plan = selected.isEmpty
              ? null
              : await _controller._preview(
                  const [],
                  targets: rule.targets,
                  assets: selected,
                  accounts: rule.accounts,
                  recurringRule: rule,
                );
          _check(rule);
          final transferred = plan?.steps
              .where((step) => step.kind == 'transfer')
              .map(
                (step) => fundAssetKey(
                  int.parse(step.source.split(':').first),
                  step.token,
                ),
              );
          final progress = (
            next: rule.nextAfter(DateTime.now().millisecondsSinceEpoch),
            high: {...previous.high, ...?transferred}.intersection(high),
          );
          final record = _progressRecord(rule.id, progress);
          if (plan != null && plan.steps.isNotEmpty) {
            if (_controller.busy || _controller._approving) {
              throw const FundsException('busy');
            }
            _controller._approving = true;
            try {
              await _controller._approve(plan, recurringUpdate: record);
              _progress[rule.id] = progress;
            } finally {
              _controller._approving = false;
            }
            await _controller.execute(plan);
            if (enabled(rule.id)) _status[rule.id] = plan.state;
          } else {
            await _store.write([record]);
            _progress[rule.id] = progress;
            _status[rule.id] = plan?.skipped.values.firstOrNull ?? 'noSteps';
          }
        } on FundsException catch (error) {
          _status[rule.id] = error.code;
          if (rule.platformBindings.isNotEmpty &&
              _requiresPlatformReapproval(error.code)) {
            await pause(rule, reason: error.code);
          } else if (error.code != 'busy') {
            _retryAfter[rule.id] =
                now + const Duration(minutes: 5).inMilliseconds;
          }
        } catch (_) {
          _status[rule.id] = 'operation_failed';
          _retryAfter[rule.id] =
              now + const Duration(minutes: 5).inMilliseconds;
        }
      }
    } finally {
      _running = false;
      _controller._changed();
    }
  }
}
