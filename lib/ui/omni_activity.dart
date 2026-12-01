part of '../main.dart';

class _OmniActivity extends StatefulWidget {
  const _OmniActivity({required this.pools});

  final OmniAddressPools pools;

  @override
  State<_OmniActivity> createState() => _OmniActivityState();
}

class _OmniActivityState extends State<_OmniActivity> {
  List<({OmniPoolProject project, OmniPoolPlatform platform})> scopes = [];
  int? selection;
  int request = 0;
  bool loading = false, unavailable = false;
  List<Map<String, Object?>> deposits = [], logs = [];

  @override
  void initState() {
    super.initState();
    unawaited(_loadDirectory());
  }

  Future<void> _loadDirectory() async {
    try {
      final projects = await widget.pools.projects();
      if (!mounted) return;
      setState(() {
        scopes = [
          for (final project in projects.where((p) => !p.archived))
            for (final platform in {
              for (final p in project.platforms) p.code: p,
              for (final p in project.businessPlatforms) p.code: p,
            }.values)
              (project: project, platform: platform),
        ];
        unavailable = false;
      });
    } catch (_) {
      if (mounted) setState(() => unavailable = true);
    }
  }

  Future<void> _select(int? index) async {
    final ticket = ++request;
    setState(() {
      selection = index;
      deposits = [];
      logs = [];
      loading = index != null;
      unavailable = false;
    });
    if (index == null) return;
    final scope = scopes[index];
    Future<void> load(Future<void> Function() operation) async {
      try {
        await operation();
      } catch (_) {
        if (mounted && ticket == request) setState(() => unavailable = true);
      }
    }

    await Future.wait([
      load(() async {
        final rows = await widget.pools.syncLogRuns(
          scope.project.connection,
          scope.platform.code,
        );
        if (mounted && ticket == request) setState(() => logs = rows);
      }),
      if (scope.platform case final OmniDeviceGrant granted
          when granted.has(OmniDevicePermission.deposits))
        load(() async {
          final page = await widget.pools.deviceRecords(
            scope.project.connection,
            granted,
            OmniDevicePermission.deposits,
          );
          if (mounted && ticket == request) {
            setState(() => deposits = page.rows);
          }
        }),
    ]);
    if (mounted && ticket == request) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    if (scopes.isEmpty && !unavailable) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: selection,
                isExpanded: true,
                decoration: InputDecoration(labelText: s.omniPoolTitle),
                items: [
                  for (final (index, scope) in scopes.indexed)
                    DropdownMenuItem(
                      value: index,
                      child: Text(
                        '${scope.project.name} / ${scope.platform.name}',
                      ),
                    ),
                ],
                onChanged: _select,
              ),
            ),
            IconButton(
              tooltip: s.msgRefreshAssets,
              onPressed: loading
                  ? null
                  : () async {
                      if (selection == null) {
                        await _loadDirectory();
                      } else {
                        await _select(selection);
                      }
                    },
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (loading) const LinearProgressIndicator(),
        if (unavailable) Text(s.omniPoolError),
        if (selection != null &&
            !loading &&
            !unavailable &&
            deposits.isEmpty &&
            logs.isEmpty)
          Text(_ft(context, 'empty')),
        if (deposits.isNotEmpty)
          Text(
            s.omniDeviceDeposits,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        for (final row in deposits)
          Card(
            child: ListTile(
              title: Text(
                '${row['amount']} · ${(row['chain'] as String).toUpperCase()}',
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(row['address'] as String),
                  Text('${row['status']} · ${row['created_at']}'),
                  _TransactionLink(
                    network: row['chain'] == 'tron'
                        ? tronMainnetNetwork
                        : bnbSmartChainNetwork,
                    hash: row['tx_hash'] as String,
                  ),
                ],
              ),
            ),
          ),
        if (logs.isNotEmpty)
          Text(
            s.omniPoolSyncLogs,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        for (final row in logs.take(10))
          ListTile(
            title: Text(
              row['operation'] == 'maintenance'
                  ? s.omniAutoTitle
                  : row['operation'] == 'upload'
                  ? s.omniPoolUpload
                  : s.omniPoolSync,
            ),
            subtitle: Text(row['started_at']?.toString() ?? '—'),
            trailing: Text(switch (row['outcome']) {
              'succeeded' => s.omniPoolLogSucceeded,
              'failed' => s.omniFailed,
              'interrupted' => s.omniPoolLogInterrupted,
              _ => s.omniPoolLogRunning,
            }),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
