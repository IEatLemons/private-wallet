part of '../main.dart';

String _omniUploadStageName(
  AppLocalizations strings,
  OmniPoolUploadStage stage,
) => switch (stage) {
  OmniPoolUploadStage.localBatch => strings.omniPoolCheckLocalBatch,
  OmniPoolUploadStage.remoteCheck => strings.omniPoolCheckRemoteBatch,
  OmniPoolUploadStage.send => strings.omniPoolSendBatch,
  OmniPoolUploadStage.confirmAfterDisconnect => strings.omniPoolRecheckReceipt,
  OmniPoolUploadStage.saveReceipt => strings.omniPoolSaveReceipt,
  OmniPoolUploadStage.inventory => strings.omniPoolSync,
};

String? _omniRequestErrorText(AppLocalizations strings, Object? code) =>
    switch (code) {
      'batch_conflict' => strings.omniPoolBatchConflict,
      'address_reserved' => strings.omniPoolAddressReserved,
      'address_issued' => strings.omniPoolAddressIssued,
      'address_in_inventory' => strings.omniPoolAddressInInventory,
      'invalid_batch' => strings.omniPoolInvalidBatch,
      'replay' => strings.omniPoolReplayError,
      'device_auth' => strings.omniWireDeviceAuth,
      'endpoint' => strings.omniWireEndpoint,
      'redirect' => strings.omniWireRedirect,
      'service_unavailable' => strings.omniWireUnavailable,
      'refill_expired' => strings.omniWireRefillExpired,
      'refill_changed' => strings.omniWireRefillChanged,
      'refill_missing' => strings.omniWireRefillMissing,
      'refill_mismatch' => strings.omniWireRefillMismatch,
      'refill_managed' => strings.omniAutoManaged,
      'health_scope' => strings.omniAutoHealthScope,
      'health_inventory' => strings.omniAutoHealthInventory,
      'health_capability' => strings.omniAutoHealthCapability,
      'health_policy' => strings.omniAutoHealthPolicy,
      'health_heartbeat' => strings.omniAutoHealthHeartbeat,
      'backup_directory' => strings.omniAutoDirectoryUnavailable,
      'local_backup_setup' => strings.omniAutoLocalBackupRequired,
      's3_settings' => strings.omniS3SettingsError,
      's3_access' => strings.omniS3AccessError,
      's3_unavailable' => strings.omniS3Unavailable,
      's3_timeout' => strings.omniS3Timeout,
      's3_invalid' => strings.omniS3Invalid,
      's3_recovery' => strings.omniConnectionNeedsKey,
      'history_directory' => strings.omniConnectionHistoryAccess,
      'history_password' => strings.omniConnectionHistoryPassword,
      'history_conflict' => strings.omniConnectionHistoryConflict,
      's3_read_only' => strings.omniConnectionReadOnly,
      'rejected' => strings.omniPoolRequestRejected,
      _ => null,
    };

class _OmniPoolSyncLogPanel extends StatefulWidget {
  const _OmniPoolSyncLogPanel({
    required this.pools,
    required this.connection,
    required this.platform,
  });

  final OmniAddressPools pools;
  final OmniPoolConnection connection;
  final String platform;

  @override
  State<_OmniPoolSyncLogPanel> createState() => _OmniPoolSyncLogPanelState();
}

class _OmniPoolSyncLogPanelState extends State<_OmniPoolSyncLogPanel> {
  static const _pageSize = 20;
  final _cursors = <int>[0x7fffffffffffffff];
  late Future<List<Map<String, Object?>>> _runs = _readRuns();
  Map<String, Object?>? _selected;
  Future<List<Map<String, Object?>>>? _events;
  bool _copied = false;

  AppLocalizations get strings => AppLocalizations.of(context);

  Future<List<Map<String, Object?>>> _readRuns() => widget.pools.syncLogRuns(
    widget.connection,
    widget.platform,
    before: _cursors.last,
  );

  void _select(Map<String, Object?> run) => setState(() {
    _selected = run;
    _copied = false;
    _events = widget.pools.syncLogEvents(
      widget.connection,
      widget.platform,
      run['id'] as int,
    );
  });

  String _outcome(Object? value) => switch (value) {
    'succeeded' => strings.omniPoolLogSucceeded,
    'failed' => strings.omniFailed,
    'interrupted' => strings.omniPoolLogInterrupted,
    _ => strings.omniPoolLogRunning,
  };

  String _operation(Object? value) => switch (value) {
    'backup_history' => strings.omniConnectionHistory,
    'maintenance' => strings.omniAutoTitle,
    'upload' => strings.omniPoolUpload,
    'inventory_overview' => strings.omniDirectoryRefresh,
    _ => strings.omniPoolSync,
  };

  String _error(Object? code) =>
      _omniRequestErrorText(strings, code) ??
      switch (code) {
        'timeout' => strings.omniPoolRequestTimeout,
        'batch_missing' => strings.omniPoolLogBatchMissing,
        'network' => strings.omniPoolNetworkError,
        'access' => strings.omniPoolAccessError,
        'backup_required' => strings.omniPoolNeedsBackup,
        'binding' ||
        'signature' ||
        'response' => strings.omniPoolVerificationError,
        _ => strings.omniPoolError,
      };

  String _localTime(Object? value) {
    final date = DateTime.tryParse(value as String? ?? '')?.toLocal();
    if (date == null) return '—';
    return date.toIso8601String().split('.').first.replaceFirst('T', ' ');
  }

  Widget _runList() => FutureBuilder<List<Map<String, Object?>>>(
    future: _runs,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Text(strings.omniPoolLogReadError);
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final rows = snapshot.requireData;
      if (rows.isEmpty) return Text(strings.omniPoolLogEmpty);
      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: rows.length.clamp(0, _pageSize),
              itemBuilder: (context, index) {
                final run = rows[index];
                return ListTile(
                  title: Text(
                    '${_operation(run['operation'])} · ${_outcome(run['outcome'])}',
                  ),
                  subtitle: Text(
                    [
                      _localTime(run['started_at']),
                      if (run['elapsed_ms'] case final int elapsed)
                        '$elapsed ms',
                      if (run['batch_id'] case final String batch)
                        batch.substring(0, batch.length.clamp(0, 12)),
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _select(run),
                );
              },
            ),
          ),
          _WalletPageButtons(
            previous: _cursors.length > 1
                ? () => setState(() {
                    _cursors.removeLast();
                    _runs = _readRuns();
                  })
                : null,
            next: rows.length > _pageSize
                ? () => setState(() {
                    _cursors.add(rows[_pageSize - 1]['id'] as int);
                    _runs = _readRuns();
                  })
                : null,
          ),
        ],
      );
    },
  );

  String _eventText(Map<String, Object?> event) {
    final chain = (event['chain'] as String?)?.toUpperCase();
    final stage = OmniPoolUploadStage.values
        .where((stage) => stage.name == event['stage'])
        .firstOrNull;
    final count = event['count'] as int?;
    final eventText = switch (event['type']) {
      'stage' when stage != null => _omniUploadStageName(strings, stage),
      'batch' => strings.omniPoolBatchAddressCount(count ?? 0),
      'inventory' => [
        '${strings.omniPoolAvailable} ${event['available']}',
        '${strings.omniPoolAllocated} ${event['allocated']}',
        '${strings.omniPoolThreshold} ${event['threshold']}',
      ].join(' · '),
      'page' => strings.omniPoolLogPage(event['page'] as int, count ?? 0),
      'snapshot' => strings.omniPoolLogSnapshot(count ?? 0),
      'automatic_restore' => strings.omniConnectionRestored,
      'automatic_seed' => strings.omniAutoSeedCreated,
      'automatic_generated' =>
        '${strings.omniPoolGenerate} · ${strings.omniPoolBatchAddressCount(count ?? 0)}',
      'automatic_backup' => strings.omniAutoBackupVerified,
      'automatic_backup_fallback' => strings.omniAutoBackupFallback,
      's3_backup_verified' => strings.omniS3Verified,
      's3_backup_started' => strings.omniS3Started,
      's3_ciphertext_verified' => strings.omniS3CiphertextVerified,
      'automatic_sync_pending' => strings.omniAutoSyncPending,
      'maintenance_status' => _omniMaintenanceLabel(
        strings,
        event['status'] as String? ?? '',
      ),
      'refill_decision' => switch (event['reason']) {
        'policy_disabled' => strings.omniAutoChainPolicyDisabled,
        'disabled_or_not_required' => strings.omniAutoChainNotRequired,
        'busy' => strings.omniAutoLeaseBusy,
        'wallet_not_ready' => strings.omniAutoWalletNotReady,
        'healthy' => strings.omniAutoStockHealthy,
        'target_reached' => strings.omniAutoTargetReached,
        _ => strings.omniAutoFailed,
      },
      'request' =>
        '${strings.omniPoolLogRequest} ${event['method']} ${event['endpoint']}',
      'response' => [
        '${event['method']} ${event['endpoint']}',
        if (event['http_status'] case final int status) 'HTTP $status',
        if (event['elapsed_ms'] case final int elapsed) '$elapsed ms',
        if (event['error_code'] case final String error) _error(error),
      ].join(' · '),
      _ => '${event['type']}',
    };
    return [
      [?chain, eventText].join(' · '),
      if (event['request_id'] case final String id)
        strings.omniPoolRequestId(id),
    ].join('\n');
  }

  Widget _detail(
    Map<String, Object?> run,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _events,
    builder: (context, snapshot) {
      final rows = snapshot.data;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => setState(() => _selected = null),
                icon: const Icon(Icons.arrow_back),
                label: Text(strings.omniPoolSyncLogs),
              ),
              TextButton.icon(
                onPressed: rows == null
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text: const JsonEncoder.withIndent('  ').convert({
                              'server': widget.connection.origin.origin,
                              'platform': widget.platform,
                              'run': run,
                              'events': rows,
                            }),
                          ),
                        );
                        if (mounted && _selected == run) {
                          setState(() => _copied = true);
                        }
                      },
                icon: const Icon(Icons.copy),
                label: Text(
                  _copied ? strings.omniPoolLogCopied : strings.omniPoolLogCopy,
                ),
              ),
            ],
          ),
          Text('${_operation(run['operation'])} · ${_outcome(run['outcome'])}'),
          Text(_localTime(run['started_at'])),
          if (run['batch_id'] case final String batch)
            SelectableText(strings.omniPoolBatchId(batch)),
          if (run['error_code'] case final String error) Text(_error(error)),
          const Divider(),
          Expanded(
            child: snapshot.hasError
                ? Text(strings.omniPoolLogReadError)
                : rows == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const Divider(height: 16),
                    itemBuilder: (_, index) {
                      final event = rows[index];
                      return SelectableText(
                        "${_localTime(event['at'])}\n${_eventText(event)}",
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => WalletPanel(
    theme: Theme.of(context).brightness == Brightness.dark
        ? WalletTheme.dark
        : WalletTheme.light,
    title: strings.omniPoolSyncLogs,
    scrollBody: false,
    expandBody: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${widget.connection.origin.host} · ${widget.platform}'),
        const SizedBox(height: 12),
        Expanded(child: _selected == null ? _runList() : _detail(_selected!)),
      ],
    ),
  );
}
