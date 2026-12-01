part of 'wallet_core.dart';

/// A worker receives only the metadata for its current grant. Keys stay in the
/// native scoped store and are fetched by the existing signer when needed.
class _OmniWorkerGrant {
  _OmniWorkerGrant(Map<Object?, Object?> row)
    : id = row['id'] as String,
      service = row['service'] as String,
      platform = row['platform'] as String,
      kind = row['kind'] as String,
      generation = row['generation'] as String,
      rule = row['rule'] as String,
      revision = row['revision'] as String,
      sponsors = [
        for (final source in (row['sponsors'] as List))
          FundSource.fromJson(_fm(source)),
      ];

  final String id, service, platform, kind, rule, revision, generation;
  final List<FundSource> sponsors;
}

enum OmniJobKind { presence, refill, sweep }

enum OmniJobState { off, online, approval, waiting, paused }

enum OmniBackgroundPhase {
  checkingInventory,
  syncingAddresses,
  refilling,
  reconciling,
  checkingCollection,
  collecting,
}

typedef OmniLockOverview = ({
  Map<OmniJobKind, OmniJobState> jobs,
  bool idle,
  int? connectionCount,
  int connectedCount,
  int checkedCount,
  DateTime? lastChecked,
  DateTime? lastHeartbeat,
  OmniBackgroundPhase? phase,
  DateTime? startedAt,
});

class OmniBackground {
  OmniBackground(this._vault);

  final WalletVault _vault;
  bool get available =>
      !_vault._workerMode &&
      (_vault._androidOmni != null ||
          (_vault._store is MacWalletSecretStore && _vault._database != null));

  List<OmniJobKind> get supportedJobs => _vault._androidOmni == null
      ? OmniJobKind.values
      : const [OmniJobKind.presence, OmniJobKind.refill];

  static String presenceId(OmniPoolConnection connection, String platform) =>
      'presence:${_digest(_poolBytes('${connection.service}\n$platform'))}';

  static String refillId(OmniPoolConnection connection, String platform) =>
      'refill:${_digest(_poolBytes('${connection.service}\n$platform'))}';
  static String sweepId(String rule) => 'sweep:$rule';

  Future<Map<Object?, Object?>> status() async {
    if (!available) return const {'service': 'unavailable'};
    return await _vault._omniCall<Map<Object?, Object?>>('background.status') ??
        const {'service': 'unavailable'};
  }

  static const resumeScope = 'resume-omni-jobs';

  Map<OmniJobKind, OmniJobState> _jobStates(Map<Object?, Object?>? values) => {
    for (final kind in supportedJobs)
      if (values?[kind.name] case final String state)
        kind: OmniJobState.values.byName(state),
  };

  Future<Map<OmniJobKind, OmniJobState>> lockState() async => _jobStates(
    await _vault._omniCall<Map<Object?, Object?>>('background.lockState'),
  );

  Future<OmniLockOverview> lockOverview() async {
    final info = await _vault._omniCall<Map<Object?, Object?>>(
      'background.lockOverview',
    );
    final connections = info?['connections'] as Map?;
    return (
      jobs: _jobStates(info?['jobs'] as Map<Object?, Object?>?),
      idle: info?['idle'] == true,
      connectionCount: connections?['configured'] as int?,
      connectedCount: connections?['connected'] as int? ?? 0,
      checkedCount: connections?['checked'] as int? ?? 0,
      lastChecked: DateTime.tryParse(
        connections?['last_checked'] as String? ?? '',
      ),
      lastHeartbeat: switch (info?['last_heartbeat']) {
        final int millis => DateTime.fromMillisecondsSinceEpoch(millis),
        _ => null,
      },
      phase: OmniBackgroundPhase.values
          .where((phase) => phase.name == info?['phase'])
          .firstOrNull,
      startedAt: switch (info?['started_at']) {
        final int millis => DateTime.fromMillisecondsSinceEpoch(millis),
        _ => null,
      },
    );
  }

  Future<void> captureConnections() async {
    if (!available) return;
    try {
      await _vault._omniCall<void>('background.captureConnections');
    } catch (_) {
      // Overview metadata should never block unlock.
    }
  }

  Future<void> _activity(OmniBackgroundPhase? phase) async {
    if (!_vault._workerMode) return;
    try {
      await _vault._omniCall<void>('background.activity', {
        'phase': phase?.name,
      });
    } catch (_) {
      // Missing telemetry should never interrupt an authorized operation.
    }
  }

  Future<void> pauseJob(OmniJobKind kind) =>
      _vault._omniCall<void>('background.pauseKind', {'kind': kind.name});

  Future<void> resumeJobs(WalletApproval approval) async {
    _vault.protection!.consume(
      approval,
      WalletApprovalPurpose.configure,
      resumeScope,
    );
    await _vault._omniCall<void>('background.resumeJobs');
  }

  Future<bool> _paused(OmniJobKind kind) async {
    if (!available && !_vault._workerMode) return _vault.automationPaused();
    return await _vault._omniCall<bool>('background.isPaused', {
          'kind': kind.name,
        }) ??
        true;
  }

  Future<Set<String>> _managed() async {
    if (!available) return const {};
    final snapshot = await status();
    return {
      for (final row in (snapshot['grants'] as List? ?? const []))
        (row as Map)['id'] as String,
    };
  }

  Future<void> revoke(String id) async {
    if (available) {
      await _vault._omniCall<void>('background.revoke', {'id': id});
    }
  }

  Future<void> install() => _vault._omniCall<void>('background.install');

  Future<void> openSettings() => _vault._omniCall<void>('background.settings');

  Map<String, Object?> _projectDocument(
    OmniPoolProject project,
    String platform,
  ) {
    final copy = project.toJson();
    copy['platforms'] = project.platforms
        .where((row) => row.code == platform)
        .map((row) => row.toJson())
        .toList();
    copy['business_platforms'] = const [];
    return {
      'version': 1,
      'projects': [copy],
    };
  }

  Future<void> enablePresence(
    OmniPoolConnection connection,
    String platform, {
    required WalletApproval approval,
  }) async {
    final id = presenceId(connection, platform);
    _vault.protection!.consume(approval, WalletApprovalPurpose.configure, id);
    await _vault._omniCall<void>('background.put', {
      'id': id,
      'kind': OmniJobKind.presence.name,
      'service': connection.service,
      'platform': platform,
    });
    await install();
  }

  Future<void> enableRefill(
    OmniAddressPools pools,
    OmniPoolProject project,
    String platform, {
    required WalletApproval approval,
  }) async {
    final c = project.connection;
    final id = refillId(c, platform);
    _vault.protection!.consume(approval, WalletApprovalPurpose.configure, id);
    final maintenance = pools.maintenance;
    maintenance.stop();
    try {
      await maintenance._running;
    } catch (_) {}
    try {
      if (project.archived ||
          !project.platforms.any((p) => p.code == platform) ||
          !await pools.hasSeed(c, platform) ||
          !(await maintenance.settings(c, platform)).enabled) {
        throw const AddressPoolException('background_scope');
      }
      final progress = maintenance._progressKey(c, platform);
      final profile = await pools.s3Backups._profile(c);
      final stateKey = profile == null
          ? null
          : pools.s3Backups._stateKey(profile, maintenance._scope(c, platform));
      _vault.protection!.checkSession(approval);
      await _vault._omniCall<void>('background.put', {
        'id': id,
        'kind': 'refill',
        'service': c.service,
        'platform': platform,
        'project': jsonEncode(_projectDocument(project, platform)),
        'settings': [
          _connectionStoreKey(c),
          maintenance._key(c, platform),
          pools.s3Backups._profileStorage(c),
        ],
        'writable': [progress, '$progress.s3', ?stateKey],
      });
      await install();
    } finally {
      if (_vault.protection?.unlocked == true) maintenance.start();
    }
  }

  Future<void> enableSweep(
    FundController controller,
    AutomaticSweepRule rule, {
    required WalletApproval approval,
  }) async {
    final policy = rule.policy;
    final id = sweepId(policy.id);
    final protection = _vault.protection!;
    protection.consume(approval, WalletApprovalPurpose.configure, id);
    final automation = controller.automation;
    automation._handoff = true;
    try {
      await automation._runCompletion;
      if (controller.busy) throw const FundsException('busy');
      await _enableSweep(controller, rule, approval, id);
    } finally {
      automation._handoff = false;
    }
  }

  Future<void> _enableSweep(
    FundController controller,
    AutomaticSweepRule rule,
    WalletApproval approval,
    String id,
  ) async {
    final policy = rule.policy;
    final protection = _vault.protection!;
    final repository = controller.repository;
    controller.automation._validateRule(rule);
    if (controller.automation.ruleFor(policy.id)?.revision != rule.revision) {
      throw const FundsException('policy_changed');
    }
    final projects = await repository.pools.projects();
    final project = projects
        .where(
          (p) =>
              !p.archived &&
              p.id == policy.project &&
              p.platforms.any((p) => p.code == policy.platform),
        )
        .firstOrNull;
    if (project == null) throw const FundsException('binding_changed');
    final sponsors = <Map<String, Object?>>[];
    for (final key in {
      policy.feeAccount,
      policy.resourceAccount,
    }.where((s) => s.isNotEmpty)) {
      final account = repository.accounts[key];
      final source = account?.sources
          .where((s) => s.kind == 'wallet' && s.signable && !s.archived)
          .firstOrNull;
      if (account == null ||
          source == null ||
          account.binding.purpose != FundPurpose.fee &&
              account.binding.purpose != FundPurpose.resource) {
        throw const FundsException('invalid_sponsor');
      }
      final entry = source.reference['entry'] as String;
      sponsors.add({...source.toJson(), 'entry': entry});
    }
    protection.checkSession(approval);
    await _vault._omniCall<void>('background.put', {
      'id': id,
      'kind': 'sweep',
      'service': project.id,
      'platform': policy.platform,
      'rule': policy.id,
      'revision': rule.revision,
      'project': jsonEncode(_projectDocument(project, policy.platform)),
      'sponsors': sponsors,
      'settings': [
        if (policy.rental.isNotEmpty)
          'stone_wallet.funds.provider_key.${policy.rental}',
      ],
    });
    await install();
  }
}

class OmniBackgroundWorker {
  OmniBackgroundWorker()
    : _host = WalletVault(requirePassword: false, backgroundWorker: true);

  final WalletVault _host;
  final _next = <String, DateTime>{};
  final _refills = <String, (String, OmniAddressPools)>{};
  final _presenceRunning = <String>{};
  bool _listingPresence = false;

  /// Serial jobs plus the native process lock prevent two service instances
  /// sharing a signer or a rental order at the same time.
  Future<void> runForever() async {
    Timer? heartbeat;
    while (true) {
      try {
        if (heartbeat == null) {
          await _host.background._activity(null);
          await _report('worker', 'alive');
          unawaited(_pollPresence());
          heartbeat = Timer.periodic(const Duration(seconds: 5), (_) {
            unawaited(_report('worker', 'alive').catchError((Object _) {}));
            unawaited(_pollPresence());
          });
        }
        await _cycle();
      } catch (error) {
        // Keychain or the login session may not be ready yet after startup.
        assert(() {
          if (Platform.environment.containsKey('ASTERKEEL_TEST_DATABASE')) {
            stderr.writeln(
              'Synthetic worker startup: ${error.runtimeType} $error',
            );
          }
          return true;
        }());
      }
      await Future<void>.delayed(const Duration(seconds: 5));
    }
  }

  Future<void> _pollPresence() async {
    if (_listingPresence) return;
    _listingPresence = true;
    try {
      final ids =
          await _host._omniCall<List<Object?>>('background.presenceJobs') ??
          const [];
      for (final id in ids.cast<String>()) {
        if (_presenceRunning.add(id)) unawaited(_sendPresence(id));
      }
    } catch (_) {
      // Try again on the next heartbeat if storage is temporarily unavailable.
    } finally {
      _listingPresence = false;
    }
  }

  Future<void> _sendPresence(String id) async {
    try {
      final scope = await _host._omniCall<Map<Object?, Object?>>(
        'background.presence',
        {'id': id},
      );
      if (scope == null) return;
      final connection = OmniPoolConnection.fromJson(
        _poolObject(scope['connection']),
      );
      final key = scope['public_key'] as Uint8List;
      final client = OmniPoolClient(
        connection,
        deviceKey: _digest(_poolSPKI(key)),
        sign: (message) async => (await _host._omniCall<Uint8List>(
          'background.presenceSign',
          {'id': id, 'message': message},
        ))!,
        verify: (key, message, signature) async =>
            await _host._omniCall<bool>('background.presenceVerify', {
              'key': key,
              'message': message,
              'signature': signature,
            }) ==
            true,
      );
      try {
        await client.monitorPresence(scope['platform'] as String);
        await _report(id, 'heartbeat_sent');
      } finally {
        client.close();
      }
    } on AddressPoolException catch (error) {
      await _report(id, error.code).catchError((Object _) {});
    } catch (_) {
      // A grant can become ineligible while a heartbeat is in flight.
    } finally {
      _presenceRunning.remove(id);
    }
  }

  Future<void> _cycle() async {
    final jobs =
        await _host._omniCall<List<Object?>>('background.jobs') ?? const [];
    for (final job in jobs) {
      final row = Map<Object?, Object?>.from(job as Map);
      final id = row['id'] as String;
      if (_next[id]?.isAfter(DateTime.now()) == true) continue;
      _next[id] = DateTime.now().add(const Duration(seconds: 15));
      try {
        final selected = await _host._omniCall<Map<Object?, Object?>>(
          'background.select',
          {'id': id},
        );
        if (selected == null) continue;
        final grant = _OmniWorkerGrant(selected);
        final vault = WalletVault(
          requirePassword: false,
          backgroundWorker: true,
        ).._workerGrant = grant;
        final pools = grant.kind == 'refill'
            ? _refillPools(grant, vault)
            : OmniAddressPools(vault);
        final kind = OmniJobKind.values.byName(grant.kind);
        final paused = await vault.background._paused(kind);
        if (kind == OmniJobKind.refill) {
          if (paused) {
            await _report(id, 'paused');
            continue;
          }
          await vault._checkWorker();
          await pools.maintenance.checkNow();
          final project = (await pools.projects()).firstOrNull;
          final state = project == null
              ? 'binding_changed'
              : pools.maintenance
                    .status(project.connection, grant.platform)
                    .code;
          await _report(id, state);
        } else {
          await _sweep(vault, pools, grant, paused);
        }
      } on FundsException catch (error) {
        await _report(id, error.code);
      } on AddressPoolException catch (error) {
        await _report(id, error.code);
      } catch (_) {
        await _report(id, 'operation_failed');
      } finally {
        await _host.background._activity(null);
      }
    }
  }

  OmniAddressPools _refillPools(_OmniWorkerGrant grant, WalletVault vault) {
    final previous = _refills[grant.id];
    if (previous?.$1 == grant.generation) return previous!.$2;
    final pools = OmniAddressPools(vault);
    _refills[grant.id] = (grant.generation, pools);
    return pools;
  }

  Future<void> _sweep(
    WalletVault vault,
    OmniAddressPools pools,
    _OmniWorkerGrant grant,
    bool paused,
  ) async {
    final configured = await vault.loadNetworks();
    final rpc = <int, EvmNetworkService>{};
    final controller = FundController(
      repository: FundRepository(vault, pools),
      makeService: (id) => rpc.putIfAbsent(
        id,
        () => EvmNetworkService(
          network:
              configured.where((network) => network.id == id).firstOrNull ??
              fundNetwork(id),
        ),
      ),
    );
    try {
      await controller.initialize();
      await vault.background._activity(OmniBackgroundPhase.reconciling);
      await controller.reconcile();
      if (!paused) {
        await vault.background._activity(
          OmniBackgroundPhase.checkingCollection,
        );
        await controller.automation.run();
      }
      final state = controller.automation.statusFor(grant.rule);
      await _report(grant.id, paused ? 'paused' : state ?? 'ready');
      if (state == 'completed' || state == 'noSteps' || state == 'daily_cap') {
        _next[grant.id] = DateTime.now().add(const Duration(minutes: 5));
      }
    } finally {
      controller.dispose();
      for (final service in rpc.values) {
        await service.dispose();
      }
    }
  }

  Future<void> _report(String id, String status) =>
      _host._omniCall<void>('background.report', {'id': id, 'status': status});
}
