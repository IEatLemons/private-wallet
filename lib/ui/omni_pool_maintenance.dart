part of '../main.dart';

String _omniMaintenanceLabel(AppLocalizations strings, String code) =>
    switch (code) {
      'ready' => strings.omniAutoReady,
      'backup_required' => strings.omniPoolNeedsBackup,
      'unsupported' => strings.omniAutoUnsupported,
      'error' => strings.omniAutoFailed,
      _ => strings.omniAutoMonitoring,
    };

class _OmniPoolMaintenanceCard extends StatefulWidget {
  const _OmniPoolMaintenanceCard({
    required this.pools,
    required this.connection,
    required this.platform,
    required this.hasSeed,
    required this.onRefresh,
    super.key,
  });
  final OmniAddressPools pools;
  final OmniPoolConnection connection;
  final String platform;
  final bool hasSeed;
  final Future<void> Function() onRefresh;
  @override
  State<_OmniPoolMaintenanceCard> createState() =>
      _OmniPoolMaintenanceCardState();
}

class _OmniPoolMaintenanceCardState extends State<_OmniPoolMaintenanceCard> {
  OmniPoolAutomaticMaintenance get controller => widget.pools.maintenance;
  OmniPoolAutomaticSettings settings = const OmniPoolAutomaticSettings();
  bool busy = false;
  bool failed = false;
  AppLocalizations get strings => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
    unawaited(_reload());
  }

  @override
  void dispose() {
    controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    unawaited(_reload());
  }

  Future<void> _reload() async {
    try {
      final next = await controller.settings(
        widget.connection,
        widget.platform,
      );
      if (mounted) setState(() => settings = next);
      if (mounted) await widget.onRefresh();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await action();
      await _reload();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _configure() async {
    if (settings.enabled) {
      await controller.configure(
        widget.connection,
        widget.platform,
        enabled: false,
      );
      return;
    }
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _OmniPoolSecretDialog(restore: false),
    );
    if (password == null || !mounted) return;
    final selection = await controller.selectBackupDirectory(
      strings.omniAutoDirectory,
    );
    if (selection == null || !mounted) return;
    await controller.configure(
      widget.connection,
      widget.platform,
      enabled: true,
      directory: selection['path'] as String,
      directoryBookmark: selection['bookmark'] as String,
      passphrase: password,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.status(widget.connection, widget.platform);
    final label = _omniMaintenanceLabel(strings, state.code);
    final mode = settings.enabled
        ? strings.omniAutoEnabled
        : strings.omniAutoMonitoring;
    return WalletCard(
      theme: _omniDashboardTheme(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.omniAutoTitle,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(strings.omniAutoDescription),
          const SizedBox(height: 8),
          Text(mode == label ? mode : '$mode · $label'),
          if (state.checkedAt case final checked?)
            Text(
              '${strings.omniAutoLastCheck} ${DateFormat.yMd(strings.localeName).add_Hms().format(checked.toLocal())}',
            ),
          if (settings.directory.isNotEmpty)
            Text('${strings.omniAutoDirectory}: ${settings.directory}'),
          const SizedBox(height: 8),
          Text(strings.omniAutoKeychain),
          if (failed)
            Text(
              strings.omniAutoFailed,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: busy || !widget.hasSeed
                    ? null
                    : () => _run(_configure),
                icon: Icon(
                  settings.enabled
                      ? Icons.pause_circle_outline
                      : Icons.autorenew,
                  size: 18,
                ),
                label: Text(
                  settings.enabled
                      ? strings.omniAutoDisable
                      : strings.omniAutoConfigure,
                ),
              ),
              if (settings.enabled)
                OutlinedButton.icon(
                  key: const ValueKey('omni-reselect-backup-directory'),
                  onPressed: busy
                      ? null
                      : () => _run(() async {
                          final selection = await controller
                              .selectBackupDirectory(strings.omniAutoDirectory);
                          if (selection != null && mounted) {
                            await controller.changeBackupDirectory(
                              widget.connection,
                              widget.platform,
                              selection,
                            );
                          }
                        }),
                  icon: const Icon(Icons.folder_open),
                  label: Text(strings.omniAutoReselectDirectory),
                ),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => _run(() => controller.checkNow(force: true)),
                icon: const Icon(Icons.health_and_safety_outlined, size: 18),
                label: Text(strings.omniAutoCheck),
              ),
            ],
          ),
          if (busy) const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    );
  }
}
