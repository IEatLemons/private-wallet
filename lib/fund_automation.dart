part of 'wallet_core.dart';

/// Independently approved limits for a single Omni scope and asset.
class AutomaticSweepRule {
  const AutomaticSweepRule._(
    this.policy,
    this.dailyAmount,
    this.feeWallet,
    this.dailyFees,
    this.providerRevision,
  );

  final SweepPolicy policy;
  final BigInt dailyAmount;
  final String feeWallet;
  final BigInt dailyFees;
  final String providerRevision;

  Map<String, Object?> toJson() => {
    'id': policy.id,
    'policy': policy.toJson(),
    'dailyAmount': dailyAmount.toString(),
    'feeWallet': feeWallet,
    'dailyFees': dailyFees.toString(),
    'providerRevision': providerRevision,
  };

  factory AutomaticSweepRule.fromJson(Map<String, Object?> row) =>
      AutomaticSweepRule._(
        SweepPolicy.fromJson(_fm(row['policy'])),
        _fb(row['dailyAmount']),
        _fs(row['feeWallet']),
        _fb(row['dailyFees']),
        _fs(row['providerRevision']),
      );

  String get revision => _digest(_poolBytes(jsonEncode(toJson())));
}

class SweepFeeSettings {
  const SweepFeeSettings(this.chain, this.account, this.dailyCap);

  final int chain;
  final String account;
  final BigInt dailyCap;

  Map<String, Object?> toJson() => {
    'chain': chain,
    'account': account,
    'dailyCap': dailyCap.toString(),
  };

  factory SweepFeeSettings.fromJson(Map<String, Object?> row) =>
      SweepFeeSettings(
        row['chain'] as int,
        _fs(row['account']),
        _fb(row['dailyCap']),
      );

  String get revision => _digest(_poolBytes(jsonEncode(toJson())));
}

class FundAutomation extends ChangeNotifier {
  FundAutomation(this._controller);

  final FundController _controller;
  FundRepository get _repository => _controller.repository;
  FundStore get _store => _controller.store;
  WalletProtection? get _protection => _repository.vault.protection;

  final _rules = <String, AutomaticSweepRule>{};
  final _authorizations = <String, String>{};
  final _fees = <int, SweepFeeSettings>{};
  final _seen = <String, int>{};
  final _messages = <String, String>{};
  Timer? _timer;
  bool _running = false, _closed = false, _paused = false;
  int _generation = 0;
  Future<void>? _runCompletion;
  bool _handoff = false;
  WalletVault get _vault => _repository.vault;

  Iterable<AutomaticSweepRule> get rules => _rules.values;
  SweepFeeSettings? feesFor(int chain) => _fees[chain];
  AutomaticSweepRule? ruleFor(String id) => _rules[id];
  String? statusFor(String id) => _messages[id];
  bool get paused => _paused;
  bool get supported =>
      _vault.supportsOmniVaultImport &&
      (_protection != null || _vault._workerMode);

  Future<void> _load() async {
    if (!supported) return;
    _paused = await _repository.vault.automationPaused();
    await for (final row in _store.records('automatic_rule')) {
      final rule = AutomaticSweepRule.fromJson(row);
      final authorization = _fs(row['authorization']);
      if (!_authorized(rule, authorization)) continue;
      _rules[rule.policy.id] = rule;
      _authorizations[rule.policy.id] = authorization;
    }
    await for (final row in _store.records('automatic_fee')) {
      final settings = SweepFeeSettings.fromJson(row);
      _fees[settings.chain] = settings;
    }
    if (!_closed && !_vault._workerMode) {
      _timer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => unawaited(run().catchError((Object _) {})),
      );
    }
  }

  Future<void> refreshPause() async {
    _paused = await _vault.automationPaused();
    if (!_closed) notifyListeners();
  }

  Future<void> setPaused(bool pause, {WalletApproval? approval}) async {
    if (!supported) throw const FundsException('batch_state');
    if (!pause) {
      _protection!.consume(
        approval,
        WalletApprovalPurpose.configure,
        'resume-automation',
      );
    }
    _generation++;
    if (pause) _paused = true;
    await _repository.vault.setAutomationPaused(pause);
    _paused = pause;
    if (!_closed) notifyListeners();
  }

  Future<void> setFees(
    SweepFeeSettings fees, {
    required WalletApproval approval,
  }) async {
    _protection!.consume(
      approval,
      WalletApprovalPurpose.configure,
      fees.revision,
    );
    final account = _repository.accounts[fees.account];
    if (fees.dailyCap <= BigInt.zero ||
        account == null ||
        account.chain != fees.chain ||
        !account.signable ||
        account.conflict ||
        account.binding.frozen ||
        account.binding.purpose != FundPurpose.fee) {
      throw const FundsException('invalid_sponsor');
    }
    _generation++;
    await _store.put('automatic_fee', '${fees.chain}', fees.toJson());
    _fees[fees.chain] = fees;
    if (!_closed) notifyListeners();
  }

  AutomaticSweepRule prepareRule(SweepPolicy policy, BigInt dailyAmount) {
    policy.validate();
    final fees = _fees[policy.chain];
    final provider = _controller.providers[policy.rental];
    final resource = _repository.accounts[policy.resourceAccount];
    final feeSource = fees == null ? null : _repository.accounts[fees.account];
    if (!supported ||
        !policy.enabled ||
        policy.project.isEmpty ||
        policy.platform.isEmpty ||
        policy.account.isNotEmpty ||
        policy.purpose != FundPurpose.userDeposit ||
        policy.minimum <= BigInt.zero ||
        policy.maximum < policy.minimum ||
        dailyAmount < policy.maximum ||
        feeSource == null ||
        feeSource.binding.purpose != FundPurpose.fee ||
        !feeSource.signable ||
        feeSource.conflict ||
        feeSource.binding.frozen ||
        policy.feeAccount != feeSource.key ||
        policy.dailyCap <= BigInt.zero ||
        policy.feeCap > fees!.dailyCap ||
        policy.dailyCap > fees.dailyCap ||
        (policy.resourceAccount.isNotEmpty &&
            (resource == null ||
                resource.chain != policy.chain ||
                resource.binding.purpose != FundPurpose.resource ||
                !resource.signable ||
                resource.conflict ||
                resource.binding.frozen)) ||
        (policy.rental.isNotEmpty &&
            (provider == null ||
                !provider.enabled ||
                !provider.canReconcileAutomaticOrder))) {
      throw const FundsException('automatic_rule_invalid');
    }
    return AutomaticSweepRule._(
      policy,
      dailyAmount,
      fees.account,
      fees.dailyCap,
      provider == null
          ? ''
          : _digest(_poolBytes(jsonEncode(provider.toJson()))),
    );
  }

  Future<void> enable(
    AutomaticSweepRule rule, {
    required WalletApproval approval,
  }) async {
    _protection!.consume(
      approval,
      WalletApprovalPurpose.configure,
      rule.revision,
    );
    _validateRule(rule);
    if (_rules.values.any(
      (existing) =>
          existing.policy.id != rule.policy.id &&
          existing.policy.chain == rule.policy.chain &&
          existing.policy.project == rule.policy.project &&
          existing.policy.platform == rule.policy.platform &&
          existing.policy.asset == rule.policy.asset,
    )) {
      throw const FundsException('automatic_rule_invalid');
    }
    _generation++;
    final authorization = WalletProtection._seal(
      _protection!._requireSessionKey(),
      utf8.encode(rule.revision),
      'automatic_rule:${rule.policy.id}',
    );
    await _store.put('automatic_rule', rule.policy.id, {
      ...rule.toJson(),
      'authorization': authorization,
    });
    _rules[rule.policy.id] = rule;
    _authorizations[rule.policy.id] = authorization;
    _messages.remove(rule.policy.id);
    if (!_closed) notifyListeners();
    if (_controller.initialized && !_running) {
      unawaited(run().catchError((Object _) {}));
    }
  }

  Future<void> disable(String id) async {
    _generation++;
    _rules.remove(id);
    _authorizations.remove(id);
    await _vault.background.revoke(OmniBackground.sweepId(id));
    await _store.remove('automatic_rule', id);
    _messages.remove(id);
    if (!_closed) notifyListeners();
  }

  bool _authorized(AutomaticSweepRule rule, String authorization) {
    final grant = _vault._workerGrant;
    if (grant != null) {
      return grant.kind == 'sweep' &&
          grant.rule == rule.policy.id &&
          grant.revision == rule.revision;
    }
    if (authorization.isEmpty) return false;
    try {
      final revision = WalletProtection._open(
        _protection!._requireSessionKey(),
        authorization,
        'automatic_rule:${rule.policy.id}',
      );
      return utf8.decode(revision) == rule.revision;
    } catch (_) {
      return false;
    }
  }

  void _validateRule(AutomaticSweepRule rule) {
    final current = _repository.policies[rule.policy.id];
    if (current == null ||
        prepareRule(current, rule.dailyAmount).revision != rule.revision) {
      throw const FundsException('policy_changed');
    }
  }

  bool _matches(AutomaticSweepRule rule, FundAccount account) {
    final source = account.collectionSource;
    return source != null &&
        source.state == 'allocated' &&
        source.purpose == FundPurpose.userDeposit &&
        !account.needsRelease &&
        rule.policy.matches(account, rule.policy.token) &&
        source.project == rule.policy.project &&
        source.platform == rule.policy.platform;
  }

  void _check(
    AutomaticSweepRule rule,
    int generation, {
    bool requireEnabled = true,
  }) {
    if (_closed ||
        _paused ||
        (requireEnabled &&
            !_vault._workerMode &&
            _protection?.unlocked != true) ||
        generation != _generation ||
        (requireEnabled &&
            (ruleFor(rule.policy.id)?.revision != rule.revision ||
                !_authorized(rule, _authorizations[rule.policy.id] ?? '')))) {
      throw const FundsException('automatic_paused');
    }
    _validateRule(rule);
  }

  int _day(int millis) => millis ~/ Duration.millisecondsPerDay;

  bool _active(SweepPlan plan) =>
      !['cancelled', 'failed', 'completed'].contains(plan.state);

  BigInt _cost(SweepPlan plan, int chain) {
    var total = BigInt.zero;
    for (final step in plan.steps) {
      if (!step.source.startsWith('$chain:')) continue;
      total += step.feeLimit;
      if (step.kind == 'topup' ||
          step.kind == 'rentOrder' && step.quote?.paymentAddress == null) {
        total += step.amount;
      }
      if (step.kind == 'rentalPayment') total += step.amount;
    }
    return total;
  }

  BigInt _amount(SweepPlan plan) => plan.steps
      .where((step) => step.kind == 'transfer')
      .fold(BigInt.zero, (sum, step) => sum + step.amount);

  void _validateBudget(AutomaticSweepRule rule, SweepPlan plan) {
    final day = _day(DateTime.now().millisecondsSinceEpoch);
    if (_day(plan.createdAt) != day) {
      throw const FundsException('preview_expired');
    }
    var total = _amount(plan);
    var costs = _cost(plan, rule.policy.chain);
    for (final existing in _controller.batches.values) {
      if (existing.id == plan.id ||
          existing.automaticRule.isEmpty ||
          _day(existing.createdAt) != day) {
        continue;
      }
      if (existing.automaticRule == rule.policy.id) total += _amount(existing);
      costs += _cost(existing, rule.policy.chain);
    }
    if (total > rule.dailyAmount || costs > rule.dailyFees) {
      throw const FundsException('daily_cap');
    }
  }

  Future<SweepPlan> preview(AutomaticSweepRule rule) async {
    _validateRule(rule);
    await _repository.refreshCollectionScope(
      rule.policy.project,
      rule.policy.platform,
    );
    await _repository.refreshSources();
    return _preview(rule, rotate: false);
  }

  Future<SweepPlan> _preview(
    AutomaticSweepRule rule, {
    required bool rotate,
  }) async {
    final accounts =
        _repository.accounts.values.where((a) => _matches(rule, a)).toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    final next = accounts.isEmpty
        ? 0
        : (_seen[rule.policy.id] ?? 0) % accounts.length;
    final slice = [
      ...accounts.skip(next),
      ...accounts.take(next),
    ].take(40).toList();
    if (rotate) _seen[rule.policy.id] = next + slice.length;
    return _controller._preview(
      [
        for (final a in slice)
          FundSnapshot(
            account: a.key,
            chain: a.chain,
            address: a.address,
            token: rule.policy.token,
            attemptedAt: 0,
          ),
      ],
      releases: const {},
      automatic: rule,
    );
  }

  Future<void> run() async {
    if (_closed ||
        _paused ||
        _running ||
        _handoff ||
        _controller.busy ||
        (!_vault._workerMode && _protection?.unlocked != true) ||
        _rules.isEmpty) {
      return;
    }
    _running = true;
    final completion = Completer<void>();
    _runCompletion = completion.future;
    final generation = _generation;
    var lease = false;
    try {
      if (_vault.background.available || _vault._workerMode) {
        if (await _vault.background._paused(OmniJobKind.sweep)) return;
        lease =
            await _vault._rawMacCall<bool>('background.acquireExecution') ==
            true;
        if (!lease) return;
        await _controller._readBackgroundActivity(null);
      }
      // Reconcile receipts and provider orders before looking for new work.
      if (!_vault._workerMode) await _controller.reconcile();
      final managed = await _vault.background._managed();
      await _repository.refreshSources();
      for (final rule in _rules.values.toList()) {
        try {
          if (managed.contains(OmniBackground.sweepId(rule.policy.id))) {
            continue;
          }
          await _vault._checkWorker();
          _check(rule, generation);
          final previous = _controller.batches.values
              .where(
                (plan) => plan.automaticRule == rule.policy.id && _active(plan),
              )
              .firstOrNull;
          if (previous != null) {
            if (_vault._workerMode) {
              await _repository.refreshCollectionScope(
                rule.policy.project,
                rule.policy.platform,
              );
              await _controller.execute(previous);
            }
            _messages[rule.policy.id] = previous.state;
            continue;
          }
          await _repository.refreshCollectionScope(
            rule.policy.project,
            rule.policy.platform,
          );
          await _repository.refreshSources();
          final plan = await _preview(rule, rotate: true);
          _check(rule, generation);
          if (plan.steps.isEmpty) {
            _messages[rule.policy.id] = 'noSteps';
            continue;
          }
          _validateBudget(rule, plan);
          await _controller._approveAutomatic(plan, rule, generation);
          await _controller.execute(plan);
          _messages[rule.policy.id] = plan.state;
        } on FundsException catch (error) {
          _messages[rule.policy.id] = error.code;
        } catch (_) {
          _messages[rule.policy.id] = 'operation_failed';
        }
      }
    } finally {
      if (lease) {
        try {
          await _vault._rawMacCall<void>('background.releaseExecution');
        } catch (_) {}
      }
      _running = false;
      _runCompletion = null;
      completion.complete();
      if (!_closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    _generation++;
    _timer?.cancel();
    super.dispose();
  }
}
