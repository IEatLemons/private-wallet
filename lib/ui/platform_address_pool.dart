part of '../main.dart';

class _OmniPoolPage extends StatefulWidget {
  const _OmniPoolPage({
    required this.pools,
    this.active = true,
    this.onFunds,
    this.onAddress,
    super.key,
  });
  final OmniAddressPools pools;
  final bool active;
  final void Function(String, String, int)? onFunds;
  final Future<void> Function(
    String project,
    String platform,
    EvmNetwork network,
    String address,
    List<String> metadata,
  )?
  onAddress;

  @override
  State<_OmniPoolPage> createState() => _OmniPoolPageState();
}

class _OmniPoolPageState extends State<_OmniPoolPage> {
  OmniAddressPools get pools => widget.pools;
  bool started = false;
  AppLocalizations get strings => AppLocalizations.of(context);
  List<OmniPoolProject> projects = [];
  String? projectId;
  OmniPoolProject? get project =>
      projects.where((p) => p.id == projectId).firstOrNull;
  OmniPoolConnection? get connection => project?.connection;
  OmniPoolDevice? device;
  final checking = <String>{};
  int selection = 0;
  bool authorized = false, showArchived = false;
  String projectQuery = '';
  Map<(String, String), OmniPoolInventorySummary> _directoryInventory = {};
  Map<String, OmniPoolConnectionReport> _backupReports = {};
  Set<String> _backupReportFailures = {};
  Set<String> _walletIds = {};
  Set<String> _localBatchIds = {};
  Map<(String, String), String> _inventoryFailures = {};
  int _inventoryRead = 0;
  bool _inventoryReadFailed = false;
  bool _refreshingInventory = false;
  Timer? _directoryReload;
  String? notice;
  ({String? id, OmniPoolUploadStage stage})? uploadStep;
  AddressPoolException? uploadFailure;
  List<Map<String, Object?>> batches = [];
  Map<String, Object?> snapshot = {};
  String? platform;
  String chain = '';
  String generationChain = 'bsc';
  String filter = '';
  String search = '';
  _OmniPlatformSection section = _OmniPlatformSection.overview;
  final _backupActionsAnchor = GlobalKey();
  bool showBatches = false;
  int batchPage = 0;
  int uploadPage = 0;
  _OmniBatchState batchFilter = _OmniBatchState.all;
  (Object?, String, String, String)? _addressFilterKey;
  List<Map> _filteredAddresses = [];
  final addressSearch = TextEditingController();
  int page = 0;
  bool hasSeed = false;
  ({int bsc, int tron})? nextDerivation;
  OmniPoolAutomaticSettings automaticBackup = const OmniPoolAutomaticSettings();
  OmniPoolS3PlatformStatus? s3Backup;
  bool busy = false;
  bool setup = false;
  String? error;
  final url = TextEditingController();
  final name = TextEditingController();
  final key = TextEditingController();
  final fingerprint = TextEditingController();
  final count = TextEditingController(text: '100');

  @override
  void initState() {
    super.initState();
    pools.maintenance.addListener(_onDirectoryHealthChanged);
    startWhenVisible();
  }

  @override
  void didUpdateWidget(covariant _OmniPoolPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pools != pools) {
      oldWidget.pools.maintenance.removeListener(_onDirectoryHealthChanged);
      pools.maintenance.addListener(_onDirectoryHealthChanged);
    }
    if (!oldWidget.active && started && widget.active && !setup) {
      unawaited(_refreshCachedProjects());
    }
    startWhenVisible();
  }

  void startWhenVisible() {
    if (!widget.active || started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(run(load));
    });
  }

  @override
  void dispose() {
    _directoryReload?.cancel();
    pools.maintenance.removeListener(_onDirectoryHealthChanged);
    for (final field in [name, url, key, fingerprint, count, addressSearch]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on AddressPoolException catch (failure) {
      if (mounted) {
        error = failure.code;
        if (platform != null && failure.code == 'access') authorized = false;
      }
    } catch (_) {
      if (mounted) error = 'unknown';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() async {
    final saved = await pools.projects();
    if (!mounted) return;
    projects = saved;
    unawaited(_loadDirectoryInventory());
    final identity = await pools.device();
    if (mounted) device = identity;
  }

  Iterable<(OmniPoolProject, OmniPoolPlatform)> get _activePlatforms sync* {
    for (final project in projects) {
      if (project.archived) continue;
      for (final platform in project.platforms) {
        yield (project, platform);
      }
    }
  }

  Future<void> _loadDirectoryInventory() async {
    final ticket = ++_inventoryRead;
    try {
      final data = await pools.inventoryOverview(projects);
      if (!mounted || ticket != _inventoryRead) return;
      setState(() {
        _directoryInventory = data;
        _inventoryReadFailed = false;
      });
    } catch (_) {
      if (mounted && ticket == _inventoryRead) {
        setState(() => _inventoryReadFailed = true);
      }
    }
    final reports = <String, OmniPoolConnectionReport>{};
    final failures = <String>{};
    for (final item in projects.where((p) => !p.archived)) {
      if (!mounted || ticket != _inventoryRead) return;
      try {
        reports[item.id] = await pools.maintenance.connectionReport(item);
      } catch (_) {
        failures.add(item.id);
      }
    }
    if (mounted && ticket == _inventoryRead) {
      setState(() {
        _backupReports = reports;
        _backupReportFailures = failures;
      });
    }
  }

  void _onDirectoryHealthChanged() {
    if (!widget.active || setup) return;
    _directoryReload?.cancel();
    _directoryReload = Timer(const Duration(milliseconds: 180), () {
      unawaited(_refreshCachedProjects());
    });
  }

  Future<void> _refreshCachedProjects() async {
    final ticket = selection;
    List<OmniPoolProject> next;
    try {
      next = await pools.projects();
    } catch (_) {
      if (mounted && projectId == null) {
        setState(() => _inventoryReadFailed = true);
      }
      return;
    }
    if (!mounted || !widget.active || setup || selection != ticket) return;
    setState(() {
      projects = next;
      if (projectId == null) return;
      final current = project;
      if (current == null ||
          current.archived ||
          !current.platforms.any((p) => p.code == platform)) {
        projectId = null;
        selectPlatform(null);
        error = 'access';
      } else if (!checking.contains(current.id)) {
        authorized = current.status == OmniPoolProjectStatus.connected;
      }
    });
    if (projectId == null) {
      await _loadDirectoryInventory();
    } else {
      try {
        await readLocal();
      } catch (failure) {
        if (mounted && selection == ticket) {
          setState(
            () => error = failure is AddressPoolException
                ? failure.code
                : 'storage',
          );
        }
      }
    }
  }

  Future<void> _refreshDirectoryInventory() async {
    final targets = _activePlatforms.toList();
    if (targets.isEmpty || _refreshingInventory) return;
    setState(() {
      _refreshingInventory = true;
      _inventoryFailures = {};
    });
    final failures = <(String, String), String>{};
    const concurrency = 3;
    for (var offset = 0; offset < targets.length; offset += concurrency) {
      if (!mounted) return;
      await Future.wait([
        for (final (item, target) in targets.skip(offset).take(concurrency))
          () async {
            try {
              await pools.refreshInventory(item.connection, target.code);
            } on AddressPoolException catch (failure) {
              failures[(item.id, target.code)] = failure.timedOut
                  ? 'timeout'
                  : failure.code;
            } catch (_) {
              failures[(item.id, target.code)] = 'unknown';
            }
          }(),
      ]);
    }
    if (!mounted) return;
    await _loadDirectoryInventory();
    if (!mounted) return;
    setState(() {
      _refreshingInventory = false;
      _inventoryFailures = failures;
    });
  }

  void updateProject(OmniPoolProject next) {
    final index = projects.indexWhere((p) => p.id == next.id);
    if (index < 0) {
      projects.add(next);
    } else {
      projects[index] = next;
    }
  }

  void selectPlatform(String? value) {
    selection++;
    authorized = false;
    platform = value;
    hasSeed = false;
    nextDerivation = null;
    automaticBackup = const OmniPoolAutomaticSettings();
    batches = [];
    uploadStep = null;
    uploadFailure = null;
    snapshot = {};
    search = '';
    addressSearch.clear();
    page = 0;
    batchPage = 0;
    uploadPage = 0;
    batchFilter = _OmniBatchState.all;
    _addressFilterKey = null;
    _filteredAddresses = [];
    section = _OmniPlatformSection.overview;
    showBatches = false;
    chain = '';
    filter = '';
    generationChain = 'bsc';
    count.text = '100';
  }

  bool back() {
    if (busy) return true;
    if (!setup && projectId == null) return false;
    setState(() {
      setup = false;
      projectId = null;
      selectPlatform(null);
      error = null;
      notice = null;
    });
    unawaited(_loadDirectoryInventory());
    return true;
  }

  void openPlatform(OmniPoolProject next, OmniPoolPlatform target) {
    setState(() {
      projectId = next.id;
      selectPlatform(target.code);
      error = null;
      notice = null;
    });
    unawaited(checkProject(next, openDetail: true));
  }

  Future<void> checkProject(
    OmniPoolProject next, {
    bool openDetail = false,
  }) async {
    final ticket = selection;
    if (openDetail) setState(() => authorized = false);
    setState(() => checking.add(next.id));
    try {
      if (openDetail) {
        await readLocal();
      }
      if (!mounted) return;
      final result = await pools.refreshProject(next);
      if (!mounted) return;
      setState(() => updateProject(result));
      unawaited(_loadDirectoryInventory());
      if (!openDetail || ticket != selection) return;
      if (result.status == OmniPoolProjectStatus.unavailable) {
        setState(() => error = result.failure ?? 'network');
        return;
      }
      if (!result.platforms.any((p) => p.code == platform)) {
        setState(() {
          projectId = null;
          selectPlatform(null);
          error = 'access';
        });
        return;
      }
      setState(() {
        authorized = true;
        error = null;
      });
    } on AddressPoolException catch (failure) {
      if (mounted && ticket == selection) setState(() => error = failure.code);
    } catch (_) {
      if (mounted && ticket == selection) setState(() => error = 'unknown');
    } finally {
      if (mounted) setState(() => checking.remove(next.id));
    }
  }

  Future<void> sync(OmniPoolConnection c, String p) async {
    await pools.sync(c, p);
    await readLocal();
    if (!mounted) return;
    page = 0;
    _reportOperation(strings.omniDashboardSyncComplete);
  }

  void _reportOperation(String message) {
    notice = message;
    uploadStep = null;
    uploadFailure = null;
  }

  Future<void> checkPendingUploads(OmniPoolConnection c, String p) =>
      run(() async {
        final result = await pools.checkPendingUploads(c, p);
        await readLocal();
        if (!mounted) return;
        _reportOperation(
          strings.omniPoolUploadCheckResult(
            result.confirmed,
            result.ready,
            result.needsBackup,
          ),
        );
      });

  Future<void> uploadPending(
    OmniPoolConnection connection,
    String platform,
    List<String> ids,
  ) => run(() async {
    var uploaded = 0;
    uploadStep = null;
    uploadFailure = null;
    notice = strings.omniPoolUploadProgress(uploaded, ids.length);
    try {
      for (final id in ids) {
        await pools.upload(
          connection,
          platform,
          id,
          onStage: (stage) => showUploadStep(id, stage),
        );
        uploaded++;
        if (mounted) {
          setState(() {
            notice = strings.omniPoolUploadProgress(uploaded, ids.length);
          });
        }
      }
      showUploadStep(null, OmniPoolUploadStage.inventory);
      await pools.sync(connection, platform);
      page = 0;
      uploadStep = null;
    } on AddressPoolException catch (failure) {
      if (mounted) {
        uploadFailure = failure;
        if (failure.code == 'access') authorized = false;
      }
    } catch (_) {
      if (mounted) uploadFailure = const AddressPoolException('unknown');
    } finally {
      if (mounted) {
        notice = strings.omniPoolUploadResult(uploaded, ids.length);
        await readLocal();
      }
    }
  });

  void showUploadStep(String? id, OmniPoolUploadStage stage) {
    if (mounted) setState(() => uploadStep = (id: id, stage: stage));
  }

  Widget uploadStatus() {
    final step = uploadStep!;
    final failure = uploadFailure;
    final batch = batches.where((row) => row['id'] == step.id).firstOrNull;
    final stage = _omniUploadStageName(strings, step.stage);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure == null ? stage : strings.omniPoolStepFailed(stage),
            style: failure == null
                ? null
                : TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          if (batch != null) Text(batchLabel(batch)),
          if (failure != null) ...[
            Text(
              failure.timedOut
                  ? strings.omniPoolRequestTimeout
                  : errorText(failure.code),
            ),
            if (step.stage == OmniPoolUploadStage.confirmAfterDisconnect &&
                failure.uploadReceiptUncertain)
              Text(strings.omniPoolReceiptUnconfirmed),
            if (failure.httpStatus case final status?) Text('HTTP $status'),
            if (failure.requestId case final id?)
              SelectableText(strings.omniPoolRequestId(id)),
          ],
        ],
      ),
    );
  }

  Future<void> readLocal() async {
    final c = connection, p = platform;
    final ticket = selection;
    if (c == null || p == null) {
      batches = [];
      snapshot = {};
      hasSeed = false;
      nextDerivation = null;
      automaticBackup = const OmniPoolAutomaticSettings();
      s3Backup = null;
      return;
    }
    final exists = await pools.hasSeed(c, p);
    final list = await pools.batches(c, p);
    final data = await pools.snapshot(c, p);
    final batchIds = list.map((b) => b['id'] as String).toSet();
    final unknown = (data['addresses'] as List? ?? []).whereType<Map>().any(
      (a) => a['wallet_id'] is String && !batchIds.contains(a['batch_id']),
    );
    final walletIds = exists && unknown
        ? (await pools.seedSummaries(c, p)).map((seed) => seed.id).toSet()
        : <String>{};
    final progress = exists ? await pools.derivationProgress(c, p) : null;
    final backup = await pools.maintenance.settings(c, p);
    final destination = await pools.s3Backups.status(c, p);
    if (!mounted || ticket != selection) return;
    setState(() {
      hasSeed = exists;
      nextDerivation = progress;
      _walletIds = walletIds;
      _localBatchIds = batchIds;
      batches = list;
      snapshot = data;
      automaticBackup = backup;
      s3Backup = destination;
    });
  }

  void addConnection() {
    name.clear();
    url.clear();
    key.clear();
    fingerprint.clear();
    setState(() {
      setup = true;
      error = null;
      notice = null;
    });
  }

  Future<void> saveConnection() => run(() async {
    final id = device?.id;
    if (id == null) return;
    final next = OmniPoolConnection(url.text, id, key.text, fingerprint.text);
    final found = projects.any((p) => p.id == next.service);
    final saved = await pools.addProject(name.text, next);
    if (!mounted) return;
    updateProject(saved);
    unawaited(_loadDirectoryInventory());
    setup = false;
    showArchived = saved.archived;
    projectQuery = found ? saved.name : '';
    notice = saved.archived
        ? strings.omniProjectExistsArchived
        : found
        ? strings.omniProjectExists
        : null;
    if (!found && !saved.archived) {
      if (saved.platforms.isEmpty && saved.businessPlatforms.isNotEmpty) {
        await _manageDevice(saved);
      } else {
        await _manageConnection(saved);
      }
    }
  });

  Future<void> configure(OmniPoolProject next, {bool? archived}) =>
      run(() async {
        String? label;
        if (archived == null) {
          label = await showWalletPanel<String>(
            context: context,
            width: 440,
            builder: (_) => WalletNamePanel(
              theme: Theme.of(context).brightness == Brightness.dark
                  ? WalletTheme.dark
                  : WalletTheme.light,
              title: strings.omniProjectRename,
              initialName: next.name,
            ),
          );
          if (!mounted || label == null) return;
        }
        final updated = await pools.configureProject(
          next.id,
          name: label,
          archived: archived,
        );
        if (!mounted) return;
        updateProject(updated);
        unawaited(_loadDirectoryInventory());
        notice = archived == true
            ? strings.omniProjectArchived
            : archived == false
            ? strings.omniProjectRestored
            : null;
      });

  Future<void> removeScope(
    OmniPoolProject item, {
    String? platform,
    String? platformName,
  }) => run(() async {
    final plan = await pools.prepareRemoval(item, platform: platform);
    if (!mounted) return;
    final label = platformName == null
        ? item.name
        : '${item.name} / $platformName';
    var keepAssets = plan.seedCount > 0;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              platform == null
                  ? strings.omniRemoveEnvironment
                  : strings.omniRemovePlatform,
            ),
            scrollable: true,
            content: SizedBox(
              width: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(strings.omniRemoveLocalOnly),
                  if (platform == null)
                    Text(strings.omniRemovePlatformCount(plan.platformCount)),
                  if (plan.seedCount > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      strings.omniRemoveAssetCount(
                        plan.addressCount,
                        plan.seedCount,
                      ),
                    ),
                    SwitchListTile(
                      key: const ValueKey('omni-remove-keep-assets'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(strings.omniRemoveKeepAssets),
                      subtitle: Text(strings.omniRemoveKeepAssetsHint),
                      value: keepAssets,
                      onChanged: (value) =>
                          setDialogState(() => keepAssets = value),
                    ),
                    if (!keepAssets)
                      Text(
                        strings.omniRemoveNoBackupWarning,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(strings.manageCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  keepAssets
                      ? strings.omniRemoveWithBackup
                      : plan.seedCount == 0
                      ? strings.omniRemoveConfirm
                      : strings.omniRemoveWithoutBackup,
                ),
              ),
            ],
          );
        },
      ),
    );
    if (accepted != true || !mounted) return;

    Directory? destination;
    String? passphrase;
    if (keepAssets) {
      final path = Platform.isAndroid
          ? await pools.maintenance.defaultDirectory(item.connection)
          : await FilePicker.platform.getDirectoryPath(
              dialogTitle: strings.omniRemoveBackupDestination,
            );
      if (path == null || !mounted) return;
      destination = Directory(path);
      passphrase = await showDialog<String>(
        context: context,
        builder: (_) => _OmniPoolSecretDialog(
          restore: false,
          title: strings.omniRemoveKeepAssets,
        ),
      );
      if (passphrase == null || !mounted) return;
    }

    final protection = pools.walletProtection;
    final approval = protection == null
        ? null
        : await _reviewWalletOperation(
            context,
            protection,
            WalletApprovalPurpose.configure,
            plan.approvalIntent(keepAssets: keepAssets),
          );
    if (!mounted || protection != null && approval == null) return;
    final saved = await pools.remove(
      plan,
      keepAssets: keepAssets,
      approval: approval,
      backupDirectory: destination,
      passphrase: passphrase,
    );
    if (!mounted) return;
    projects = await pools.projects();
    if (!mounted) return;
    if (projectId == item.id &&
        (platform == null || platform == this.platform)) {
      projectId = null;
      selectPlatform(null);
    }
    unawaited(_loadDirectoryInventory());
    notice = saved == null
        ? strings.omniRemoveComplete
        : strings.omniRemoveBackupComplete(saved.path);
  });

  Future<void> recoverRemovedPlatform(OmniPoolProject item) => run(() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(strings.omniRemoveRecoverPlatform),
        children: [
          for (final code in item.removedPlatforms)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, code),
              child: Text(code),
            ),
        ],
      ),
    );
    if (code == null || !mounted) return;
    final restore = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(code),
        content: Text(strings.omniRemoveRecoverHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.omniRemoveReaddPlatform),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.omniPoolRestore),
          ),
        ],
      ),
    );
    if (restore == null || !mounted) return;
    File? backup;
    String? password;
    if (restore) {
      final result = await pools.backgroundVault.withOmniFilePicker(
        () => FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['akpool'],
        ),
      );
      final path = result?.files.single.path;
      if (path == null || !mounted) return;
      backup = File(path);
      password = await showDialog<String>(
        context: context,
        builder: (_) => const _OmniPoolSecretDialog(restore: true),
      );
      if (password == null || !mounted) return;
    }
    final updated = await pools.recoverRemovedPlatform(
      item,
      code,
      file: backup,
      passphrase: password,
    );
    if (!mounted) return;
    updateProject(updated);
    unawaited(_loadDirectoryInventory());
    if (restore) _reportOperation(strings.omniPoolBackupRestored);
  });

  Widget _platformRemovalMenu(
    OmniPoolProject item,
    String code,
    String label,
  ) => PopupMenuButton<String>(
    key: ValueKey(('omni-platform-menu', item.id, code)),
    enabled: !busy,
    onSelected: (_) =>
        unawaited(removeScope(item, platform: code, platformName: label)),
    itemBuilder: (_) => [
      PopupMenuItem(value: 'delete', child: Text(strings.omniRemovePlatform)),
    ],
  );

  Future<void> initialize({required bool create}) => run(() async {
    final c = connection!, p = platform!;
    final mnemonic = create ? pools.newMnemonic() : null;
    final confirmed = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OmniPoolSecretDialog(mnemonic: mnemonic),
    );
    if (confirmed == null || !mounted) return;
    await pools.initialize(c, p, confirmed);
    await readLocal();
  });

  Future<void> exportPlatformMnemonic() async {
    final current = project!, p = platform!;
    final ticket = selection;
    List<OmniPoolSeedSummary> seeds = [];
    await run(() async {
      seeds = await pools.seedSummaries(current.connection, p);
      if (seeds.isEmpty) throw const AddressPoolException('seed_export');
    });
    if (!mounted || !widget.active || ticket != selection || seeds.isEmpty) {
      return;
    }
    final platformName = current.platforms
        .where((item) => item.code == p)
        .firstOrNull
        ?.name;
    final authenticationReason = strings.omniPoolExportAuthReason;
    await showDialog<void>(
      context: context,
      builder: (dialog) => _OmniPoolExportDialog(
        platformLabel: '${current.name} / ${platformName ?? p}',
        seeds: seeds,
        loadMnemonic: (id) async {
          final protection = pools.walletProtection;
          final approval = protection == null
              ? null
              : await _reviewWalletOperation(
                  dialog,
                  protection,
                  WalletApprovalPurpose.export,
                  jsonEncode([current.connection.service, p, id]),
                );
          if (!dialog.mounted || protection != null && approval == null) {
            throw const AddressPoolException('seed_auth_cancelled');
          }
          return pools.exportMnemonic(
            current.connection,
            p,
            id,
            authenticationReason: authenticationReason,
            authorization: approval,
          );
        },
      ),
    );
  }

  Future<void> backup({required bool restore}) => run(() async {
    final c = connection!, p = platform!;
    String? sourcePath;
    if (restore) {
      final result = await pools.backgroundVault.withOmniFilePicker(
        () => FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['akpool'],
        ),
      );
      sourcePath = result?.files.single.path;
      if (sourcePath == null || !mounted) return;
    }
    final passphrase = await showDialog<String>(
      context: context,
      builder: (_) => _OmniPoolSecretDialog(restore: restore),
    );
    if (passphrase == null || !mounted) return;
    if (sourcePath != null) {
      await pools.restore(c, p, File(sourcePath), passphrase);
      if (mounted) _reportOperation(strings.omniPoolBackupRestored);
    } else {
      final fileName =
          'asterkeel-address-pool-${DateTime.now().millisecondsSinceEpoch}.akpool';
      if (Platform.isAndroid) {
        final saved = await pools.exportAndroidBackup(c, p, passphrase, (
          bytes,
        ) async {
          if (!mounted) return false;
          return await pools.backgroundVault.withOmniFilePicker(
                () => FilePicker.platform.saveFile(
                  fileName: fileName,
                  type: FileType.custom,
                  allowedExtensions: const ['akpool'],
                  bytes: bytes,
                ),
              ) !=
              null;
        });
        if (!saved) return;
      } else {
        final path = await FilePicker.platform.saveFile(
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: const ['akpool'],
        );
        if (path == null || !mounted) return;
        await pools.backup(c, p, File(path), passphrase);
      }
      if (mounted) _reportOperation(strings.omniPoolBackupVerified);
    }
    await readLocal();
  });

  String errorText(String code) =>
      _omniRequestErrorText(strings, code) ??
      switch (code) {
        'access' => strings.omniPoolAccessError,
        'connection' => strings.omniPoolConnectionError,
        'backup_required' => strings.omniPoolNeedsBackup,
        'backup' || 'passphrase' => strings.omniPoolBackupError,
        'backup_directory' => strings.omniAutoDirectoryUnavailable,
        'seed_export' => strings.omniPoolExportError,
        'network' => strings.omniPoolNetworkError,
        'timeout' => strings.omniPoolRequestTimeout,
        'binding' ||
        'signature' ||
        'response' => strings.omniPoolVerificationError,
        'range' || 'input' => strings.omniPoolInputError,
        'project_name' => strings.omniProjectNameError,
        'removal_changed' => strings.omniRemoveChanged,
        'removal_jobs' => strings.omniRemoveJobs,
        'removal_busy' => strings.omniRemoveBusy,
        _ => strings.omniPoolError,
      };

  Widget connectionForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(strings.omniPoolSetupHelp),
      if (device case final identity?) ...[
        const SizedBox(height: 12),
        SelectableText('${strings.omniPoolDevice}: ${identity.id}'),
        SelectableText(
          '${strings.omniPoolFingerprint}: ${identity.fingerprint}',
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => Clipboard.setData(
                    ClipboardData(text: identity.publicKey),
                  ),
            icon: const Icon(Icons.copy_outlined),
            label: Text(strings.omniPoolCopyPublicKey),
          ),
        ),
      ],
      const SizedBox(height: 16),
      TextField(
        enabled: !busy,
        controller: name,
        maxLength: 64,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: strings.omniProjectName),
      ),
      const SizedBox(height: 12),
      TextField(
        enabled: !busy,
        controller: url,
        decoration: const InputDecoration(labelText: 'HTTPS URL'),
      ),
      const SizedBox(height: 12),
      TextField(
        enabled: !busy,
        controller: key,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(labelText: strings.omniPoolServerKey),
      ),
      const SizedBox(height: 12),
      TextField(
        enabled: !busy,
        controller: fingerprint,
        decoration: InputDecoration(labelText: strings.omniPoolFingerprint),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: busy ? null : saveConnection,
            child: Text(strings.omniPoolConnect),
          ),
          TextButton(
            onPressed: busy ? null : back,
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        ],
      ),
    ],
  );

  String? dateLabel(Object? value) {
    final date = switch (value) {
      final DateTime date => date,
      final String text => DateTime.tryParse(text),
      _ => null,
    };
    return date == null
        ? null
        : DateFormat.yMd(
            Localizations.localeOf(context).toLanguageTag(),
          ).add_Hm().format(date.toLocal());
  }

  Widget _projectStatus(OmniPoolProject item) {
    final palette = _omniDashboardTheme(context);
    final checkingNow =
        checking.contains(item.id) || pools.isCheckingProject(item.id);
    final (label, color) = switch (item.status) {
      _ when checkingNow => (strings.omniProjectConnecting, palette.warning),
      OmniPoolProjectStatus.connected => (
        strings.omniProjectConnected,
        palette.success,
      ),
      OmniPoolProjectStatus.pending => (
        strings.omniProjectPending,
        palette.warning,
      ),
      OmniPoolProjectStatus.unavailable => (
        strings.omniProjectUnavailable,
        palette.danger,
      ),
      OmniPoolProjectStatus.unchecked => (
        strings.omniProjectUnchecked,
        palette.muted,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(Icons.circle, size: 10, color: color),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _lowInventory(OmniPoolInventorySummary? summary) =>
      summary?.chains.values.any((row) => row.available < row.threshold) ??
      false;

  Widget _directoryDashboard() {
    final theme = _omniDashboardTheme(context);
    final targets = _activePlatforms.toList();
    final summaries = [
      for (final (item, target) in targets)
        _directoryInventory[(item.id, target.code)],
    ];
    final missing = summaries
        .where((summary) => summary == null || summary.chains.length < 2)
        .length;
    final low = summaries.where(_lowInventory).length;

    Widget stock(String chain, Color accent, IconData icon) {
      final known = [for (final summary in summaries) ?summary?.chains[chain]];
      final available = known.isEmpty
          ? null
          : known.fold<int>(0, (sum, row) => sum + row.available);
      final allocated = known.isEmpty
          ? null
          : known.fold<int>(0, (sum, row) => sum + row.allocated);
      return _OmniDashboardMetric(
        key: ValueKey(('omni-directory-stock', chain)),
        title: chain.toUpperCase(),
        value: _dashboardCount(available),
        label: strings.omniPoolAvailable,
        secondary: [
          Text('${strings.omniPoolAllocated} ${_dashboardCount(allocated)}'),
          Text(
            '${known.length}/${targets.length} ${strings.omniDirectoryCovered}',
          ),
        ],
        icon: icon,
        accent: accent,
      );
    }

    final cards = [
      _OmniDashboardMetric(
        title: strings.omniDirectoryScope,
        value: _dashboardCount(targets.length),
        label: strings.omniDirectoryPlatforms,
        secondary: [
          Text(
            '${strings.omniDirectoryConnections} ${_dashboardCount(projects.where((item) => !item.archived).length)}',
          ),
        ],
        icon: Icons.dns_outlined,
        accent: theme.primary,
      ),
      stock(
        'bsc',
        theme.isDark ? theme.warning : const Color(0xFFA46708),
        Icons.grid_view_rounded,
      ),
      stock(
        'tron',
        theme.isDark ? theme.danger : const Color(0xFFB44055),
        Icons.hub_outlined,
      ),
      _OmniDashboardMetric(
        title: strings.omniDashboardLowStock,
        value: _dashboardCount(
          summaries.every((s) => s == null || s.chains.isEmpty) ? null : low,
        ),
        label: strings.omniDirectoryPlatforms,
        secondary: [
          Text('${strings.omniDirectoryNotSynced} ${_dashboardCount(missing)}'),
        ],
        icon: Icons.warning_amber_rounded,
        accent: low > 0 ? theme.danger : theme.muted,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              strings.omniDirectoryInventoryTitle,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            OutlinedButton.icon(
              key: const ValueKey('omni-refresh-inventory'),
              onPressed: busy || _refreshingInventory || targets.isEmpty
                  ? null
                  : _refreshDirectoryInventory,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(
                _refreshingInventory
                    ? strings.msgSyncing
                    : strings.omniDirectoryRefresh,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 10.0;
            final columns = constraints.maxWidth >= 740
                ? 4
                : constraints.maxWidth >= 345
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - (columns - 1) * spacing) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in cards) SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        if (_inventoryReadFailed || _inventoryFailures.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            _inventoryReadFailed
                ? strings.omniDirectoryCacheFailed
                : strings.omniDirectoryRefreshFailed,
            style: TextStyle(color: theme.danger),
          ),
        ],
      ],
    );
  }

  Widget _directoryPlatformTile(OmniPoolProject item, OmniPoolPlatform target) {
    final theme = _omniDashboardTheme(context);
    final id = (item.id, target.code);
    final summary = _directoryInventory[id];
    final checked = dateLabel(summary?.checkedAt);
    final low = _lowInventory(summary);
    final stats = [
      for (final chain in ['bsc', 'tron'])
        Text(
          '${chain.toUpperCase()}  ${_dashboardCount(summary?.chains[chain]?.available)}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: switch (summary?.chains[chain]) {
              final row? when row.available < row.threshold => theme.danger,
              _ => theme.text,
            },
          ),
        ),
    ];
    return ListTile(
      key: ValueKey(('omni-platform-entry', item.id, target.code)),
      leading: const Icon(Icons.inventory_2_outlined),
      title: item.archived
          ? Text(target.name)
          : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 500 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.25) {
                  return Row(
                    children: [
                      Expanded(child: Text(target.name)),
                      for (final stat in stats)
                        SizedBox(
                          width: 112,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: stat,
                          ),
                        ),
                    ],
                  );
                }
                return Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [Text(target.name), ...stats],
                );
              },
            ),
      subtitle: Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (target.name != target.code) Text(target.code),
          if (!item.archived) ...[
            Text(
              checked == null
                  ? strings.omniDashboardNotSynced
                  : strings.omniProjectInventoryTime(checked),
            ),
            if (low)
              _OmniDashboardBadge(strings.omniDashboardLowStock, theme.danger),
            if (_inventoryFailures[id] case final code?)
              Tooltip(
                message: errorText(code),
                child: _OmniDashboardBadge(
                  strings.omniDirectoryPlatformFailed,
                  theme.danger,
                ),
              ),
          ],
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _platformRemovalMenu(item, target.code, target.name),
          if (!item.archived) const Icon(Icons.chevron_right),
        ],
      ),
      onTap: busy || item.archived ? null : () => openPlatform(item, target),
    );
  }

  Widget projectList() {
    final theme = Theme.of(context);
    final visible = projects.where((p) => p.archived == showArchived);
    final query = projectQuery.trim().toLowerCase();
    bool matches(String value) => value.toLowerCase().contains(query);
    final groups =
        [
          for (final item in visible)
            (
              item,
              matches(item.name) || matches(item.connection.origin.origin)
                  ? item.platforms
                  : item.platforms
                        .where((p) => matches(p.code) || matches(p.name))
                        .toList(),
            ),
        ].where(
          (group) =>
              matches(group.$1.name) ||
              matches(group.$1.connection.origin.origin) ||
              group.$2.isNotEmpty ||
              group.$1.businessPlatforms.any(
                (p) => matches(p.code) || matches(p.name),
              ),
        );

    final actions = Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          key: const ValueKey('omni-add-project'),
          onPressed: busy || device == null ? null : addConnection,
          icon: const Icon(Icons.add),
          label: Text(strings.omniProjectAdd),
        ),
        if (projects.any((p) => p.archived))
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    showArchived = !showArchived;
                    notice = null;
                  }),
            child: Text(
              showArchived
                  ? strings.omniProjectActive
                  : strings.omniProjectArchiveList,
            ),
          ),
        if (device == null && !busy)
          OutlinedButton(
            onPressed: () => run(load),
            child: Text(strings.omniPoolRetry),
          ),
      ],
    );
    final search = TextFormField(
      key: ValueKey(('omni-project-search', showArchived)),
      initialValue: projectQuery,
      onChanged: (value) => setState(() => projectQuery = value),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: strings.omniProjectSearch,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!showArchived && projects.isNotEmpty) ...[
          _directoryDashboard(),
          const SizedBox(height: 18),
        ],
        if (projects.isEmpty)
          actions
        else
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 680 &&
                  MediaQuery.textScalerOf(context).scale(1) <= 1.25) {
                return Row(
                  children: [
                    Expanded(child: search),
                    const SizedBox(width: 12),
                    actions,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [actions, const SizedBox(height: 10), search],
              );
            },
          ),
        const SizedBox(height: 16),
        if (groups.isEmpty && !busy)
          Text(
            projects.isEmpty
                ? strings.omniProjectEmpty
                : strings.omniProjectNoResults,
          ),
        for (final (item, platforms) in groups)
          Card.outlined(
            key: ValueKey(('omni-project', item.id)),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(item.name),
                      ListenableBuilder(
                        listenable: pools,
                        builder: (context, _) => _projectStatus(item),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    [
                      item.connection.origin.origin,
                      if (item.status == OmniPoolProjectStatus.unavailable)
                        ?_omniRequestErrorText(strings, item.failure),
                      if (dateLabel(item.checkedAt) case final time?)
                        strings.omniProjectCheckTime(time),
                      if (item.status == OmniPoolProjectStatus.unavailable)
                        if (dateLabel(item.verifiedAt) case final time?)
                          strings.omniProjectCacheTime(time),
                    ].join(' · '),
                  ),
                  trailing: PopupMenuButton<String>(
                    key: ValueKey(('omni-project-menu', item.id)),
                    enabled: !busy,
                    onSelected: (action) {
                      switch (action) {
                        case 'refresh':
                          unawaited(checkProject(item));
                        case 'rename':
                          unawaited(configure(item));
                        case 'archive':
                          unawaited(configure(item, archived: true));
                        case 'restore':
                          unawaited(configure(item, archived: false));
                        case 'recover':
                          unawaited(recoverRemovedPlatform(item));
                        case 'delete':
                          unawaited(removeScope(item));
                      }
                    },
                    itemBuilder: (_) => [
                      if (!item.archived && !checking.contains(item.id))
                        PopupMenuItem(
                          value: 'refresh',
                          child: Text(strings.omniPoolRefreshPlatforms),
                        ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(strings.omniProjectRename),
                      ),
                      PopupMenuItem(
                        value: item.archived ? 'restore' : 'archive',
                        child: Text(
                          item.archived
                              ? strings.omniProjectRestore
                              : strings.omniProjectArchive,
                        ),
                      ),
                      if (item.removedPlatforms.isNotEmpty)
                        PopupMenuItem(
                          value: 'recover',
                          child: Text(strings.omniRemoveRecoverPlatform),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(strings.omniRemoveEnvironment),
                      ),
                    ],
                  ),
                ),
                if (!item.archived)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      0,
                      16,
                      10,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            key: ValueKey(('omni-connection-manage', item.id)),
                            onPressed: busy
                                ? null
                                : () => _manageConnection(item),
                            icon: const Icon(Icons.tune, size: 17),
                            label: Text(strings.omniConnectionManagement),
                          ),
                          if (item.supportsDeviceManagement == true)
                            OutlinedButton.icon(
                              onPressed: busy
                                  ? null
                                  : () => _manageDevice(item),
                              icon: const Icon(
                                Icons.business_outlined,
                                size: 17,
                              ),
                              label: Text(strings.omniDeviceBusiness),
                            ),
                          if (_backupReports[item.id] case final report?) ...[
                            Text(
                              '${strings.omniConnectionVerified} ${report.verified} · ${strings.omniConnectionPending} ${report.pending}',
                            ),
                            if (report.issues.isNotEmpty ||
                                report.directoryIssues.isNotEmpty)
                              Text(
                                [
                                  ...report.directoryIssues.values.toSet().map(
                                    errorText,
                                  ),
                                  ...report.issues.keys,
                                ].join(' · '),
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                          ],
                          if (_backupReportFailures.contains(item.id))
                            Text(
                              errorText('storage'),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (item.platforms.isEmpty &&
                    item.businessPlatforms.isEmpty &&
                    !item.archived)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (item.status == OmniPoolProjectStatus.pending)
                          Text(
                            strings.omniPoolNoPlatforms,
                            style: theme.textTheme.bodySmall,
                          ),
                        TextButton.icon(
                          onPressed: busy || checking.contains(item.id)
                              ? null
                              : () => checkProject(item),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(strings.omniPoolRefreshPlatforms),
                        ),
                      ],
                    ),
                  ),
                for (final target in platforms) ...[
                  const Divider(height: 1),
                  _directoryPlatformTile(item, target),
                ],
                for (final grant in item.businessPlatforms)
                  if (!grant.has(OmniDevicePermission.addressPool) &&
                      (matches(item.name) ||
                          matches(item.connection.origin.origin) ||
                          matches(grant.code) ||
                          matches(grant.name))) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.business_outlined),
                      title: Text(grant.name),
                      subtitle: Text(
                        '${grant.code} · ${strings.omniDeviceBusiness}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _platformRemovalMenu(item, grant.code, grant.name),
                          if (!item.archived) const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: busy || item.archived
                          ? null
                          : () => _manageDevice(item, grant.code),
                    ),
                  ],
              ],
            ),
          ),
      ],
    );
  }

  void _openBackupActions() {
    final ticket = selection;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => section = _OmniPlatformSection.operations);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          selection != ticket ||
          section != _OmniPlatformSection.operations) {
        return;
      }
      if (_backupActionsAnchor.currentContext case final target?) {
        unawaited(Scrollable.ensureVisible(target));
      }
    });
  }

  Widget _platformSectionSelector(double gutter) {
    final theme = _omniDashboardTheme(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, 2, gutter, 12),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              SegmentedButton<_OmniPlatformSection>(
                key: const ValueKey('omni-platform-sections'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _OmniPlatformSection.overview,
                    icon: const Icon(Icons.dashboard_outlined, size: 18),
                    label: Text(strings.omniDashboardViewTab),
                  ),
                  ButtonSegment(
                    value: _OmniPlatformSection.operations,
                    icon: const Icon(Icons.build_outlined, size: 18),
                    label: Text(strings.omniDashboardOperationsTab),
                  ),
                ],
                selected: {section},
                onSelectionChanged: (value) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => section = value.single);
                },
              ),
              if (section == _OmniPlatformSection.operations &&
                  _operationsToolbarInHeader)
                _operationsToolbar(),
            ],
          ),
        ),
        Divider(
          height: 1,
          indent: gutter,
          endIndent: gutter,
          color: theme.border,
        ),
      ],
    );
  }

  Widget platformView(OmniPoolConnection c, String p, double gutter) {
    final pending = [
      for (final item in batches)
        if (_batchState(item) == _OmniBatchState.ready) item,
    ];
    final needsBackup = batches
        .where((item) => _batchState(item) == _OmniBatchState.needsBackup)
        .length;
    final views = [
      _platformOverview(c, p, pending.length, needsBackup),
      _platformOperations(c, p, pending),
    ];
    return IndexedStack(
      key: ValueKey(('omni-platform', selection)),
      index: section.index,
      sizing: StackFit.expand,
      children: [
        for (final (index, view) in views.indexed)
          ExcludeFocus(
            excluding: section.index != index,
            child: TickerMode(
              enabled: section.index == index,
              child: ListView(
                primary: false,
                padding: EdgeInsets.fromLTRB(gutter, 12, gutter, gutter),
                children: [
                  if (error case final failure?) _platformError(failure),
                  view,
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _platformError(String failure) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      errorText(failure),
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _platformOverview(
    OmniPoolConnection c,
    String p,
    int pending,
    int needsBackup,
  ) {
    final theme = _omniDashboardTheme(context);
    final stored = OmniPoolInventorySummary.fromRows(
      snapshot['inventory'],
      snapshot['inventory_checked_at'] ??
          snapshot['health_checked_at'] ??
          snapshot['synced_at'],
    );
    final overview = _directoryInventory[(c.service, p)];
    final overviewTime = overview?.checkedAt;
    final storedTime = stored.checkedAt;
    final inventory =
        overview != null &&
            overviewTime != null &&
            (storedTime == null || overviewTime.isAfter(storedTime))
        ? overview
        : stored;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _platformOverviewToolbar(c, p, inventory.checkedAt),
        const SizedBox(height: 14),
        _overview(inventory.chains, pending, needsBackup),
        const SizedBox(height: 12),
        WalletCard(
          theme: theme,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SegmentedButton<bool>(
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.table_rows_outlined, size: 16),
                        label: Text(strings.omniPoolAddresses),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.layers_outlined, size: 16),
                        label: Text(strings.omniPoolBatches),
                      ),
                    ],
                    selected: {showBatches},
                    onSelectionChanged: (value) =>
                        setState(() => showBatches = value.single),
                  ),
                ),
              ),
              if (showBatches) _batchDirectory(c, p) else _addressDirectory(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _platformOverviewToolbar(
    OmniPoolConnection c,
    String p,
    DateTime? checkedAt,
  ) {
    final theme = _omniDashboardTheme(context);
    final text = Theme.of(context).textTheme;
    final synced = dateLabel(checkedAt);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              c.origin.origin,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (checking.contains(projectId))
              _OmniDashboardBadge(strings.msgSyncing, theme.primary)
            else if (authorized)
              _OmniDashboardBadge(
                strings.omniDashboardAuthorized,
                _inventoryGreen(theme),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          synced == null
              ? strings.omniDashboardNotSynced
              : strings.omniProjectInventoryTime(synced),
          style: text.bodySmall,
        ),
        if (automaticBackup.enabled)
          if (s3Backup case final backup?)
            Text(_omniS3StatusLabel(strings, backup), style: text.bodySmall),
        ListenableBuilder(
          listenable: pools.maintenance,
          builder: (context, _) {
            final health = pools.maintenance.status(c, p);
            final checkedAt = health.checkedAt;
            if (checkedAt == null) return const SizedBox.shrink();
            final status = _omniMaintenanceLabel(
              strings,
              health.code,
              errorCode: health.errorCode,
            );
            final when = DateFormat.yMd(
              strings.localeName,
            ).add_Hm().format(checkedAt.toLocal());
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '$status · ${strings.omniAutoLastCheck} $when',
                style: text.bodySmall,
              ),
            );
          },
        ),
      ],
    );
    final logs = Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (widget.onFunds case final open?) ...[
          OutlinedButton.icon(
            onPressed: () => open(c.service, p, 0),
            icon: const Icon(Icons.account_balance_outlined, size: 18),
            label: Text(strings.omniCollect),
          ),
          OutlinedButton.icon(
            onPressed: () => open(c.service, p, 1),
            icon: const Icon(Icons.rule_outlined, size: 18),
            label: Text(_ft(context, 'policies')),
          ),
        ],
        if (project?.archived == false &&
            pools.nativeBackground.available &&
            pools.walletProtection != null)
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => _showOmniBackgroundControl(
                    context,
                    vault: pools.backgroundVault,
                    grantId: OmniBackground.presenceId(c, p),
                    kind: OmniJobKind.presence,
                    enable: (approval) => pools.nativeBackground.enablePresence(
                      c,
                      p,
                      approval: approval,
                    ),
                  ),
            icon: const Icon(Icons.link_rounded, size: 18),
            label: Text(strings.backgroundPresence),
          ),
        if (pools.nativeBackground.available && pools.walletProtection != null)
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => _showOmniBackgroundControl(
                    context,
                    vault: pools.backgroundVault,
                    grantId: OmniBackground.refillId(c, p),
                    kind: OmniJobKind.refill,
                    enable: (approval) => pools.nativeBackground.enableRefill(
                      pools,
                      project!,
                      p,
                      approval: approval,
                    ),
                  ),
            icon: const Icon(Icons.schedule_outlined, size: 18),
            label: Text(strings.backgroundRefill),
          ),
        OutlinedButton.icon(
          onPressed: () => showWalletPanel<void>(
            context: context,
            width: 760,
            mobileFullscreen: true,
            builder: (_) =>
                _OmniPoolSyncLogPanel(pools: pools, connection: c, platform: p),
          ),
          icon: const Icon(Icons.history, size: 18),
          label: Text(strings.omniPoolSyncLogs),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 16),
              Flexible(child: logs),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [details, const SizedBox(height: 8), logs],
        );
      },
    );
  }

  String _dashboardCount(Object? value) => value is int
      ? NumberFormat.decimalPattern(strings.localeName).format(value)
      : '—';

  Color _inventoryGreen(WalletTheme theme) =>
      theme.isDark ? theme.success : const Color(0xFF067857);

  Widget _overview(
    Map<String, OmniPoolChainInventory> inventory,
    int pending,
    int needsBackup,
  ) {
    final theme = _omniDashboardTheme(context);
    Widget chainMetric(String name) {
      final item = inventory[name];
      final low = item != null && item.available < item.threshold;
      final selected = !showBatches && chain == name;
      final accent = name == 'bsc'
          ? (theme.isDark ? theme.warning : const Color(0xFFA46708))
          : (theme.isDark ? theme.danger : const Color(0xFFB44055));
      return _OmniDashboardMetric(
        key: ValueKey(('omni-chain-metric', name)),
        title: name.toUpperCase(),
        value: _dashboardCount(item?.available),
        label: strings.omniPoolAvailable,
        secondary: [
          Text(
            "${strings.omniPoolAllocated} ${_dashboardCount(item?.allocated)}",
          ),
          Text(
            "${strings.omniPoolThreshold} ${_dashboardCount(item?.threshold)}",
          ),
        ],
        icon: name == 'bsc' ? Icons.grid_view_rounded : Icons.hub_outlined,
        accent: accent,
        selected: selected,
        warning: low ? strings.omniDashboardLowStock : null,
        onTap: () => setState(() {
          chain = selected ? '' : name;
          showBatches = false;
          page = 0;
        }),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final width = constraints.maxWidth;
        final columns = width >= 710
            ? 3
            : width >= 390
            ? 2
            : 1;
        final cell = (width - (columns - 1) * spacing) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final name in ['bsc', 'tron'])
              SizedBox(width: cell, child: chainMetric(name)),
            SizedBox(
              width: columns == 2 ? width : cell,
              child: _OmniDashboardMetric(
                key: const ValueKey('omni-batch-metric'),
                title: strings.omniDashboardBatchOverview,
                value: _dashboardCount(batches.length),
                label: strings.omniDashboardBatchUnit,
                secondary: [
                  Text("${strings.omniPoolReady} ${_dashboardCount(pending)}"),
                  Text(
                    "${strings.omniDashboardNeedsBackup} ${_dashboardCount(needsBackup)}",
                  ),
                  Text(
                    "${strings.omniPoolUploaded} ${_dashboardCount(batches.where((item) => _batchState(item) == _OmniBatchState.uploaded).length)}",
                  ),
                ],
                icon: Icons.layers_outlined,
                accent: theme.primary,
                selected: showBatches,
                onTap: () => setState(() {
                  showBatches = true;
                  batchFilter = _OmniBatchState.all;
                  batchPage = 0;
                }),
              ),
            ),
          ],
        );
      },
    );
  }

  bool get _operationsToolbarInHeader =>
      WalletLayout.of(context).wide &&
      MediaQuery.textScalerOf(context).scale(14) <= 18;

  Widget _operationsToolbar() => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      OutlinedButton.icon(
        onPressed: busy ? null : () => _manageConnection(project!),
        icon: const Icon(Icons.tune, size: 18),
        label: Text(strings.omniConnectionManagement),
      ),
      if (project!.businessPlatforms.any((grant) => grant.code == platform))
        OutlinedButton.icon(
          onPressed: busy ? null : () => _manageDevice(project!, platform),
          icon: const Icon(Icons.business_outlined, size: 18),
          label: Text(strings.omniDeviceBusiness),
        ),
      TextButton.icon(
        onPressed: busy
            ? null
            : () => run(() async {
                await pools.maintenance.checkNow(force: true);
                await readLocal();
              }),
        icon: const Icon(Icons.refresh, size: 18),
        label: Text(strings.omniAutoCheck),
      ),
    ],
  );

  Widget _platformOperations(
    OmniPoolConnection c,
    String p,
    List<Map<String, Object?>> pending,
  ) {
    final syncCard = _syncAndUploadActions(c, p, pending);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (!_operationsToolbarInHeader) _operationsToolbar(),
        if (authorized || hasSeed)
          KeyedSubtree(key: _backupActionsAnchor, child: _backupActions()),
        if (authorized && hasSeed)
          _OmniOperationColumns(
            first: _generationActions(c, p),
            second: syncCard,
            minColumnWidth: 360,
          )
        else
          syncCard,
        if (pending.isNotEmpty)
          WalletCard(
            theme: _omniDashboardTheme(context),
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              key: const ValueKey('omni-upload-queue'),
              leading: const Icon(Icons.layers_outlined, size: 19),
              title: Text(strings.omniDashboardUploadQueue),
              children: [_batchDirectory(c, p, pendingUploads: pending)],
            ),
          ),
        if (notice != null || uploadStep != null)
          _operationCard(strings.omniDashboardOperationStatus, [
            if (notice case final message?) Text(message),
            if (uploadStep != null) uploadStatus(),
          ]),
      ],
    );
  }

  Widget _operationCard(
    String title,
    List<Widget> children, {
    Widget? actions,
  }) => WalletCard(
    theme: _omniDashboardTheme(context),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            ?actions,
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );

  Widget _operationButtons(List<Widget> children) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );

  Widget _generationActions(OmniPoolConnection c, String p) =>
      _operationCard(strings.omniDashboardBatchActions, [
        LayoutBuilder(
          builder: (context, bounds) {
            final compact =
                bounds.maxWidth <
                370 * MediaQuery.textScalerOf(context).scale(14) / 14;
            final fieldWidth = compact ? (bounds.maxWidth - 8) / 2 : 118.0;
            return _operationButtons([
              SizedBox(
                width: fieldWidth,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(('omni-batch-chain', generationChain)),
                  initialValue: generationChain,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.omniPoolChain,
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'bsc', child: Text('BSC')),
                    DropdownMenuItem(value: 'tron', child: Text('TRON')),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(() => generationChain = value!),
                ),
              ),
              SizedBox(
                width: fieldWidth,
                child: TextField(
                  controller: count,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.omniDashboardCount,
                    hintText: '1–1,000',
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: compact ? bounds.maxWidth : null,
                child: FilledButton.tonalIcon(
                  onPressed: busy ? null : () => _generateBatch(c, p),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(strings.omniPoolGenerate),
                ),
              ),
            ]);
          },
        ),
        if (nextDerivation case final progress?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              strings.omniPoolNextIndex(
                generationChain == 'bsc' ? progress.bsc : progress.tron,
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ]);

  Widget _backupActions() {
    final theme = _omniDashboardTheme(context);
    final text = Theme.of(context).textTheme;
    final file = automaticBackup.backupFile;
    final directory = automaticBackup.directory;
    final path = [
      if (directory.isNotEmpty) directory,
      ?file,
    ].join(Platform.pathSeparator);
    final showLocal = file != null || automaticBackup.backupConfigured;
    final local = showLocal
        ? _OmniBackupStatus(
            title: strings.omniConnectionLocalFolder,
            icon: Icons.folder_outlined,
            verifiedLabel: strings.omniBackupVerified,
            verifiedAt: automaticBackup.backedUpAt,
          )
        : null;
    final remote = s3Backup;
    final cloud = remote == null
        ? null
        : _OmniBackupStatus(
            title: strings.omniBackupS3,
            icon: Icons.cloud_outlined,
            verifiedLabel: strings.omniBackupReadbackVerified,
            verifiedAt: remote.verifiedAt,
            pending: remote.pending,
          );

    final compact =
        WalletLayout.of(context).mobile ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final buttonStyle = compact
        ? OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10),
          )
        : null;
    final actions = hasSeed
        ? _operationButtons([
            OutlinedButton.icon(
              style: buttonStyle,
              onPressed: busy ? null : () => backup(restore: false),
              icon: const Icon(Icons.lock_outline, size: 17),
              label: Text(
                automaticBackup.enabled
                    ? strings.omniPoolBackupCopy
                    : strings.omniPoolBackup,
              ),
            ),
            OutlinedButton.icon(
              style: buttonStyle,
              onPressed: busy ? null : exportPlatformMnemonic,
              icon: const Icon(Icons.key_outlined, size: 17),
              label: Text(strings.omniPoolExportMnemonic),
            ),
          ])
        : null;
    return _operationCard(strings.omniDashboardBackupActions, [
      if (local != null || cloud != null)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: local != null && cloud != null
              ? _OmniOperationColumns(
                  first: local,
                  second: cloud,
                  minColumnWidth: 250,
                )
              : local ?? cloud,
        ),
      if (automaticBackup.usingFallback)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: theme.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  strings.omniAutoBackupFallback,
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ),
      if (compact && actions != null)
        Padding(padding: const EdgeInsets.only(top: 8), child: actions),
      if (hasSeed || path.isNotEmpty)
        ExpansionTile(
          key: ValueKey(('omni-backup-details', projectId, platform)),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 4),
          shape: const Border(),
          collapsedShape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(strings.omniBackupDetails, style: text.labelLarge),
          children: [
            if (path.isNotEmpty) ...[
              Text(
                file == null
                    ? strings.omniAutoDirectory
                    : strings.omniBackupFilePath,
                style: text.labelMedium,
              ),
              SelectableText(path, style: text.bodySmall),
              const SizedBox(height: 8),
            ],
            if (hasSeed)
              Text(strings.omniPoolRestoreHelp, style: text.bodySmall),
          ],
        ),
      if (!hasSeed) ...[
        Text(strings.omniPoolChooseBackupHelp, style: text.bodySmall),
        const SizedBox(height: 10),
        _operationButtons([
          FilledButton.icon(
            onPressed: busy ? null : () => backup(restore: true),
            icon: const Icon(Icons.settings_backup_restore, size: 17),
            label: Text(strings.omniPoolRestore),
          ),
          FilledButton(
            onPressed: busy ? null : () => initialize(create: true),
            child: Text(strings.omniPoolCreate),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => initialize(create: false),
            child: Text(strings.msgImportRecoveryPhrase),
          ),
        ]),
      ],
    ], actions: compact ? null : actions);
  }

  Widget _syncAndUploadActions(
    OmniPoolConnection c,
    String p,
    List<Map<String, Object?>> pending,
  ) {
    final current = project!;
    return _operationCard(strings.omniDashboardSyncActions, [
      _operationButtons([
        FilledButton.tonalIcon(
          onPressed: busy || checking.contains(current.id)
              ? null
              : authorized
              ? () => run(() => sync(c, p))
              : () => checkProject(current, openDetail: true),
          icon: Icon(authorized ? Icons.sync : Icons.refresh, size: 18),
          label: Text(
            authorized ? strings.omniPoolSync : strings.omniPoolRetry,
          ),
        ),
        if (authorized && hasSeed)
          OutlinedButton.icon(
            onPressed: busy ? null : () => checkPendingUploads(c, p),
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: Text(strings.omniPoolCheckPending),
          ),
        if (authorized && pending.isNotEmpty)
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => uploadPending(c, p, [
                    for (final item in pending) item['id'] as String,
                  ]),
            icon: const Icon(Icons.upload, size: 18),
            label: Text(strings.omniPoolUploadAll(pending.length)),
          ),
      ]),
      if (hasSeed) ...[
        const SizedBox(height: 8),
        Text(
          strings.omniPoolUploadPublicHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ]);
  }

  Future<void> _generateBatch(OmniPoolConnection c, String p) => run(() async {
    final selectedChain = generationChain;
    final amount = int.tryParse(count.text) ?? 0;
    await pools.generate(c, p, selectedChain, amount);
    if (!mounted) return;
    _reportOperation(
      strings.omniPoolGenerated(amount, selectedChain.toUpperCase()),
    );
    await readLocal();
  });

  _OmniBatchState _batchState(Map<String, Object?> item) {
    if (item['uploaded'] == 1) return _OmniBatchState.uploaded;
    if (item['automatic_abandoned'] == true) return _OmniBatchState.abandoned;
    if (item['automatic_refill'] == true) return _OmniBatchState.automatic;
    if (item['backed_up'] == 1) return _OmniBatchState.ready;
    return _OmniBatchState.needsBackup;
  }

  String _batchStateLabel(_OmniBatchState state) => switch (state) {
    _OmniBatchState.all => strings.omniAllRows,
    _OmniBatchState.needsBackup => strings.omniDashboardNeedsBackup,
    _OmniBatchState.ready => strings.omniPoolReady,
    _OmniBatchState.automatic => strings.omniAutoPending,
    _OmniBatchState.uploaded => strings.omniPoolUploaded,
    _OmniBatchState.abandoned => strings.omniAutoAbandoned,
  };

  Widget _batchDirectory(
    OmniPoolConnection c,
    String p, {
    List<Map<String, Object?>>? pendingUploads,
  }) {
    const perPage = 20;
    final uploading = pendingUploads != null;
    final visible =
        pendingUploads ??
        [
          for (final item in batches)
            if (batchFilter == _OmniBatchState.all ||
                batchFilter == _batchState(item))
              item,
        ];
    final current = _directoryPage(
      uploading ? uploadPage : batchPage,
      visible.length,
      perPage,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _directoryToolbar(
          filters: [
            if (!uploading)
              _directoryFilter(
                DropdownButton<_OmniBatchState>(
                  value: batchFilter,
                  isDense: true,
                  items: [
                    for (final state in _OmniBatchState.values)
                      DropdownMenuItem(
                        value: state,
                        child: Text(_batchStateLabel(state)),
                      ),
                  ],
                  onChanged: (state) => setState(() {
                    batchFilter = state!;
                    batchPage = 0;
                  }),
                ),
              ),
            if (!uploading && (hasSeed || authorized))
              OutlinedButton.icon(
                onPressed: _openBackupActions,
                icon: const Icon(Icons.lock_outline, size: 17),
                label: Text(
                  hasSeed
                      ? strings.omniDashboardGoToBackup
                      : strings.omniPoolRestore,
                ),
              ),
          ],
          current: current,
          length: visible.length,
          pageSize: perPage,
          change: (next) {
            if (uploading) {
              uploadPage = next;
            } else {
              batchPage = next;
            }
          },
        ),
        if (visible.isEmpty) _emptyDirectory(),
        if (visible.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final detailed = constraints.maxWidth >= 620;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (detailed)
                    _directoryHeader(
                      _batchCells(
                        Text(strings.omniDashboardBatchId),
                        Text(strings.omniPoolChain),
                        Text(strings.omniDashboardCount),
                        Text(strings.omniDashboardStatus),
                        Text(
                          uploading
                              ? strings.omniDashboardActions
                              : strings.omniDashboardBatchDetails,
                        ),
                      ),
                    ),
                  for (final item
                      in visible.skip(current * perPage).take(perPage))
                    _batchDirectoryRow(
                      c,
                      p,
                      item,
                      detailed: detailed,
                      uploading: uploading,
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Row _batchCells(
    Widget id,
    Widget network,
    Widget amount,
    Widget state,
    Widget actions,
  ) => Row(
    children: [
      Expanded(flex: 3, child: id),
      Expanded(flex: 2, child: network),
      Expanded(flex: 2, child: amount),
      Expanded(
        flex: 3,
        child: Align(alignment: AlignmentDirectional.centerStart, child: state),
      ),
      Expanded(flex: 5, child: actions),
    ],
  );

  Widget _batchDirectoryRow(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> item, {
    required bool detailed,
    required bool uploading,
  }) {
    final theme = _omniDashboardTheme(context);
    final id = item['id'] as String;
    final state = _batchState(item);
    final stateBadge = _OmniDashboardBadge(
      _batchStateLabel(state),
      switch (state) {
        _OmniBatchState.uploaded => _inventoryGreen(theme),
        _OmniBatchState.ready => theme.primary,
        _ => theme.isDark ? theme.warning : const Color(0xFFA46708),
      },
    );
    final action = uploading
        ? TextButton(
            onPressed: busy || !authorized
                ? null
                : () => uploadPending(c, p, [id]),
            child: Text(strings.omniPoolUpload),
          )
        : TextButton(
            onPressed: () => showBatch(c, p, item),
            child: Text(strings.omniPoolViewBatchAddresses),
          );
    return _directoryRow(
      key: ValueKey((uploading ? 'omni-upload-row' : 'omni-batch-row', id)),
      child: detailed
          ? _batchCells(
              _tableValue(id.substring(0, 12), mono: true),
              _tableValue(item['chain'].toString().toUpperCase()),
              _tableValue(_dashboardCount(item['address_count'])),
              stateBadge,
              Align(alignment: AlignmentDirectional.centerStart, child: action),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tableValue(batchLabel(item)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [stateBadge, action],
                ),
              ],
            ),
    );
  }

  String batchLabel(Map<String, Object?> item) {
    final id = (item['id'] as String).substring(0, 12);
    final chain = item['chain'].toString().toUpperCase();
    final count = item['address_count'];
    return count is int
        ? '$chain · ${strings.omniPoolBatchAddressCount(count)} · $id'
        : '$chain · $id';
  }

  Future<void> showBatch(
    OmniPoolConnection c,
    String platform,
    Map<String, Object?> item,
  ) async {
    final id = item['id'] as String;
    late final addresses = pools.batchAddresses(c, platform, id);
    final theme = Theme.of(context).brightness == Brightness.dark
        ? WalletTheme.dark
        : WalletTheme.light;
    await showWalletPanel<void>(
      context: context,
      width: 600,
      builder: (_) => WalletPanel(
        theme: theme,
        title: strings.omniPoolViewBatchAddresses,
        subtitle: batchLabel(item),
        scrollBody: false,
        child: FutureBuilder<List<String>>(
          future: addresses,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(strings.omniPoolBatchReadError);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snapshot.requireData;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(strings.omniPoolBatchId(id)),
                if (item['first_index'] case final int start)
                  Text(
                    strings.omniPoolIndexRange(start, start + rows.length - 1),
                  ),
                const SizedBox(height: 8),
                Flexible(
                  child: SizedBox(
                    height: 320,
                    child: ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: SelectableText(rows[index]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  int _directoryPage(int preferred, int count, int pageSize) =>
      count == 0 ? 0 : preferred.clamp(0, (count - 1) ~/ pageSize);

  Widget _directoryToolbar({
    required List<Widget> filters,
    required int current,
    required int length,
    required int pageSize,
    required ValueChanged<int> change,
  }) {
    final start = current * pageSize;
    final count = strings.omniDashboardRange(
      length == 0 ? 0 : start + 1,
      (start + pageSize).clamp(0, length),
      length,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 9),
      child: Wrap(
        spacing: 12,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: filters,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(count, style: Theme.of(context).textTheme.bodySmall),
              if (length > pageSize) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: strings.omniPreviousPage,
                  visualDensity: VisualDensity.compact,
                  onPressed: current == 0
                      ? null
                      : () => setState(() => change(current - 1)),
                  icon: const Icon(Icons.chevron_left, size: 18),
                ),
                IconButton(
                  tooltip: strings.omniNextPage,
                  visualDensity: VisualDensity.compact,
                  onPressed: start + pageSize >= length
                      ? null
                      : () => setState(() => change(current + 1)),
                  icon: const Icon(Icons.chevron_right, size: 18),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _directoryHeader(Row row) {
    final theme = _omniDashboardTheme(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      color: theme.surfaceStrong,
      child: DefaultTextStyle.merge(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: theme.isDark ? theme.muted : const Color(0xFF53617B),
          fontWeight: FontWeight.w600,
        ),
        child: row,
      ),
    );
  }

  Widget _directoryFilter(Widget dropdown) {
    final theme = _omniDashboardTheme(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surfaceStrong,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.border),
      ),
      child: DropdownButtonHideUnderline(child: dropdown),
    );
  }

  Widget _directoryRow({
    Key? key,
    required Widget child,
    VoidCallback? onTap,
  }) => InkWell(
    key: key,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      constraints: const BoxConstraints(minHeight: 39),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: _omniDashboardTheme(context).border),
        ),
      ),
      child: child,
    ),
  );

  Widget _tableValue(String text, {bool mono = false}) => Tooltip(
    message: text,
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontFamily: mono ? 'monospace' : null,
        fontSize: mono ? 12 : null,
      ),
    ),
  );

  Widget _emptyDirectory() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
    child: Center(child: Text(strings.omniNoRows)),
  );

  List<Map> _addressesForFilters() {
    final rows = snapshot['addresses'];
    final key = (rows, chain, filter, search);
    if (_addressFilterKey != key) {
      _addressFilterKey = key;
      _filteredAddresses = ((rows as List?)?.cast<Map>() ?? [])
          .where(
            (row) =>
                (chain.isEmpty || row['chain'] == chain) &&
                (filter.isEmpty || row['state'] == filter) &&
                (search.isEmpty ||
                    ['address', 'owner', 'batch_id'].any(
                      (field) => ('${row[field] ?? ''}').toLowerCase().contains(
                        search,
                      ),
                    )),
          )
          .toList();
    }
    return _filteredAddresses;
  }

  String _addressStateLabel(Object? state) => switch (state) {
    'available' => strings.omniPoolAvailable,
    'allocated' => strings.omniPoolAllocated,
    'disabled' => strings.omniPoolDisabled,
    _ => strings.omniAllRows,
  };

  Widget _addressDirectory() {
    const pageSize = 40;
    final addresses = _addressesForFilters();
    final current = _directoryPage(page, addresses.length, pageSize);
    return LayoutBuilder(
      builder: (context, constraints) {
        final detailed = constraints.maxWidth >= 640;
        final showBatchColumn = constraints.maxWidth >= 835;
        final searchWidth = (constraints.maxWidth - 24).clamp(0.0, 322.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _directoryToolbar(
              filters: [
                SizedBox(
                  width: searchWidth,
                  child: TextField(
                    key: const ValueKey('omni-address-search'),
                    controller: addressSearch,
                    onChanged: (value) => _setAddressSearch(value),
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: addressSearch.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: strings.omniDashboardClearSearch,
                              onPressed: () {
                                addressSearch.clear();
                                _setAddressSearch('');
                              },
                              icon: const Icon(Icons.close, size: 17),
                            ),
                      hintText: strings.omniPoolSearchAddress,
                    ),
                  ),
                ),
                _directoryFilter(
                  DropdownButton<String>(
                    value: chain,
                    isDense: true,
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(strings.omniPoolAllChains),
                      ),
                      const DropdownMenuItem(value: 'bsc', child: Text('BSC')),
                      const DropdownMenuItem(
                        value: 'tron',
                        child: Text('TRON'),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      chain = value!;
                      page = 0;
                    }),
                  ),
                ),
                _directoryFilter(
                  DropdownButton<String>(
                    value: filter,
                    isDense: true,
                    items: [
                      for (final status in [
                        '',
                        'available',
                        'allocated',
                        'disabled',
                      ])
                        DropdownMenuItem(
                          value: status,
                          child: Text(_addressStateLabel(status)),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      filter = value!;
                      page = 0;
                    }),
                  ),
                ),
              ],
              current: current,
              length: addresses.length,
              pageSize: pageSize,
              change: (next) => page = next,
            ),
            if (addresses.isEmpty) _emptyDirectory(),
            if (addresses.isNotEmpty && detailed)
              _directoryHeader(
                _addressCells(
                  Text(strings.omniDashboardAddress),
                  Text(strings.omniPoolChain),
                  Text(strings.omniDashboardStatus),
                  Text(strings.omniDashboardOwner),
                  showBatchColumn ? Text(strings.omniDashboardBatchId) : null,
                  const SizedBox.shrink(),
                ),
              ),
            for (final row in addresses.skip(current * pageSize).take(pageSize))
              _addressDirectoryRow(
                row,
                detailed: detailed,
                showBatchColumn: showBatchColumn,
              ),
          ],
        );
      },
    );
  }

  void _setAddressSearch(String value) => setState(() {
    search = value.trim().toLowerCase();
    page = 0;
  });

  String _ownerLabel(Map row) {
    final owner = row['owner'] as String? ?? '';
    if (owner.isEmpty) return '—';
    final isOrder =
        row['kind'] == 'collection_order' || owner.startsWith('payment_order:');
    return "${isOrder ? strings.omniPoolOrder : 'UID'} · $owner";
  }

  Row _addressCells(
    Widget address,
    Widget network,
    Widget state,
    Widget owner,
    Widget? batch,
    Widget action,
  ) => Row(
    children: [
      Expanded(flex: 8, child: address),
      Expanded(flex: 2, child: network),
      Expanded(
        flex: 3,
        child: Align(alignment: AlignmentDirectional.centerStart, child: state),
      ),
      Expanded(flex: 3, child: owner),
      if (batch != null) Expanded(flex: 3, child: batch),
      SizedBox(width: 36, child: action),
    ],
  );

  bool _missingMnemonic(Map row) {
    if (_localBatchIds.contains(row['batch_id'])) return false;
    final id = row['wallet_id'];
    return id is String && id.isNotEmpty
        ? !_walletIds.contains(id)
        : !_localBatchIds.contains(row['batch_id']);
  }

  Widget _addressDirectoryRow(
    Map row, {
    required bool detailed,
    required bool showBatchColumn,
  }) {
    final theme = _omniDashboardTheme(context);
    final address = row['address'] as String;
    final network = (row['chain'] as String).toUpperCase();
    final owner = _ownerLabel(row);
    final batch = row['batch_id'] as String?;
    final state = row['state'];
    final badge = _OmniDashboardBadge(
      _addressStateLabel(state),
      switch (state) {
        'available' => _inventoryGreen(theme),
        'allocated' => theme.primary,
        _ => theme.isDark ? theme.muted : const Color(0xFF5E6A83),
      },
    );
    final status = _missingMnemonic(row)
        ? Wrap(
            spacing: 4,
            runSpacing: 2,
            children: [
              badge,
              Text(
                strings.omniConnectionMissingSeed,
                style: TextStyle(color: theme.warning, fontSize: 11),
              ),
            ],
          )
        : badge;
    final copy = IconButton(
      tooltip: strings.omniDashboardCopyAddress,
      visualDensity: VisualDensity.compact,
      onPressed: () => _copyDirectoryAddress(address),
      icon: const Icon(Icons.copy_rounded, size: 16),
    );
    return _directoryRow(
      key: ValueKey(('omni-address-row', network, address)),
      onTap: () => _showAddress(row),
      child: detailed
          ? _addressCells(
              _tableValue(address, mono: true),
              _tableValue(network),
              status,
              _tableValue(owner),
              showBatchColumn
                  ? _tableValue(
                      batch == null || batch.isEmpty
                          ? '—'
                          : batch.substring(0, batch.length.clamp(0, 12)),
                      mono: true,
                    )
                  : null,
              copy,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _tableValue(address, mono: true)),
                    copy,
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(network),
                      status,
                      if (owner != '—') Text(owner),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _copyDirectoryAddress(String address) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = strings.msgAddressCopied;
    await Clipboard.setData(ClipboardData(text: address));
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _showAddress(Map row) async {
    final theme = _omniDashboardTheme(context);
    final address = row['address'] as String;
    final open = widget.onAddress;
    final batch = row['batch_id'] as String?;
    final owner = _ownerLabel(row);
    if (open != null && connection != null && platform != null) {
      return open(
        connection!.service,
        platform!,
        row['chain'] == 'tron' ? tronMainnetNetwork : bnbSmartChainNetwork,
        address,
        [
          _addressStateLabel(row['state']),
          if (owner != '—') owner,
          if (batch != null && batch.isNotEmpty) strings.omniPoolBatchId(batch),
        ],
      );
    }
    await showWalletPanel<void>(
      context: context,
      width: 520,
      builder: (_) => WalletPanel(
        theme: theme,
        title: strings.omniDashboardAddress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(address),
            const SizedBox(height: 12),
            Text(
              "${(row['chain'] as String).toUpperCase()} · ${_addressStateLabel(row['state'])}",
            ),
            if (_missingMnemonic(row)) Text(strings.omniConnectionMissingSeed),
            if (owner != '—') SelectableText(owner),
            if (batch != null && batch.isNotEmpty)
              SelectableText(strings.omniPoolBatchId(batch)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _copyDirectoryAddress(address),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(strings.omniDashboardCopyAddress),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gutter = 0.0;
    final current = project;
    final p = platform;
    final platformOpen = !setup && current != null && p != null;
    final currentPlatform = current?.platforms
        .where((item) => item.code == p)
        .firstOrNull;
    final title = setup
        ? strings.omniProjectAdd
        : platformOpen
        ? '${current.name} / ${currentPlatform?.name ?? p}'
        : strings.omniPoolTitle;
    return ExcludeFocus(
      excluding: !widget.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Row(
              children: [
                if (setup || projectId != null) BackButton(onPressed: back),
                Flexible(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!setup && project == null && projects.isEmpty) ...[
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _openS3BackupCenter,
                    icon: const Icon(Icons.backup_outlined, size: 18),
                    label: Text(strings.omniS3Center),
                  ),
                ],
              ],
            ),
          ),
          if (platformOpen) _platformSectionSelector(gutter),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: platformOpen
                ? platformView(current.connection, p, gutter)
                : ListView(
                    key: const PageStorageKey('omni-pool-page'),
                    padding: EdgeInsets.fromLTRB(gutter, 12, gutter, gutter),
                    children: [
                      if (error case final failure?) _platformError(failure),
                      if (notice case final message?
                          when projectId == null) ...[
                        Text(message),
                        const SizedBox(height: 12),
                      ],
                      if (setup) connectionForm() else projectList(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _manageConnection(OmniPoolProject item) async {
    await showWalletPanel<void>(
      context: context,
      width: 640,
      builder: (_) =>
          _OmniConnectionManagementPanel(pools: pools, project: item),
    );
    if (!mounted) return;
    await readLocal();
    await _loadDirectoryInventory();
  }

  Future<void> _manageDevice(OmniPoolProject item, [String? platform]) async {
    await showWalletPanel<void>(
      context: context,
      width: 720,
      builder: (_) => _OmniDeviceManagementPanel(
        pools: pools,
        project: item,
        initialPlatform: platform,
      ),
    );
    if (mounted) await _refreshCachedProjects();
  }

  Future<void> _openS3BackupCenter() async {
    await showWalletPanel<void>(
      context: context,
      width: 640,
      builder: (_) => _OmniPoolS3Center(
        pools: pools,
        projects: projects,
        selected: (projectId, platform),
      ),
    );
    if (mounted) await run(readLocal);
  }
}

class _OmniPoolExportDialog extends StatefulWidget {
  const _OmniPoolExportDialog({
    required this.platformLabel,
    required this.seeds,
    required this.loadMnemonic,
  });

  final String platformLabel;
  final List<OmniPoolSeedSummary> seeds;
  final Future<String> Function(String id) loadMnemonic;

  @override
  State<_OmniPoolExportDialog> createState() => _OmniPoolExportDialogState();
}

class _OmniPoolExportDialogState extends State<_OmniPoolExportDialog> {
  late String selected = widget.seeds.first.id;
  String? mnemonic;
  bool reading = false, copied = false;
  String? error;

  Future<void> reveal() async {
    setState(() {
      reading = true;
      error = null;
    });
    try {
      final value = await widget.loadMnemonic(selected);
      if (mounted) mnemonic = value;
    } on AddressPoolException catch (failure) {
      if (mounted) {
        final s = AppLocalizations.of(context);
        error = switch (failure.code) {
          'seed_auth_cancelled' => null,
          'seed_auth_failed' => s.omniPoolExportAuthFailed,
          'seed_auth_unavailable' => s.omniPoolExportAuthUnavailable,
          _ => s.omniPoolExportError,
        };
      }
    } catch (_) {
      if (mounted) error = AppLocalizations.of(context).omniPoolExportError;
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  Future<void> copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: mnemonic!));
      if (mounted) {
        setState(() {
          copied = true;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = AppLocalizations.of(context).omniPoolCopySeedError,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(s.omniPoolExportMnemonic),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.platformLabel, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Text(s.omniPoolExportHelp),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selected,
                isExpanded: true,
                decoration: InputDecoration(labelText: s.omniPoolSeedLabel),
                items: [
                  for (final seed in widget.seeds)
                    DropdownMenuItem(
                      value: seed.id,
                      child: Text(
                        '${seed.active ? s.omniPoolActiveSeed : s.omniPoolHistoricalSeed}'
                        ' · ${shortAddress(seed.id)}'
                        ' · BSC ${seed.bscCount} / TRON ${seed.tronCount}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: reading
                    ? null
                    : (id) => setState(() {
                        selected = id!;
                        mnemonic = null;
                        copied = false;
                        error = null;
                      }),
              ),
              if (mnemonic case final value?) ...[
                const SizedBox(height: 12),
                Text(
                  [
                    for (final (index, word) in value.split(' ').indexed)
                      '${index + 1}. $word',
                  ].join('  '),
                ),
              ],
              if (error case final message?) ...[
                const SizedBox(height: 8),
                Text(message, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.msgClose),
        ),
        if (mnemonic == null)
          FilledButton(
            onPressed: reading ? null : reveal,
            child: Text(s.omniPoolRevealMnemonic),
          )
        else
          FilledButton.icon(
            onPressed: copied ? null : copy,
            icon: Icon(copied ? Icons.check : Icons.copy_outlined, size: 17),
            label: Text(copied ? s.omniPoolSeedCopied : s.omniPoolCopyMnemonic),
          ),
      ],
    );
  }
}

class _OmniPoolSecretDialog extends StatefulWidget {
  const _OmniPoolSecretDialog({this.mnemonic, this.restore, this.title});
  final String? mnemonic;
  final bool? restore;
  final String? title;

  @override
  State<_OmniPoolSecretDialog> createState() => _OmniPoolSecretDialogState();
}

class _OmniPoolSecretDialogState extends State<_OmniPoolSecretDialog> {
  final input = TextEditingController();
  final confirmation = TextEditingController();

  @override
  void dispose() {
    input.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final words = widget.mnemonic?.split(' ');
    final password = widget.restore != null;
    final saving = widget.restore == false;
    final valid = password
        ? input.text.runes.length >= 12 &&
              (!saving || input.text == confirmation.text)
        : words == null
        ? input.text.trim().isNotEmpty
        : input.text.trim().toLowerCase() == words[2] &&
              confirmation.text.trim().toLowerCase() == words[17];
    return AlertDialog(
      title: Text(
        widget.title ??
            (password
                ? (saving ? s.omniPoolBackup : s.omniPoolRestore)
                : words == null
                ? s.msgImportRecoveryPhrase
                : s.omniPoolCreate),
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (words != null) ...[
                Text(s.omniPoolWriteWords),
                const SizedBox(height: 12),
                Text(
                  [
                    for (final (index, word) in words.indexed)
                      '${index + 1}. $word',
                  ].join('  '),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: input,
                autofocus: true,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: password
                      ? s.omniPoolPassphrase
                      : words == null
                      ? s.msgEnterYourOrWordRecoveryPhrase
                      : s.omniPoolWord(3),
                ),
              ),
              if (saving || words != null)
                TextField(
                  controller: confirmation,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: saving
                        ? s.omniPoolConfirmPassphrase
                        : s.omniPoolWord(18),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(widget.mnemonic ?? input.text)
              : null,
          child: Text(s.omniPoolContinue),
        ),
      ],
    );
  }
}
