part of '../main.dart';

String _devicePermissionLabel(
  AppLocalizations s,
  OmniDevicePermission permission,
) => switch (permission) {
  OmniDevicePermission.platform => s.omniDevicePlatformInfo,
  OmniDevicePermission.deposits => s.omniDeviceDeposits,
  OmniDevicePermission.callbacks => s.omniDeviceCallbacks,
  OmniDevicePermission.retry => s.omniDeviceRetry,
  OmniDevicePermission.addressPool => s.omniPoolTitle,
};

String _deviceError(AppLocalizations s, Object error) {
  if (error is! AddressPoolException) return s.omniPoolError;
  return switch (error.code) {
    'access' => s.omniPoolAccessError,
    'network' => s.omniPoolNetworkError,
    'signature' || 'response' => s.omniPoolVerificationError,
    'deposit_missing' => s.omniDeviceDepositMissing,
    'callback_conflict' => s.omniDeviceCallbackConflict,
    _ => _omniRequestErrorText(s, error.code) ?? s.omniPoolError,
  };
}

class _OmniDeviceManagementPanel extends StatefulWidget {
  const _OmniDeviceManagementPanel({
    required this.pools,
    required this.project,
    this.initialPlatform,
  });
  final OmniAddressPools pools;
  final OmniPoolProject project;
  final String? initialPlatform;

  @override
  State<_OmniDeviceManagementPanel> createState() =>
      _OmniDeviceManagementPanelState();
}

class _OmniDeviceManagementPanelState
    extends State<_OmniDeviceManagementPanel> {
  List<OmniDeviceGrant> _grants = [];
  String? _code;
  String _retryTx = '';
  OmniDevicePermission? _permission;
  Object? _error;
  Timer? _timer;
  bool _loading = true, _refreshing = false;
  int _revision = 0;

  OmniDeviceGrant? get _grant =>
      _grants.where((g) => g.code == _code).firstOrNull;

  @override
  void initState() {
    super.initState();
    _code = widget.initialPlatform;
    unawaited(_discover());
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _discover());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _discover({bool reload = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final p = await widget.pools.refreshProject(widget.project);
      if (p.archived) throw const AddressPoolException('access');
      if (p.status == OmniPoolProjectStatus.unavailable) {
        throw AddressPoolException(p.failure ?? 'network');
      }
      if (p.supportsDeviceManagement == false) {
        throw const AddressPoolException('endpoint');
      }
      if (!mounted) return;
      setState(() {
        _error = null;
        _grants = p.businessPlatforms;
        if (_grant == null || !_grant!.has(OmniDevicePermission.retry)) {
          _retryTx = '';
        }
        _code = _grant?.code ?? _grants.firstOrNull?.code;
        if (_grant?.business.contains(_permission) != true) {
          _permission = _grant?.business.firstOrNull;
        }
        if (reload) _revision++;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _grants = [];
        });
      }
    } finally {
      _refreshing = false;
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context),
        grant = _grant,
        permission = _permission;
    return WalletPanel(
      theme: Theme.of(context).brightness == Brightness.dark
          ? WalletTheme.dark
          : WalletTheme.light,
      title: s.omniDeviceBusiness,
      subtitle: widget.project.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (_grants.length > 1)
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(_code),
                    initialValue: _code,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.omniPoolPlatform),
                    items: [
                      for (final g in _grants)
                        DropdownMenuItem(
                          value: g.code,
                          child: Text('${g.name} · ${g.code}'),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _code = value;
                      _retryTx = '';
                      _permission = _grant?.business.firstOrNull;
                    }),
                  ),
                )
              else
                Expanded(
                  child: Text(
                    grant == null ? '' : '${grant.name} · ${grant.code}',
                  ),
                ),
              IconButton(
                tooltip: MaterialLocalizations.of(
                  context,
                ).refreshIndicatorSemanticLabel,
                icon: const Icon(Icons.refresh),
                onPressed: () => _discover(reload: true),
              ),
            ],
          ),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            Text(_deviceError(s, _error!))
          else if (grant == null || permission == null)
            Text(s.omniDeviceNoGrants)
          else ...[
            if (grant.business.length > 1)
              Wrap(
                spacing: 8,
                children: [
                  for (final p in grant.business)
                    ChoiceChip(
                      label: Text(_devicePermissionLabel(s, p)),
                      selected: p == permission,
                      onSelected: (_) => setState(() => _permission = p),
                    ),
                ],
              )
            else
              Text(
                _devicePermissionLabel(s, permission),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            const SizedBox(height: 12),
            if (permission == OmniDevicePermission.retry)
              _OmniCallbackRetryForm(
                key: ValueKey(grant.code),
                initialTx: _retryTx,
                pools: widget.pools,
                connection: widget.project.connection,
                grant: grant,
                onDenied: _discover,
              )
            else
              _OmniDeviceReadView(
                key: ValueKey((grant.code, permission, _revision)),
                pools: widget.pools,
                connection: widget.project.connection,
                grant: grant,
                permission: permission,
                onRetry: grant.has(OmniDevicePermission.retry)
                    ? (tx) => setState(() {
                        _retryTx = tx;
                        _permission = OmniDevicePermission.retry;
                      })
                    : null,
                onDenied: _discover,
              ),
          ],
        ],
      ),
    );
  }
}

class _OmniDeviceReadView extends StatefulWidget {
  const _OmniDeviceReadView({
    super.key,
    required this.pools,
    required this.connection,
    required this.grant,
    required this.permission,
    required this.onRetry,
    required this.onDenied,
  });
  final OmniAddressPools pools;
  final OmniPoolConnection connection;
  final OmniDeviceGrant grant;
  final OmniDevicePermission permission;
  final ValueChanged<String>? onRetry;
  final VoidCallback onDenied;

  @override
  State<_OmniDeviceReadView> createState() => _OmniDeviceReadViewState();
}

class _OmniDeviceReadViewState extends State<_OmniDeviceReadView> {
  final _tx = TextEditingController(), _address = TextEditingController();
  String _chain = '', _status = '';
  var _filters = (tx: '', address: '', chain: '', status: '');
  bool _busy = true;
  int _page = 1;
  OmniDevicePlatformInfo? _info;
  OmniDevicePage? _records;
  Object? _error;
  bool get _deposits => widget.permission == OmniDevicePermission.deposits;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _tx.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _busy = true;
      _error = null;
      _records = null;
      _info = null;
    });
    try {
      if (widget.permission == OmniDevicePermission.platform) {
        _info = await widget.pools.devicePlatformInfo(
          widget.connection,
          widget.grant,
        );
      } else {
        _records = await widget.pools.deviceRecords(
          widget.connection,
          widget.grant,
          widget.permission,
          page: page,
          txHash: _filters.tx,
          chain: _filters.chain,
          address: _filters.address,
          status: _filters.status,
        );
      }
      _page = page;
    } catch (error) {
      _error = error;
      if (mounted &&
          error is AddressPoolException &&
          {'access', 'device_auth'}.contains(error.code)) {
        widget.onDenied();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _search() {
    _filters = (
      tx: _tx.text,
      address: _address.text,
      chain: _chain,
      status: _status,
    );
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final records = _records, info = _info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.permission != OmniDevicePermission.platform) ...[
          TextField(
            controller: _tx,
            maxLength: 255,
            decoration: InputDecoration(
              counterText: '',
              labelText: s.omniDeviceTxHash,
            ),
            onSubmitted: _busy ? null : (_) => _search(),
          ),
          if (_deposits)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(s.omniDeviceFilters),
              children: [
                TextField(
                  controller: _address,
                  maxLength: 255,
                  decoration: InputDecoration(
                    counterText: '',
                    labelText: s.omniDashboardAddress,
                  ),
                ),
                Wrap(
                  spacing: 16,
                  children: [
                    DropdownButton<String>(
                      value: _chain,
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(s.omniPoolAllChains),
                        ),
                        for (final c in ['bsc', 'tron'])
                          DropdownMenuItem(
                            value: c,
                            child: Text(c.toUpperCase()),
                          ),
                      ],
                      onChanged: (c) => setState(() => _chain = c ?? ''),
                    ),
                    DropdownButton<String>(
                      value: _status,
                      items: [
                        for (final status in [
                          '',
                          'detected',
                          'confirming',
                          'success',
                        ])
                          DropdownMenuItem(
                            value: status,
                            child: Text(
                              s.omniDeviceStatus(
                                status.isEmpty ? 'all' : status,
                              ),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? ''),
                    ),
                  ],
                ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: _busy ? null : _search,
              icon: const Icon(Icons.search),
              label: Text(s.omniDeviceSearch),
            ),
          ),
        ],
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(_deviceError(s, _error!)),
        if (info != null) ...[
          Text(
            '${s.msgStatus} · ${s.omniDeviceStatus(info.enabled ? 'enabled' : 'disabled')}',
          ),
          if (info.paused) Text(s.omniDeviceStatus('paused')),
          Text(
            '${s.omniDeviceAddressMode} · ${_statusText(s, info.addressMode)}',
          ),
        ],
        if (records != null) ...[
          if (records.rows.isEmpty) Text(s.omniDeviceNoRecords),
          for (final row in records.rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  Text(
                    _deposits
                        ? "${row['chain'].toString().toUpperCase()} · ${row['amount']} · ${_statusText(s, row['status'])}"
                        : "${row['event_type']} · ${_statusText(s, row['push_status'])}${row['http_status'] == 0 ? '' : " · HTTP ${row['http_status']}"}",
                  ),
                  SelectableText(
                    (row[_deposits ? 'tx_hash' : 'ref_id'] as String),
                  ),
                  if (_deposits) ...[
                    SelectableText(row['address'] as String),
                    Text(
                      "${s.omniDeviceConfirmations} ${row['confirmations']} · ${s.omniDeviceCallback} ${_statusText(s, row['callback_status'])}",
                    ),
                  ],
                  Text(row['created_at'] as String),
                  if (widget.onRetry != null &&
                      (_deposits || row['ref_type'] == 'deposit'))
                    TextButton(
                      onPressed: () => widget.onRetry!(
                        row[_deposits ? 'tx_hash' : 'ref_id'] as String,
                      ),
                      child: Text(s.omniDeviceRetry),
                    ),
                ],
              ),
            ),
          if (_page > 1 || records.total > omniDevicePageSize)
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                IconButton(
                  tooltip: s.omniPreviousPage,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _page > 1 ? () => _load(page: _page - 1) : null,
                ),
                Text(
                  '$_page / ${(records.total / omniDevicePageSize).ceil().clamp(1, 1 << 30)}',
                ),
                IconButton(
                  tooltip: s.omniNextPage,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _page * omniDevicePageSize < records.total
                      ? () => _load(page: _page + 1)
                      : null,
                ),
              ],
            ),
        ],
      ],
    );
  }

  String _statusText(AppLocalizations s, Object? value) {
    final code = value as String;
    final label = s.omniDeviceStatus(code);
    return label == '—' && code.isNotEmpty ? code : label;
  }
}

class _OmniCallbackRetryForm extends StatefulWidget {
  const _OmniCallbackRetryForm({
    super.key,
    required this.initialTx,
    required this.pools,
    required this.connection,
    required this.grant,
    required this.onDenied,
  });
  final OmniAddressPools pools;
  final OmniPoolConnection connection;
  final OmniDeviceGrant grant;
  final String initialTx;
  final VoidCallback onDenied;
  @override
  State<_OmniCallbackRetryForm> createState() => _OmniCallbackRetryFormState();
}

class _OmniCallbackRetryFormState extends State<_OmniCallbackRetryForm> {
  late final _tx = TextEditingController(text: widget.initialTx);
  bool _busy = false, _sending = false;
  String? _message;

  @override
  void dispose() {
    _tx.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final s = AppLocalizations.of(context), tx = _tx.text.trim();
    final grant = widget.grant;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final previous = await widget.pools.callbackAttempt(
        widget.connection,
        grant.code,
        tx,
      );
      if (!mounted) return;
      if (previous?.state == OmniCallbackState.success) {
        _message = s.omniDeviceStatus('delivered');
        return;
      }
      final resume = previous != null && !previous.finished;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(resume ? s.omniDeviceResume : s.omniDeviceRetry),
          content: Text(
            '${grant.name} · ${grant.code}\n$tx\n\n${resume ? s.omniDeviceResumeHint : s.omniDeviceRetryHint}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(resume ? s.omniDeviceResume : s.omniDeviceRetry),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
      setState(() => _sending = true);
      final result = await widget.pools.retryDeviceCallback(
        widget.connection,
        grant,
        tx,
        repeatFailedKey: previous?.state == OmniCallbackState.failed
            ? previous!.key
            : null,
      );
      _message = result.state == OmniCallbackState.unknown
          ? s.omniDeviceUncertain
          : [
              s.omniDeviceStatus(
                result.state == OmniCallbackState.success
                    ? 'delivered'
                    : 'failed',
              ),
              if (result.httpStatus != null) 'HTTP ${result.httpStatus}',
            ].join(' · ');
    } catch (error) {
      if (!mounted) return;
      _message = _deviceError(s, error);
      if (error is AddressPoolException) {
        if (error.uploadReceiptUncertain) {
          _message = '$_message ${s.omniDeviceUncertain}';
        }
        if ({'access', 'device_auth'}.contains(error.code)) widget.onDenied();
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _tx,
          enabled: !_busy,
          maxLength: 255,
          decoration: InputDecoration(
            counterText: '',
            labelText: s.omniDeviceTxHash,
          ),
          onChanged: (_) => setState(() => _message = null),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _busy || _tx.text.trim().isEmpty ? null : _submit,
          child: Text(s.omniDeviceRetry),
        ),
        if (_sending) const LinearProgressIndicator(),
        if (_message != null) SelectableText(_message!),
      ],
    );
  }
}
