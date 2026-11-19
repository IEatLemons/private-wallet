part of '../main.dart';

class _OmniPoolPage extends StatefulWidget {
  const _OmniPoolPage({
    required this.pools,
    this.active = true,
    this.onBack,
    super.key,
  });
  final OmniAddressPools pools;
  final bool active;
  final VoidCallback? onBack;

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
  bool showBatches = false;
  int batchPage = 0;
  final addressSearch = TextEditingController();
  int page = 0;
  bool hasSeed = false;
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
    startWhenVisible();
  }

  @override
  void didUpdateWidget(covariant _OmniPoolPage oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    final identity = await pools.device();
    if (mounted) device = identity;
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
    batches = [];
    uploadStep = null;
    uploadFailure = null;
    snapshot = {};
    search = '';
    addressSearch.clear();
    page = 0;
    batchPage = 0;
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
    page = 0;
  }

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
                  : failure.code == 'rejected'
                  ? strings.omniPoolRequestRejected
                  : errorText(failure.code),
            ),
            if (step.stage == OmniPoolUploadStage.send &&
                failure.code == 'network')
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
      return;
    }
    final exists = await pools.hasSeed(c, p);
    final list = await pools.batches(c, p);
    final data = await pools.snapshot(c, p);
    if (!mounted || ticket != selection) return;
    setState(() {
      hasSeed = exists;
      batches = list;
      snapshot = data;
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
    setup = false;
    showArchived = saved.archived;
    projectQuery = found ? saved.name : '';
    notice = saved.archived
        ? strings.omniProjectExistsArchived
        : found
        ? strings.omniProjectExists
        : null;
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
        notice = archived == true
            ? strings.omniProjectArchived
            : archived == false
            ? strings.omniProjectRestored
            : null;
      });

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

  Future<void> backup({required bool restore}) => run(() async {
    final c = connection!, p = platform!;
    final passphrase = await showDialog<String>(
      context: context,
      builder: (_) => _OmniPoolSecretDialog(restore: restore),
    );
    if (passphrase == null || !mounted) return;
    if (restore) {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['akpool'],
      );
      final path = result?.files.single.path;
      if (path == null || !mounted) return;
      await pools.restore(c, p, File(path), passphrase);
    } else {
      final path = await FilePicker.platform.saveFile(
        fileName:
            'asterkeel-address-pool-${DateTime.now().millisecondsSinceEpoch}.akpool',
        type: FileType.custom,
        allowedExtensions: const ['akpool'],
      );
      if (path == null || !mounted) return;
      await pools.backup(c, p, File(path), passphrase);
      if (mounted) notice = strings.omniPoolBackupVerified;
    }
    await readLocal();
  });

  String errorText(String code) => switch (code) {
    'access' => strings.omniPoolAccessError,
    'connection' => strings.omniPoolConnectionError,
    'backup_required' => strings.omniPoolNeedsBackup,
    'backup' || 'passphrase' => strings.omniPoolBackupError,
    'network' => strings.omniPoolNetworkError,
    'binding' || 'signature' || 'response' => strings.omniPoolVerificationError,
    'range' || 'input' => strings.omniPoolInputError,
    'project_name' => strings.omniProjectNameError,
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

  String statusLabel(OmniPoolProject item) => switch (item.status) {
    OmniPoolProjectStatus.unchecked => strings.omniProjectUnchecked,
    OmniPoolProjectStatus.connected => strings.omniProjectConnected,
    OmniPoolProjectStatus.pending => strings.omniProjectPending,
    OmniPoolProjectStatus.unavailable => strings.omniProjectUnavailable,
  };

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
              group.$2.isNotEmpty,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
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
        ),
        if (projects.isNotEmpty) ...[
          const SizedBox(height: 16),
          TextFormField(
            key: ValueKey(('omni-project-search', showArchived)),
            initialValue: projectQuery,
            onChanged: (value) => setState(() => projectQuery = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: strings.omniProjectSearch,
            ),
          ),
        ],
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
                  title: Text(item.name),
                  subtitle: Text(
                    [
                      item.connection.origin.origin,
                      if (checking.contains(item.id))
                        strings.msgSyncing
                      else
                        statusLabel(item),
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
                    ],
                  ),
                ),
                if (item.platforms.isEmpty && !item.archived)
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
                  ListTile(
                    key: ValueKey((
                      'omni-platform-entry',
                      item.id,
                      target.code,
                    )),
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(target.name),
                    subtitle: target.name == target.code
                        ? null
                        : Text(target.code),
                    trailing: item.archived
                        ? null
                        : const Icon(Icons.chevron_right),
                    onTap: busy || item.archived
                        ? null
                        : () => openPlatform(item, target),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget platformView() {
    final c = connection, p = platform;
    final pending = [
      for (final item in batches)
        if (item['backed_up'] == 1 && item['uploaded'] != 1)
          item['id'] as String,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c != null && p != null) ...[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (project case final current?)
                Text(current.connection.origin.origin),
              if (authorized)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => run(() => sync(c, p)),
                  icon: const Icon(Icons.sync),
                  label: Text(strings.omniPoolSync),
                )
              else if (project case final current?)
                OutlinedButton.icon(
                  onPressed: busy || checking.contains(current.id)
                      ? null
                      : () => checkProject(current, openDetail: true),
                  icon: const Icon(Icons.refresh),
                  label: Text(strings.omniPoolRetry),
                ),
              OutlinedButton.icon(
                onPressed: () => showWalletPanel<void>(
                  context: context,
                  width: 760,
                  mobileFullscreen: true,
                  builder: (_) => _OmniPoolSyncLogPanel(
                    pools: pools,
                    connection: c,
                    platform: p,
                  ),
                ),
                icon: const Icon(Icons.history),
                label: Text(strings.omniPoolSyncLogs),
              ),
            ],
          ),
          if (dateLabel(snapshot['synced_at']) case final synced?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(strings.omniProjectInventoryTime(synced)),
            ),
          ...inventorySummary(),
          const SizedBox(height: 20),
          if (!authorized) ...[
            if (hasSeed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  onPressed: busy ? null : () => backup(restore: false),
                  child: Text(strings.omniPoolBackup),
                ),
              ),
          ] else if (!hasSeed)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: busy ? null : () => initialize(create: true),
                  child: Text(strings.omniPoolCreate),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => initialize(create: false),
                  child: Text(strings.msgImportRecoveryPhrase),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => backup(restore: true),
                  child: Text(strings.omniPoolRestore),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 136,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(('omni-batch-chain', generationChain)),
                    initialValue: generationChain,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: strings.omniPoolChain,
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
                  width: 132,
                  child: TextField(
                    controller: count,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: strings.omniPoolCount,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          final selectedChain = generationChain;
                          final amount = int.tryParse(count.text) ?? 0;
                          await pools.generate(c, p, selectedChain, amount);
                          if (!mounted) return;
                          notice = strings.omniPoolGenerated(
                            amount,
                            selectedChain.toUpperCase(),
                          );
                          showBatches = true;
                          batchPage = 0;
                          await readLocal();
                        }),
                  child: Text(strings.omniPoolGenerate),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => backup(restore: false),
                  child: Text(strings.omniPoolBackup),
                ),
                if (pending.isNotEmpty)
                  FilledButton.icon(
                    onPressed: busy ? null : () => uploadPending(c, p, pending),
                    icon: const Icon(Icons.upload),
                    label: Text(strings.omniPoolUploadAll(pending.length)),
                  ),
              ],
            ),
          if (hasSeed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                strings.omniPoolUploadPublicHelp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (notice case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message),
            ),
          if (uploadStep != null) uploadStatus(),
          const SizedBox(height: 20),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.list_alt_outlined),
                  label: Text(strings.omniPoolAddresses),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.layers_outlined),
                  label: Text(strings.omniPoolBatches),
                ),
              ],
              selected: {showBatches},
              onSelectionChanged: (value) =>
                  setState(() => showBatches = value.single),
            ),
          ),
          const SizedBox(height: 12),
          if (showBatches) ...batchList(c, p) else ...inventory(),
        ],
      ],
    );
  }

  List<Widget> inventorySummary() {
    final rows = (snapshot['inventory'] as List?)?.cast<Map>() ?? [];
    final theme = Theme.of(context);
    return [
      const SizedBox(height: 16),
      for (final chain in ['bsc', 'tron'])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Builder(
            builder: (_) {
              final item = rows
                  .where((row) => row['chain'] == chain)
                  .firstOrNull;
              final low =
                  item != null &&
                  (item['available'] as int) < (item['threshold'] as int);
              return Text(
                "${chain.toUpperCase()} · ${strings.omniPoolAvailable} ${item?['available'] ?? '—'} · ${strings.omniPoolAllocated} ${item?['allocated'] ?? '—'} · ${strings.omniPoolThreshold} ${item?['threshold'] ?? '—'}",
                style: low
                    ? TextStyle(color: theme.colorScheme.error)
                    : theme.textTheme.bodyMedium,
              );
            },
          ),
        ),
    ];
  }

  List<Widget> batchList(OmniPoolConnection c, String p) {
    if (batches.isEmpty) return [Text(strings.omniNoRows)];
    const perPage = 20;
    return [
      pagination(
        batchPage,
        batches.length,
        perPage,
        (next) => batchPage = next,
      ),
      for (final item in batches.skip(batchPage * perPage).take(perPage))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(batchLabel(item)),
          subtitle: Text(
            item['uploaded'] == 1
                ? strings.omniPoolUploaded
                : item['backed_up'] == 1
                ? strings.omniPoolReady
                : strings.omniPoolNeedsBackup,
          ),
          trailing: Wrap(
            children: [
              TextButton(
                onPressed: () => showBatch(c, p, item),
                child: Text(strings.omniPoolViewBatchAddresses),
              ),
              if (item['uploaded'] != 1)
                TextButton(
                  onPressed: busy || !authorized || item['backed_up'] != 1
                      ? null
                      : () => uploadPending(c, p, [item['id'] as String]),
                  child: Text(strings.omniPoolUpload),
                ),
            ],
          ),
        ),
    ];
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

  Widget pagination(
    int current,
    int length,
    int pageSize,
    ValueChanged<int> change,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$length'),
      IconButton(
        tooltip: strings.omniPreviousPage,
        onPressed: current == 0
            ? null
            : () => setState(() => change(current - 1)),
        icon: const Icon(Icons.navigate_before),
      ),
      IconButton(
        tooltip: strings.omniNextPage,
        onPressed: (current + 1) * pageSize >= length
            ? null
            : () => setState(() => change(current + 1)),
        icon: const Icon(Icons.navigate_next),
      ),
    ],
  );

  List<Widget> inventory() {
    const pageSize = 40;
    final addresses = ((snapshot['addresses'] as List?)?.cast<Map>() ?? [])
        .where(
          (row) =>
              (chain.isEmpty || row['chain'] == chain) &&
              (filter.isEmpty || row['state'] == filter) &&
              (search.isEmpty ||
                  ['address', 'owner'].any(
                    (field) => (row[field] as String? ?? '')
                        .toLowerCase()
                        .contains(search),
                  )),
        )
        .toList();
    String stateLabel(String state) => switch (state) {
      'available' => strings.omniPoolAvailable,
      'allocated' => strings.omniPoolAllocated,
      'disabled' => strings.omniPoolDisabled,
      _ => strings.omniAllRows,
    };
    return [
      TextField(
        controller: addressSearch,
        onChanged: (value) => setState(() {
          search = value.trim().toLowerCase();
          page = 0;
        }),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: strings.omniPoolSearchAddress,
        ),
      ),
      Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<String>(
            value: chain,
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(strings.omniPoolAllChains),
              ),
              DropdownMenuItem(value: 'bsc', child: Text('BSC')),
              DropdownMenuItem(value: 'tron', child: Text('TRON')),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() {
                    page = 0;
                    chain = value!;
                  }),
          ),
          DropdownButton<String>(
            value: filter,
            items: [
              for (final status in ['', 'available', 'allocated', 'disabled'])
                DropdownMenuItem(
                  value: status,
                  child: Text(stateLabel(status)),
                ),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() {
                    page = 0;
                    filter = value!;
                  }),
          ),
          pagination(page, addresses.length, pageSize, (next) => page = next),
        ],
      ),
      if (addresses.isEmpty) Text(strings.omniNoRows),
      for (final row in addresses.skip(page * pageSize).take(pageSize))
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: SelectableText(row['address'] as String),
          subtitle: Text(
            [
              (row['chain'] as String).toUpperCase(),
              stateLabel(row['state'] as String),
              if ((row['owner'] as String? ?? '').isNotEmpty)
                "${row['kind'] == 'collection_order' || (row['owner'] as String).startsWith('payment_order:') ? strings.omniPoolOrder : 'UID'} · ${row['owner']}",
            ].join(' · '),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final gutter = WalletLayout.of(context).gutter;
    final current = project;
    final currentPlatform = current?.platforms
        .where((p) => p.code == platform)
        .firstOrNull;
    final title = setup
        ? strings.omniProjectAdd
        : current != null && platform != null
        ? '${current.name} / ${currentPlatform?.name ?? platform}'
        : strings.omniPoolTitle;
    return ExcludeFocus(
      excluding: !widget.active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 8),
            child: Row(
              children: [
                if (widget.onBack != null || setup || projectId != null)
                  BackButton(
                    onPressed: () {
                      if (!back()) widget.onBack?.call();
                    },
                  ),
                Flexible(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
          ),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView(
              key: const PageStorageKey('omni-pool-page'),
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, gutter),
              children: [
                if (error case final failure?) ...[
                  Text(
                    errorText(failure),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (notice case final message? when projectId == null) ...[
                  Text(message),
                  const SizedBox(height: 12),
                ],
                if (setup)
                  connectionForm()
                else if (projectId != null)
                  platformView()
                else
                  projectList(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OmniPoolSecretDialog extends StatefulWidget {
  const _OmniPoolSecretDialog({this.mnemonic, this.restore});
  final String? mnemonic;
  final bool? restore;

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
        password
            ? (saving ? s.omniPoolBackup : s.omniPoolRestore)
            : words == null
            ? s.msgImportRecoveryPhrase
            : s.omniPoolCreate,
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
