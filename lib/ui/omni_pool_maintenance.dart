part of '../main.dart';

String _omniMaintenanceLabel(
  AppLocalizations strings,
  String code, {
  String? errorCode,
}) => switch (code) {
  'ready' => strings.omniAutoReady,
  'checking' => strings.msgSyncing,
  'backup_required' =>
    _omniRequestErrorText(strings, errorCode) ?? strings.omniPoolNeedsBackup,
  'unsupported' => strings.omniAutoUnsupported,
  'monitoring_only' => strings.omniAutoMonitoringOnly,
  'policy_disabled' => strings.omniAutoPoliciesDisabled,
  'awaiting_preparation' => strings.omniDeviceAwaitingPreparation,
  'error' =>
    _omniRequestErrorText(strings, errorCode) ?? strings.omniAutoFailed,
  _ => strings.omniAutoMonitoring,
};

class _OmniConnectionManagementPanel extends StatefulWidget {
  const _OmniConnectionManagementPanel({
    required this.pools,
    required this.project,
  });
  final OmniAddressPools pools;
  final OmniPoolProject project;
  @override
  State<_OmniConnectionManagementPanel> createState() =>
      _OmniConnectionManagementState();
}

class _OmniConnectionManagementState
    extends State<_OmniConnectionManagementPanel> {
  OmniPoolAutomaticMaintenance get maintenance => widget.pools.maintenance;
  AppLocalizations get s => AppLocalizations.of(context);
  OmniPoolConnectionSetup? setup;
  OmniPoolS3Settings? destination;
  OmniPoolConnectionReport? report;
  Map<String, Object?>? selection;
  String? error, notice, defaultPath;
  bool busy = false;
  Timer? debounce;
  int ticket = 0;

  @override
  void initState() {
    super.initState();
    maintenance.addListener(_changed);
    unawaited(_run(_load));
  }

  @override
  void dispose() {
    debounce?.cancel();
    maintenance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        await _readReport();
      } catch (_) {
        if (mounted) setState(() => error = 'storage');
      }
    });
  }

  Future<void> _readReport() async {
    final current = ++ticket;
    final value = await maintenance.connectionReport(widget.project);
    final latest = await maintenance.connectionSettings(widget.project);
    if (mounted && current == ticket) {
      setState(() {
        report = value;
        setup = latest;
      });
    }
  }

  Future<void> _load() async {
    final value = await maintenance.connectionSettings(widget.project);
    final target = await widget.pools.s3Backups.settings(
      widget.project.connection,
    );
    final folder = await maintenance.defaultDirectory(
      widget.project.connection,
    );
    if (!mounted) return;
    setState(() {
      setup = value;
      destination = target;
      defaultPath = folder;
    });
    await _readReport();
  }

  Future<void> _run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = notice = null;
    });
    try {
      await fn();
    } on AddressPoolException catch (failure) {
      if (mounted) setState(() => error = failure.code);
    } catch (_) {
      if (mounted) setState(() => error = 'unknown');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _password(String title, {bool create = false}) =>
      showDialog<String>(
        context: context,
        builder: (_) => _OmniPoolSecretDialog(restore: !create, title: title),
      );

  Future<void> _save(bool enable) async {
    String? password;
    if (setup!.needsPassword) {
      password = await _password(s.omniConnectionLocalFolder, create: true);
      if (password == null || !mounted) return;
    }
    await maintenance.configureConnection(
      widget.project,
      enabled: enable,
      selection: selection,
      passphrase: password,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _s3() async {
    await showWalletPanel<void>(
      context: context,
      width: 640,
      builder: (_) => _OmniPoolS3Center(
        pools: widget.pools,
        projects: [widget.project],
        connection: widget.project.connection,
        selected: (widget.project.id, null),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _archive() async {
    final dir = await maintenance.selectBackupDirectory(
      s.omniConnectionHistoryFolder,
    );
    if (!mounted || dir == null) return;
    try {
      await maintenance.addHistoryDirectory(widget.project, dir);
    } on AddressPoolException catch (e) {
      if (e.code != 'history_password' && e.code != 'backup') rethrow;
      if (!mounted) return;
      final password = await _password(s.omniConnectionHistoryPassword);
      if (password == null || !mounted) return;
      await maintenance.addHistoryDirectory(
        widget.project,
        dir,
        password: password,
      );
    }
    if (mounted) setState(() => notice = s.omniConnectionArchiveDone);
  }

  @override
  Widget build(BuildContext context) {
    final data = setup;
    final target = destination;
    final currentReport = report;
    final theme = _omniDashboardTheme(context);
    final level = Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    final path = selection == null
        ? data?.directory
        : selection!['path'] as String? ?? defaultPath;
    final active = data?.enabled == true;
    return WalletPanel(
      theme: theme,
      title: '${widget.project.name} · ${s.omniConnectionManagement}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.omniConnectionScopeHint),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          if (error != null)
            Text(
              _omniRequestErrorText(s, error) ?? s.omniAutoFailed,
              style: TextStyle(color: theme.danger),
            ),
          if (notice != null) Text(notice!),
          if (data != null) ...[
            const SizedBox(height: 18),
            Text(s.omniConnectionLocalFolder, style: level),
            SelectableText(path ?? ''),
            if (data.preferredDirectory case final String preferred
                when selection == null) ...[
              Text(s.omniAutoBackupFallback),
              SelectableText(preferred),
            ],
            Wrap(
              spacing: 8,
              children: [
                if (!Platform.isAndroid)
                  TextButton.icon(
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: Text(s.omniAutoReselectDirectory),
                    onPressed: busy
                        ? null
                        : () => _run(() async {
                            final pick = await maintenance
                                .selectBackupDirectory(s.omniAutoDirectory);
                            if (pick != null && mounted) {
                              setState(() => selection = pick);
                            }
                          }),
                  ),
                if (path != defaultPath)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => selection = {}),
                    child: Text(s.omniConnectionDefaultFolder),
                  ),
              ],
            ),
            if (data.needsPassword || data.usesS3Key)
              Text(
                data.usesS3Key
                    ? s.omniConnectionUsesS3Key
                    : s.omniConnectionLocalPassword,
              ),
            const Divider(height: 26),
            if (target != null) ...[
              Text(s.omniS3Destination, style: level),
              SelectableText(
                '${target.endpoint}/${target.bucket}/${target.prefix}',
              ),
              Text(s.omniConnectionS3Backfill),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.cloud_outlined, size: 18),
                label: Text(
                  target == null
                      ? s.omniConnectionS3Optional
                      : s.omniS3Configure,
                ),
                onPressed: busy ? null : () => _run(_s3),
              ),
            ),
            const Divider(height: 26),
            if (active) Text(s.omniConnectionManaged, style: level),
            Text(s.omniConnectionActiveHint),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!active || selection != null)
                  FilledButton.icon(
                    key: const ValueKey('omni-connection-enable'),
                    icon: const Icon(Icons.autorenew, size: 18),
                    label: Text(
                      active
                          ? s.omniConnectionSave
                          : s.omniConnectionSaveEnable,
                    ),
                    onPressed: busy ? null : () => _run(() => _save(true)),
                  ),
                if (active)
                  OutlinedButton(
                    onPressed: busy ? null : () => _run(() => _save(false)),
                    child: Text(s.omniConnectionPause),
                  ),
              ],
            ),
            if (currentReport != null) ...[
              const Divider(height: 26),
              Text(
                '${s.omniConnectionVerified} ${currentReport.verified}   ·   ${s.omniConnectionPending} ${currentReport.pending}',
              ),
              for (final item in currentReport.directoryIssues.entries)
                Text(
                  '${item.key} · ${_omniRequestErrorText(s, item.value) ?? s.omniAutoFailed}',
                  style: TextStyle(color: theme.danger),
                ),
              for (final e in currentReport.issues.entries)
                Text(
                  '${e.key} · ${_omniRequestErrorText(s, e.value) ?? s.omniAutoFailed}',
                  style: TextStyle(color: theme.danger),
                ),
            ],
            Wrap(
              spacing: 8,
              children: [
                if (!Platform.isAndroid)
                  TextButton.icon(
                    icon: const Icon(Icons.folder_copy_outlined, size: 17),
                    label: Text(s.omniConnectionHistoryFolder),
                    onPressed: busy ? null : () => _run(_archive),
                  ),
                if (target != null &&
                    currentReport?.issues.values.contains('s3_recovery') ==
                        true)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _run(() async {
                            final key = await _password(s.omniS3RecoveryKey);
                            if (key != null) {
                              await maintenance.unlockHistory(
                                widget.project,
                                key,
                              );
                              if (mounted) {
                                setState(
                                  () => notice = s.omniConnectionRecoveryReady,
                                );
                              }
                            }
                          }),
                    child: Text(s.omniConnectionUnlock),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
