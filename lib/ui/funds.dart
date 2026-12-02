part of '../main.dart';

String _ft(BuildContext context, String key) =>
    AppLocalizations.of(context).fundsText(key);
String _fundError(BuildContext context, Object e) {
  if (e is WalletProtectedException) return _protectionError(context, e);
  if (e is FundsException) return _ft(context, e.code);
  if (e is WalletInputException) return tr(context, e.code, e.arguments);
  return _ft(context, 'error');
}

String _fundReason(BuildContext context, String code) {
  final label = _ft(context, code);
  if (label != '—') return label;
  final message = MessageCode.values.where((m) => m.name == code).firstOrNull;
  if (message == null) return _ft(context, 'error');
  try {
    return tr(context, message);
  } catch (_) {
    return _ft(context, 'error');
  }
}

String _fundAmount(BigInt units, int decimals) =>
    formatNativeAmount(units, decimals, displayDecimals: decimals);

WalletTheme _fundTheme(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? WalletTheme.dark
    : WalletTheme.light;

RoundedRectangleBorder _fundDialogShape(BuildContext context) =>
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _fundTheme(context).border),
    );

class _FundField {
  const _FundField(
    this.id,
    this.label, {
    this.value = '',
    this.options,
    this.lines = 1,
    this.secret = false,
  });
  final String id, label, value;
  final List<(String, String)>? options;
  final int lines;
  final bool secret;
}

class _FundForm extends StatefulWidget {
  const _FundForm({
    required this.title,
    required this.fields,
    required this.save,
    this.note,
    this.submitLabel,
  });
  final String title;
  final List<_FundField> fields;
  final String? note, submitLabel;
  final Future<void> Function(Map<String, String>) save;
  @override
  State<_FundForm> createState() => _FundFormState();
}

class _FundFormState extends State<_FundForm> {
  late final controllers = {
    for (final f in widget.fields) f.id: TextEditingController(text: f.value),
  };
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: _fundTheme(context).surface,
    shape: _fundDialogShape(context),
    title: Text(widget.title),
    content: SizedBox(
      width: 680,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (busy) const LinearProgressIndicator(),
            if (widget.note != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(widget.note!),
              ),
            for (final f in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: f.options == null
                    ? TextField(
                        key: ValueKey('fund-field-${f.id}'),
                        controller: controllers[f.id],
                        obscureText: f.secret,
                        maxLines: f.lines,
                        minLines: f.lines > 1 ? 4 : 1,
                        enabled: !busy,
                        decoration: InputDecoration(
                          labelText: f.label,
                          border: const OutlineInputBorder(),
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        key: ValueKey('fund-field-${f.id}'),
                        initialValue: controllers[f.id]!.text,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: f.label,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          if (!f.options!.any(
                            (e) => e.$1 == controllers[f.id]!.text,
                          ))
                            DropdownMenuItem(
                              value: controllers[f.id]!.text,
                              child: Text(_ft(context, 'source_missing')),
                            ),
                          for (final option in f.options!)
                            DropdownMenuItem(
                              value: option.$1,
                              child: Text(
                                option.$2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (v) => controllers[f.id]!.text = v ?? '',
                      ),
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(_ft(context, 'cancel')),
      ),
      FilledButton(
        key: const ValueKey('fund-form-save'),
        onPressed: busy
            ? null
            : () async {
                FocusManager.instance.primaryFocus?.unfocus();
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  await widget.save({
                    for (final e in controllers.entries)
                      e.key: e.value.text.trim(),
                  });
                  if (context.mounted) Navigator.pop(context, true);
                } catch (e) {
                  if (mounted) setState(() => error = _fundError(context, e));
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(widget.submitLabel ?? _ft(context, 'save')),
      ),
    ],
  );
}

class FundsPage extends StatefulWidget {
  const FundsPage({
    super.key,
    required this.controller,
    required this.quoteService,
    this.project = '',
    this.platform = '',
    this.groups = const {},
    this.initialTab = 0,
    this.restrictGroups = false,
    this.initialChain,
    this.activityOnly = false,
    this.sweepsOnly = false,
    this.resourcesOnly = false,
  });
  final FundController controller;
  final QuoteService quoteService;
  final String project, platform;
  final int initialTab;
  final bool restrictGroups, activityOnly, sweepsOnly, resourcesOnly;
  final int? initialChain;
  final Set<String> groups;
  @override
  State<FundsPage> createState() => _FundsPageState();
}

class _FundsPageState extends State<FundsPage> {
  FundController get c => widget.controller;
  FundRepository get r => c.repository;
  final search = TextEditingController();
  final selected = <String>{};
  Map<QuoteAsset, PriceQuote> quotes = {};
  late int tab = widget.initialTab;
  int page = 0;
  late String project = widget.project, platform = widget.platform;
  late String chain = widget.initialChain?.toString() ?? '';
  String purpose = '', asset = '';
  bool loading = true, showSchedules = false, creatingSweep = false;
  late bool showFilters =
      widget.project.isNotEmpty ||
      widget.platform.isNotEmpty ||
      widget.initialChain != null;
  String? error;
  @override
  void initState() {
    super.initState();
    c.addListener(_changed);
    unawaited(_load());
  }

  @override
  void dispose() {
    c.removeListener(_changed);
    search.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      await c.initialize();
      if (!widget.activityOnly && !widget.sweepsOnly && !widget.resourcesOnly) {
        quotes = await widget.quoteService.getQuotes({
          QuoteAsset.bnb,
          QuoteAsset.trx,
          QuoteAsset.usdc,
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = _fundError(context, e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => error = null);
    try {
      await action();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => error = _fundError(context, e));
    }
  }

  Future<void> _form(
    String title,
    List<_FundField> fields,
    Future<void> Function(Map<String, String>) save, {
    String? note,
    String? submitLabel,
  }) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FundForm(
        title: title,
        fields: fields,
        save: save,
        note: note,
        submitLabel: submitLabel,
      ),
    );
    if (mounted) setState(() {});
  }

  List<(String, String)> _projects({bool any = true}) => [
    if (any) ('', _ft(context, 'any')),
    ...r.projects.entries.map((e) => (e.key, e.value)),
  ];
  List<(String, String)> _purposes({bool any = true}) => [
    if (any) ('', _ft(context, 'any')),
    for (final p in FundPurpose.values)
      (p.name, _ft(context, 'purpose_${p.name}')),
  ];
  List<(String, String)> _accounts(int chain, {bool any = true}) => [
    if (any) ('', _ft(context, 'any')),
    for (final a in r.accounts.values.where(
      (a) => a.chain == chain && a.signable,
    ))
      (a.key, '${a.primary.label} · ${shortAddress(a.address)}'),
  ];
  List<FundSnapshot> get rows {
    final list = <FundSnapshot>[];
    for (final a in r.accounts.values) {
      if (project.isNotEmpty && a.binding.project != project ||
          platform.isNotEmpty && a.binding.platform != platform ||
          chain.isNotEmpty && '${a.chain}' != chain ||
          purpose.isNotEmpty && a.binding.purpose.name != purpose ||
          widget.restrictGroups &&
              !a.sources.any(
                (s) => widget.groups.contains(s.reference['group']),
              )) {
        continue;
      }
      final text =
          '${a.address} ${a.primary.label} ${a.binding.platform} ${r.projects[a.binding.project]} ${a.sources.map((s) => s.owner).join(' ')}'
              .toLowerCase();
      if (search.text.isNotEmpty && !text.contains(search.text.toLowerCase())) {
        continue;
      }
      final snapshots = r.snapshots.values
          .where((s) => s.account == a.key)
          .toList();
      if (snapshots.isEmpty) {
        snapshots.add(
          FundSnapshot(
            account: a.key,
            chain: a.chain,
            address: a.address,
            attemptedAt: 0,
          ),
        );
      }
      list.addAll(snapshots.where((s) => asset.isEmpty || s.asset == asset));
    }
    list.sort((a, b) {
      final key = a.account.compareTo(b.account);
      return key != 0 ? key : a.asset.compareTo(b.asset);
    });
    return list;
  }

  Widget _filter(
    String label,
    String value,
    List<(String, String)> choices,
    ValueChanged<String> update,
  ) => SizedBox(
    width: 190,
    child: DropdownButtonFormField<String>(
      key: ValueKey('fund-filter-$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final e in choices)
          DropdownMenuItem(
            value: e.$1,
            child: Text(e.$2, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() {
        update(v ?? '');
        page = 0;
      }),
    ),
  );
  Widget _button(String label, VoidCallback? onPressed, {IconData? icon}) =>
      TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.chevron_right, size: 18),
        label: Text(_ft(context, label)),
      );
  @override
  Widget build(BuildContext context) {
    final layout = WalletLayout.of(context);
    return Scaffold(
      backgroundColor: _fundTheme(context).background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            layout.gutter,
            layout.gutter,
            layout.gutter,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (!widget.activityOnly && Navigator.canPop(context))
                    const BackButton(),
                  Expanded(
                    child: Text(
                      widget.activityOnly
                          ? AppLocalizations.of(context).activityTitle
                          : _ft(
                              context,
                              widget.sweepsOnly
                                  ? 'sweepsHome'
                                  : widget.resourcesOnly
                                  ? 'resources'
                                  : 'title',
                            ),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  if (widget.sweepsOnly)
                    FilledButton.icon(
                      key: const ValueKey('new-sweep'),
                      onPressed: loading || c.busy || creatingSweep
                          ? null
                          : () => _run(_newSweep),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(_ft(context, 'newSweep')),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (widget.sweepsOnly) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    for (final schedules in [false, true])
                      ChoiceChip(
                        showCheckmark: false,
                        key: ValueKey(
                          schedules ? 'sweep-schedules' : 'sweep-history',
                        ),
                        label: Text(
                          _ft(
                            context,
                            schedules ? 'sweepSchedules' : 'sweepHistory',
                          ),
                        ),
                        selected: showSchedules == schedules,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => showSchedules = schedules);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (!widget.activityOnly &&
                  !widget.sweepsOnly &&
                  !widget.resourcesOnly) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (i, (key, icon)) in [
                      ('funds', Icons.account_balance_wallet_outlined),
                      ('policies', Icons.rule_outlined),
                      ('tasks', Icons.receipt_long_outlined),
                      ('resources', Icons.local_gas_station_outlined),
                    ].indexed)
                      ChoiceChip(
                        key: ValueKey('fund-tab-$key'),
                        showCheckmark: false,
                        avatar: Icon(icon, size: 18),
                        label: Text(_ft(context, key)),
                        selected: tab == i,
                        onSelected: (_) => setState(() => tab = i),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              if (error != null)
                MaterialBanner(
                  content: Text(error!),
                  actions: [
                    TextButton(
                      onPressed: () => setState(() => error = null),
                      child: Text(_ft(context, 'close')),
                    ),
                  ],
                ),
              if (c.error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_fundReason(context, c.error)),
                ),
              if (loading) const LinearProgressIndicator(),
              if (!loading)
                Expanded(
                  child: switch (widget.activityOnly
                      ? 2
                      : widget.sweepsOnly
                      ? 4
                      : widget.resourcesOnly
                      ? 3
                      : tab) {
                    0 => _funds(),
                    1 => _policies(),
                    2 => _tasks(),
                    3 => _resources(),
                    _ => showSchedules ? _recurringList() : _tasks(),
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _funds() {
    final visible = rows, offset = page * 40;
    final platforms = {
      ...r.accounts.values
          .map((a) => a.binding.platform)
          .where((v) => v.isNotEmpty),
      if (platform.isNotEmpty) platform,
    };
    final assets = {
      for (final s in r.snapshots.values)
        s.asset: '${s.symbol} · ${fundNetwork(s.chain).name}',
    };
    return CustomScrollView(
      key: const PageStorageKey('funds-list'),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: search,
                onChanged: (_) => setState(() => page = 0),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: _ft(context, 'search'),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: c.busy ? null : () => _run(_newSweep),
                    icon: const Icon(Icons.playlist_add_check),
                    label: Text(_ft(context, 'oneTimeSweep')),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => tab = 3),
                    icon: const Icon(Icons.local_gas_station_outlined),
                    label: Text(_ft(context, 'gasWallet')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (showFilters)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _filter(
                      _ft(context, 'project'),
                      project,
                      _projects(),
                      (v) => project = v,
                    ),
                    _filter(_ft(context, 'platform'), platform, [
                      ('', _ft(context, 'all')),
                      for (final p in platforms) (p, p),
                    ], (v) => platform = v),
                    _filter(
                      _ft(context, 'purpose'),
                      purpose,
                      _purposes(),
                      (v) => purpose = v,
                    ),
                    _filter(_ft(context, 'chain'), chain, [
                      ('', _ft(context, 'all')),
                      ('56', 'BSC'),
                      ('${tronMainnetNetwork.id}', 'TRON'),
                    ], (v) => chain = v),
                    _filter(_ft(context, 'asset'), asset, [
                      ('', _ft(context, 'all')),
                      ...assets.entries.map((e) => (e.key, e.value)),
                    ], (v) => asset = v),
                  ],
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _button(
                    [
                          project,
                          platform,
                          chain,
                          purpose,
                          asset,
                        ].any((v) => v.isNotEmpty)
                        ? 'filtersActive'
                        : 'filters',
                    () => setState(() => showFilters = !showFilters),
                    icon: showFilters ? Icons.expand_less : Icons.tune,
                  ),
                  _button(
                    'refresh',
                    c.busy || c.monitor.running
                        ? null
                        : () => _run(r.refreshSources),
                    icon: Icons.refresh,
                  ),
                  _button(
                    'scan',
                    c.monitor.running
                        ? null
                        : () => _run(
                            () => c.monitor.scan(
                              project: project.isEmpty ? null : project,
                            ),
                          ),
                    icon: Icons.sync,
                  ),
                  _button(
                    'selectPage',
                    () => setState(
                      () => selected.addAll(
                        visible.skip(offset).take(40).map((s) => s.key),
                      ),
                    ),
                    icon: Icons.check_box_outlined,
                  ),
                  _button(
                    'selectAll',
                    () => setState(
                      () => selected.addAll(visible.map((s) => s.key)),
                    ),
                    icon: Icons.select_all,
                  ),
                  _button(
                    'clear',
                    selected.isEmpty ? null : () => setState(selected.clear),
                    icon: Icons.close,
                  ),
                  _button(
                    'classify',
                    selected.isEmpty || c.busy ? null : _classify,
                    icon: Icons.edit_outlined,
                  ),
                  _button(
                    'preview',
                    selected.isEmpty || c.busy ? null : () => _run(_preview),
                    icon: Icons.playlist_add_check,
                  ),
                ],
              ),
              if (c.monitor.running)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text('${c.monitor.checked} / ${c.monitor.total}'),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        if (visible.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text(_ft(context, 'empty'))),
          )
        else
          SliverList.builder(
            itemCount: visible.skip(offset).take(40).length,
            itemBuilder: (context, i) {
              final s = visible[offset + i], a = r.accounts[s.account]!;
              final h = PortfolioHolding(
                network: fundNetwork(s.chain),
                address: s.address,
                state: s.units == null ? TokenState.failed : TokenState.ready,
                units: s.units,
                token: s.token,
              );
              final value = h.value(quotes);
              String policy;
              try {
                policy =
                    matchSweepPolicy(a, s.token, r.policies.values)?.name ??
                    _ft(context, 'no_policy');
              } catch (_) {
                policy = _ft(context, 'policy_conflict');
              }
              return _listCard(
                CheckboxListTile(
                  key: ValueKey('fund-row-${s.key}'),
                  value: selected.contains(s.key),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      selected.add(s.key);
                    } else {
                      selected.remove(s.key);
                    }
                  }),
                  title: Text(
                    '${a.primary.label} · ${s.symbol}  ${s.units == null ? '—' : _fundAmount(s.units!, s.decimals)}',
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        '${fundNetwork(a.chain).name} · ${a.address}',
                      ),
                      if (s.token != null) SelectableText(s.token!.contract),
                      Text(
                        [
                          ?r.projects[a.binding.project],
                          if (a.binding.platform.isNotEmpty) a.binding.platform,
                          _ft(context, 'purpose_${a.binding.purpose.name}'),
                        ].join(' · '),
                      ),
                      Text(
                        '${a.conflict
                            ? _ft(context, 'conflict')
                            : a.signable
                            ? _ft(context, 'signable')
                            : _ft(context, 'watchOnly')} · $policy',
                      ),
                      if (a.binding.frozen) Text(_ft(context, 'frozen')),
                      if ((a.binding.reserved[s.asset] ?? BigInt.zero) >
                          BigInt.zero)
                        Text(
                          '${_ft(context, 'reserved')}: ${_fundAmount(a.binding.reserved[s.asset]!, s.decimals)} ${s.symbol}',
                        ),
                      Text(
                        '${s.updatedAt == null ? _ft(context, 'unknown') : DateFormat('MM/dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(s.updatedAt!))}${s.attemptedAt > 0 && s.stale ? ' · ${_ft(context, 'stale')}' : ''}${value == null ? '' : ' · ≈ \$${value.fixed(2)}'}',
                      ),
                    ],
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              );
            },
          ),
        SliverToBoxAdapter(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: page > 0 ? () => setState(() => page--) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${visible.isEmpty ? 0 : offset + 1}–${(offset + 40).clamp(0, visible.length)} / ${visible.length} · ${selected.length}',
              ),
              IconButton(
                onPressed: offset + 40 < visible.length
                    ? () => setState(() => page++)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _classify() async {
    final keys = selected
        .map((key) => key.split('|').first)
        .where(r.accounts.containsKey)
        .toSet();
    final first = r.accounts[keys.first]!.binding;
    await _form(
      _ft(context, 'classify'),
      [
        _FundField(
          'project',
          _ft(context, 'project'),
          value: first.project,
          options: _projects(),
        ),
        _FundField('platform', _ft(context, 'platform'), value: first.platform),
        _FundField(
          'purpose',
          _ft(context, 'purpose'),
          value: first.purpose.name,
          options: _purposes(any: false),
        ),
        _FundField(
          'frozen',
          _ft(context, 'frozen'),
          value: '${first.frozen}',
          options: [
            ('false', _ft(context, 'disabled')),
            ('true', _ft(context, 'enabled')),
          ],
        ),
        _FundField(
          'updateReserve',
          _ft(context, 'updateReserve'),
          value: 'false',
          options: [
            ('false', _ft(context, 'disabled')),
            ('true', _ft(context, 'enabled')),
          ],
        ),
        _FundField('reserved', _ft(context, 'reserved'), value: '0'),
      ],
      (v) async {
        final records = <Map<String, Object?>>[];
        for (final key in keys) {
          final old = r.accounts[key]!.binding,
              reserved = Map<String, BigInt>.from(old.reserved);
          if (v['updateReserve'] == 'true') {
            for (final s in rows.where(
              (s) => s.account == key && selected.contains(s.key),
            )) {
              reserved[s.asset] = parseNativeAmount(v['reserved']!, s.decimals);
            }
          }
          final binding = FundBinding(
            project: v['project']!,
            platform: v['platform']!,
            purpose: FundPurpose.values.byName(v['purpose']!),
            frozen: v['frozen'] == 'true',
            reserved: reserved,
          );
          records.add({
            'kind': 'binding',
            'id': key,
            'payload': jsonEncode(binding.toJson()),
          });
        }
        await r.store.write(records);
        await r.refreshSources();
      },
    );
  }

  Future<void> _newSweep() async {
    if (creatingSweep) return;
    setState(() => creatingSweep = true);
    try {
      await r.refreshSources();
      final options = r.sweepSourceOptions;
      if (options.isEmpty) throw const FundsException('no_sweep_wallets');
      final catalog = await c.sweepAssets(SweepSources.select(options).chains);
      if (!mounted) return;
      final draft = await showWalletPanel<_SweepDraft>(
        context: context,
        width: 680,
        mobileFullscreen: true,
        builder: (_) => _NewSweep(
          options: options,
          catalog: catalog,
          recurringAvailable: c.recurring.supported,
        ),
      );
      if (!mounted || draft == null) return;
      final cadence = draft.cadence;
      if (cadence == null) {
        final plan = await c.previewOneTime(
          targets: draft.targets,
          sources: draft.sources,
          assets: draft.assets,
        );
        if (mounted) await _showSweepReview(plan);
        return;
      }
      final rule = await c.recurring.prepare(
        name: _ft(context, 'sweep_${cadence.name}'),
        cadence: cadence,
        targets: draft.targets,
        sources: draft.sources,
        assets: draft.assets,
        thresholds: draft.thresholds,
      );
      if (mounted) await _reviewSchedule(rule);
    } finally {
      if (mounted) setState(() => creatingSweep = false);
    }
  }

  Future<void> _reviewSchedule(RecurringSweepRule rule) async {
    final protection = r.vault.protection;
    if (protection == null) throw const FundsException('recurring_unavailable');
    final scope = rule.accounts.toList();
    final policiesByAccount = <String, Set<String>>{};
    for (final e in rule.platformAssignments.entries) {
      final address = e.key.split('|').first;
      final policy = rule.platformPolicies[e.value]!;
      (policiesByAccount[address] ??= {}).add(policy.name);
    }
    final accepted = await showWalletPanel<bool>(
      context: context,
      width: 620,
      builder: (context) => WalletPanel(
        theme: _fundTheme(context),
        title: _ft(context, 'reviewSchedule'),
        subtitle: _ft(context, 'recurringAuthorizationNote'),
        footer: FilledButton(
          onPressed: () => closeWalletPanel(context, true),
          child: Text(_ft(context, 'autoEnable')),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rule.name, style: Theme.of(context).textTheme.titleMedium),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                '${_ft(context, 'sweepAddressCount')}: ${rule.accounts.length}',
              ),
              children: [
                SizedBox(
                  height: 160,
                  child: ListView.builder(
                    primary: false,
                    itemCount: scope.length,
                    itemBuilder: (context, index) {
                      final key = scope[index];
                      final chain = int.parse(key.split(':').first);
                      final address =
                          r.accounts[key]?.address ??
                          key.substring(key.indexOf(':') + 1);
                      return SelectableText(
                        [
                          fundNetwork(chain).name,
                          address,
                          if (policiesByAccount[key] case final names?)
                            'Omni · ${names.join(' / ')}',
                        ].join(' · '),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (rule.cadence != RecurringSweepCadence.threshold)
              Text(
                '${_ft(context, 'sweepNextRun')}: ${_sweepDate(rule.nextAfter(DateTime.now().millisecondsSinceEpoch))}',
              ),
            for (final e in rule.targets.entries) ...[
              const SizedBox(height: 12),
              Text(
                fundNetwork(e.key).name,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              SelectableText(e.value.recipient),
              Text(
                '${_ft(context, 'sweepRunFeeCap')}: ${_fundAmount(e.value.feeCap, fundNetwork(e.key).nativeDecimals)} ${fundNetwork(e.key).nativeSymbol}',
              ),
            ],
            for (final p in rule.platformPolicies.values) ...[
              const SizedBox(height: 12),
              Text('Omni · ${p.name} · ${_sweepAssetLabel(p.asset, p.token)}'),
              SelectableText(p.recipient),
              Text(
                '${_ft(context, 'sweepRunFeeCap')}: ${_fundAmount(p.feeCap, fundNetwork(p.chain).nativeDecimals)} ${fundNetwork(p.chain).nativeSymbol}',
              ),
            ],
            const SizedBox(height: 12),
            Text(_ft(context, 'sweepAssets')),
            for (final a in rule.assets.entries)
              Text(
                '${_sweepAssetLabel(a.key, a.value)}${rule.thresholds[a.key] == null ? '' : ' > ${_fundAmount(rule.thresholds[a.key]!, a.value?.decimals ?? fundNetwork(_sweepChain(a.key)).nativeDecimals)}'}',
              ),
            if (rule.skipped.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  '${_ft(context, 'skipped')} (${rule.skipped.length})',
                ),
                children: [
                  for (final e in rule.skipped.entries)
                    ListTile(
                      dense: true,
                      title: Text(e.key),
                      subtitle: Text(_fundReason(context, e.value)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    if (accepted != true || !mounted) return;
    final approval = await _reviewWalletOperation(
      context,
      protection,
      WalletApprovalPurpose.configure,
      rule.revision,
    );
    if (approval == null || !mounted) return;
    await c.recurring.enable(rule, approval);
    if (mounted) setState(() => showSchedules = true);
  }

  String _sweepDate(int millis) => DateFormat.yMd().add_Hm().format(
    DateTime.fromMillisecondsSinceEpoch(millis),
  );

  Widget _recurringList() => ListView(
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      if (c.recurring.rules.isEmpty) Text(_ft(context, 'noSweepSchedules')),
      for (final rule in c.recurring.rules)
        _listCard(
          ListTile(
            title: Text(rule.name),
            subtitle: Text(
              [
                rule.assets.entries
                    .map((e) => _sweepAssetLabel(e.key, e.value))
                    .join(' · '),
                if (!c.recurring.enabled(rule.id))
                  _ft(context, 'recurring_paused')
                else if (c.recurring.nextRun(rule.id) case final next?)
                  '${_ft(context, 'sweepNextRun')}: ${_sweepDate(next)}',
                if (c.recurring.status(rule.id) case final status?)
                  _fundReason(context, status),
              ].join('\n'),
            ),
            trailing: TextButton(
              onPressed: c.busy
                  ? null
                  : () => _run(() {
                      if (c.recurring.enabled(rule.id)) {
                        return c.recurring.pause(rule);
                      }
                      if (c.recurring.needsReapproval(rule.id)) {
                        return _newSweep();
                      }
                      return _reviewSchedule(rule);
                    }),
              child: Text(
                _ft(
                  context,
                  c.recurring.enabled(rule.id)
                      ? 'pause'
                      : c.recurring.needsReapproval(rule.id)
                      ? 'newSweep'
                      : 'autoEnable',
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Future<void> _preview() async {
    final releases = <String, String>{};
    final exceptional = selected
        .map((s) => r.accounts[s.split('|').first])
        .whereType<FundAccount>()
        .where((a) => a.needsRelease)
        .toSet();
    if (exceptional.isNotEmpty) {
      await _form(
        _ft(context, 'release'),
        [_FundField('reason', _ft(context, 'releaseReason'), value: '')],
        (v) async {
          if (v['reason']!.isEmpty) {
            throw const FundsException('release_required');
          }
          for (final a in exceptional) {
            releases[a.key] = v['reason']!;
          }
        },
        note: exceptional.map((a) => a.address).join('\n'),
      );
      // Closing the release panel keeps exceptional addresses blocked in the preview.
    }
    final plan = await c.preview(Set.from(selected), releases: releases);
    if (mounted) await _showSweepReview(plan);
  }

  Future<void> _showSweepReview(SweepPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SweepReview(controller: c, plan: plan),
    );
    if (confirmed == true && mounted && plan.oneTime) {
      setState(() {
        tab = 2;
        showSchedules = false;
      });
    }
  }

  Widget _listCard(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: WalletCard(
      theme: _fundTheme(context),
      padding: EdgeInsets.zero,
      child: child,
    ),
  );

  Widget _policies() => ListView(
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: _button('add', () => _editPolicy(), icon: Icons.add),
      ),
      for (final p in r.policies.values.where(
        (policy) =>
            (widget.project.isEmpty || widget.project == policy.project) &&
            (widget.platform.isEmpty || widget.platform == policy.platform),
      ))
        _listCard(
          ListTile(
            title: Text(p.name),
            subtitle: Text(
              [
                '${fundNetwork(p.chain).name} · ${p.token?.symbol ?? fundNetwork(p.chain).nativeSymbol}',
                p.recipient,
                if (c.automation.ruleFor(p.id) != null)
                  '${_ft(context, 'autoEnabled')} · ${_fundReason(context, c.automation.statusFor(p.id) ?? (c.automation.paused ? 'automatic_paused' : 'enabled'))}',
              ].join('\n'),
            ),
            trailing: Wrap(
              spacing: 4,
              children: [
                if (c.automation.supported)
                  IconButton(
                    tooltip: _ft(
                      context,
                      c.automation.ruleFor(p.id) == null
                          ? 'autoEnable'
                          : 'autoDisable',
                    ),
                    icon: Icon(
                      c.automation.ruleFor(p.id) == null
                          ? Icons.schedule_outlined
                          : Icons.pause_outlined,
                    ),
                    onPressed: c.busy
                        ? null
                        : () => _run(
                            () => c.automation.ruleFor(p.id) == null
                                ? _prepareAutomatic(p)
                                : c.automation.disable(p.id),
                          ),
                  ),
                if (c.automation.ruleFor(p.id) case final rule?
                    when r.vault.background.available)
                  IconButton(
                    tooltip: AppLocalizations.of(context).backgroundSweep,
                    icon: const Icon(Icons.desktop_mac_outlined),
                    onPressed: () => _showOmniBackgroundControl(
                      context,
                      vault: r.vault,
                      grantId: OmniBackground.sweepId(p.id),
                      kind: OmniJobKind.sweep,
                      enable: (approval) => r.vault.background.enableSweep(
                        c,
                        rule,
                        approval: approval,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: _ft(context, 'edit'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: c.busy ? null : () => _editPolicy(p),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Future<void> _prepareAutomatic(SweepPolicy policy) async {
    final network = fundNetwork(policy.chain);
    AutomaticSweepRule? rule;
    await _form(
      _ft(context, 'autoEnable'),
      [_FundField('cap', _ft(context, 'autoAmountCap'), value: '')],
      (values) async {
        rule = c.automation.prepareRule(
          policy,
          parseNativeAmount(
            values['cap']!,
            policy.token?.decimals ?? network.nativeDecimals,
          ),
        );
      },
      note: _ft(context, 'autoScopeHint'),
    );
    if (!mounted || rule == null) return;
    final plan = await c.automation.preview(rule!);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SweepReview(controller: c, plan: plan, automatic: rule),
    );
  }

  Future<void> _editAutomaticFees(int chain) async {
    final network = fundNetwork(chain);
    final accounts = [
      for (final a in r.accounts.values)
        if (a.chain == chain &&
            a.signable &&
            !a.conflict &&
            !a.binding.frozen &&
            a.binding.purpose == FundPurpose.fee)
          (a.key, '${a.primary.label} · ${a.address}'),
    ];
    if (accounts.isEmpty) throw const FundsException('fee_wallet_required');
    final previous = c.automation.feesFor(chain);
    await _form(
      '${network.name} · ${_ft(context, 'autoFees')}',
      [
        _FundField(
          'account',
          _ft(context, 'feeAccount'),
          value: previous?.account ?? accounts.first.$1,
          options: accounts,
        ),
        _FundField(
          'cap',
          _ft(context, 'dailyCap'),
          value: previous == null
              ? ''
              : _fundAmount(previous.dailyCap, network.nativeDecimals),
        ),
      ],
      (values) async {
        final settings = SweepFeeSettings(
          chain,
          values['account']!,
          parseNativeAmount(values['cap']!, network.nativeDecimals),
        );
        final approval = await _reviewWalletOperation(
          context,
          r.vault.protection!,
          WalletApprovalPurpose.configure,
          settings.revision,
        );
        if (approval == null) throw const _CancelledWalletApproval();
        await c.automation.setFees(settings, approval: approval);
      },
    );
  }

  Future<void> _toggleAutomation() async {
    if (!c.automation.paused) {
      await c.automation.setPaused(true);
      return;
    }
    final authorization = await _reviewWalletOperation(
      context,
      r.vault.protection!,
      WalletApprovalPurpose.configure,
      'resume-automation',
    );
    if (mounted && authorization != null) {
      await c.automation.setPaused(false, approval: authorization);
    }
  }

  Future<void> _editPolicy([SweepPolicy? p]) async {
    final catalog = {
      for (final t in [...builtinTokens, ...await r.vault.loadTokens()])
        if ([56, tronMainnetNetwork.id].contains(t.networkId)) t.key: t,
    };
    if (!mounted) return;
    var network = p == null ? 56 : p.chain;
    TokenDefinition? token = p?.token;
    if (p == null) {
      var chosen = false;
      await _form(
        _ft(context, 'asset'),
        [
          _FundField(
            'asset',
            _ft(context, 'asset'),
            value: '56:native',
            options: [
              ('56:native', 'BSC · BNB'),
              ('${tronMainnetNetwork.id}:native', 'TRON · TRX'),
              for (final t in catalog.values)
                (
                  t.key,
                  '${fundNetwork(t.networkId).name} · ${t.symbol} · ${shortAddress(t.contract)}',
                ),
            ],
          ),
        ],
        (v) async {
          final key = v['asset']!;
          network = int.parse(key.split(':').first);
          token = catalog[key];
          chosen = true;
        },
      );
      if (!chosen || !mounted) return;
    }
    final n = fundNetwork(network),
        decimals = token?.decimals ?? fundNetwork(network).nativeDecimals;
    String amount(BigInt? v, {bool native = false}) =>
        _fundAmount(v ?? BigInt.zero, native ? n.nativeDecimals : decimals);
    final fields = [
      _FundField(
        'name',
        _ft(context, 'name'),
        value: p?.name ?? '${n.name} · ${token?.symbol ?? n.nativeSymbol}',
      ),
      _FundField(
        'enabled',
        _ft(context, 'enabled'),
        value: '${p?.enabled ?? false}',
        options: [
          ('false', _ft(context, 'disabled')),
          ('true', _ft(context, 'enabled')),
        ],
      ),
      _FundField(
        'project',
        _ft(context, 'project'),
        value: p?.project ?? '',
        options: _projects(),
      ),
      _FundField(
        'platform',
        _ft(context, 'platform'),
        value: p?.platform ?? '',
      ),
      _FundField(
        'purpose',
        _ft(context, 'purpose'),
        value: p?.purpose?.name ?? '',
        options: _purposes(),
      ),
      _FundField(
        'account',
        _ft(context, 'funds'),
        value: p?.account ?? '',
        options: _accounts(network),
      ),
      _FundField(
        'priority',
        _ft(context, 'priority'),
        value: '${p?.priority ?? 0}',
      ),
      _FundField(
        'recipient',
        _ft(context, 'recipient'),
        value: p?.recipient ?? '',
      ),
      _FundField('minimum', _ft(context, 'minimum'), value: amount(p?.minimum)),
      _FundField('retain', _ft(context, 'retain'), value: amount(p?.retain)),
      _FundField('maximum', _ft(context, 'maximum'), value: amount(p?.maximum)),
      _FundField(
        'feeCap',
        _ft(context, 'feeCap'),
        value: amount(p?.feeCap, native: true),
      ),
      _FundField(
        'topUpCap',
        _ft(context, 'topUpCap'),
        value: amount(p?.topUpCap, native: true),
      ),
      _FundField(
        'dailyCap',
        _ft(context, 'dailyCap'),
        value: amount(p?.dailyCap, native: true),
      ),
      _FundField(
        'feeAccount',
        _ft(context, 'feeAccount'),
        value: p?.feeAccount ?? '',
        options: _accounts(network),
      ),
      if (n.isTron) ...[
        _FundField(
          'resourceAccount',
          _ft(context, 'resourceAccount'),
          value: p?.resourceAccount ?? '',
          options: _accounts(network),
        ),
        _FundField(
          'delegationCap',
          _ft(context, 'delegationCap'),
          value: amount(p?.delegationCap, native: true),
        ),
        _FundField(
          'rental',
          _ft(context, 'provider'),
          value: p?.rental ?? '',
          options: [
            ('', _ft(context, 'any')),
            for (final provider in c.providers.values)
              (provider.id, provider.name),
          ],
        ),
        _FundField(
          'resourceOrder',
          _ft(context, 'resourceOrder'),
          value: p?.resourceOrder.join(',') ?? 'own,rental,burn',
          options: [
            for (final order in [
              'own,rental,burn',
              'rental,own,burn',
              'own,burn',
              'rental,burn',
              'own,rental',
              'own',
              'rental',
              'burn',
              '',
            ])
              (order, _ft(context, 'order_${order.replaceAll(',', '_')}')),
          ],
        ),
      ],
    ];
    await _form(
      '${_ft(context, 'policies')} · ${n.name} · ${token?.symbol ?? n.nativeSymbol}',
      fields,
      (v) async {
        BigInt units(String key, {bool native = false}) => parseNativeAmount(
          v[key] ?? '0',
          native ? n.nativeDecimals : decimals,
        );
        final policy = SweepPolicy(
          id: p?.id ?? newFundRecordId(),
          name: v['name']!,
          chain: network,
          token: token,
          recipient: v['recipient']!,
          project: v['project']!,
          platform: v['platform']!,
          purpose: v['purpose']!.isEmpty
              ? null
              : FundPurpose.values.byName(v['purpose']!),
          account: v['account']!,
          priority: int.parse(v['priority']!),
          enabled: v['enabled'] == 'true',
          minimum: units('minimum'),
          retain: units('retain'),
          maximum: units('maximum'),
          feeCap: units('feeCap', native: true),
          topUpCap: units('topUpCap', native: true),
          dailyCap: units('dailyCap', native: true),
          delegationCap: units('delegationCap', native: true),
          feeAccount: v['feeAccount']!,
          resourceAccount: v['resourceAccount'] ?? '',
          rental: v['rental'] ?? '',
          resourceOrder: (v['resourceOrder'] ?? 'burn')
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
          version: (p?.version ?? 0) + 1,
        );
        await r.savePolicy(policy);
      },
    );
  }

  String _activityQuery = '', _activityState = '';

  bool _matchesActivity(String state, Iterable<String> fields) =>
      (_activityState.isEmpty || state == _activityState) &&
      fields.join(' ').toLowerCase().contains(_activityQuery);

  Widget _tasks() {
    final plans =
        c.batches.values
            .where(
              (plan) =>
                  !widget.activityOnly ||
                  _matchesActivity(plan.state, [
                    plan.id,
                    ...plan.bindings.keys,
                    ...plan.policies.values.map(
                      (policy) =>
                          '${policy['project']} ${policy['platform']} ${policy['name']}',
                    ),
                  ]),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final transfers =
        c.singleTransactions.values
            .where(
              (row) =>
                  !widget.sweepsOnly &&
                  (!widget.activityOnly ||
                      _matchesActivity(row['state'] as String, [
                        row['source'] as String,
                        row['hash'] as String,
                        row['recipient'] as String? ?? '',
                      ])),
            )
            .toList()
          ..sort(
            (a, b) => (b['createdAt'] as int? ?? 0).compareTo(
              a['createdAt'] as int? ?? 0,
            ),
          );
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (widget.activityOnly) ...[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 290,
                child: TextField(
                  onChanged: (value) => setState(
                    () => _activityQuery = value.trim().toLowerCase(),
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: _ft(context, 'search'),
                  ),
                ),
              ),
              _filter(
                AppLocalizations.of(context).activityStatus,
                _activityState,
                [
                  ('', _ft(context, 'all')),
                  for (final state in [
                    'pending',
                    'uncertain',
                    'confirmed',
                    'failed',
                    'paused',
                    'completed',
                  ])
                    (state, _ft(context, 'state_$state')),
                ],
                (value) => _activityState = value,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (r.vault.supportsOmniVaultImport) _OmniActivity(pools: r.pools),
        ],
        for (final row in transfers) _singleTransaction(row),
        if (plans.isEmpty &&
            (widget.sweepsOnly || c.singleTransactions.isEmpty))
          Text(_ft(context, widget.sweepsOnly ? 'noSweepHistory' : 'empty')),
        for (final plan in plans)
          _listCard(
            ExpansionTile(
              key: ValueKey('fund-task-${plan.id}'),
              title: Text(
                [
                  if (widget.sweepsOnly)
                    _ft(
                      context,
                      plan.recurringRule.isNotEmpty ||
                              plan.automaticRule.isNotEmpty
                          ? 'recurringSweep'
                          : 'oneTimeSweep',
                    ),
                  DateFormat(
                    'MM/dd HH:mm:ss',
                  ).format(DateTime.fromMillisecondsSinceEpoch(plan.createdAt)),
                  _ft(context, 'state_${plan.state}'),
                ].join(' · '),
              ),
              subtitle: Text(
                '${plan.steps.where((s) => s.state == 'confirmed').length} / ${plan.steps.length}',
              ),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    _button(
                      'continue',
                      c.busy ||
                              ![
                                'paused',
                                'approved',
                                'waiting',
                              ].contains(plan.state)
                          ? null
                          : () => _run(() async {
                              final protection = r.vault.protection;
                              final authorization = protection == null
                                  ? null
                                  : await _reviewWalletOperation(
                                      context,
                                      protection,
                                      WalletApprovalPurpose.sweep,
                                      plan.id,
                                    );
                              if (!mounted ||
                                  protection != null && authorization == null) {
                                return;
                              }
                              await c.execute(
                                plan,
                                authorization: authorization,
                              );
                            }),
                    ),
                    _button(
                      'pause',
                      c.busy || plan.state == 'waiting' ? c.pause : null,
                    ),
                    _button(
                      'cancelTask',
                      c.busy ||
                              [
                                'completed',
                                'failed',
                                'cancelled',
                              ].contains(plan.state)
                          ? null
                          : () => _run(() => c.cancel(plan)),
                    ),
                  ],
                ),
                for (final s in plan.steps)
                  _fundStepTile(
                    context,
                    s,
                    r,
                    onResolve:
                        !c.busy &&
                            s.kind == 'rentOrder' &&
                            s.requestStarted &&
                            !s.terminal
                        ? () => _resolveRental(plan, s)
                        : null,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _resolveRental(SweepPlan plan, SweepStep step) => _form(
    _ft(context, 'resolveRental'),
    [
      _FundField(
        'outcome',
        _ft(context, 'resolveRental'),
        value: 'order',
        options: [
          ('order', _ft(context, 'knownOrder')),
          ('failed', _ft(context, 'verifiedFailure')),
        ],
      ),
      _FundField('orderId', _ft(context, 'rentalOrderId'), value: step.orderId),
      _FundField('reason', _ft(context, 'releaseReason')),
    ],
    (v) => c.resolveRental(
      plan,
      step,
      reason: v['reason']!,
      orderId: v['orderId']!,
      failed: v['outcome'] == 'failed',
    ),
    note: _ft(context, 'resolveRentalNote'),
  );

  Widget _singleTransaction(Map<String, Object?> row) {
    final tx = SignedChainTransaction.fromJson(
      Map<String, Object?>.from(row['signed'] as Map),
    );
    EvmNetwork? network;
    try {
      network = c.makeService(tx.networkId).network;
    } catch (_) {}
    final token = row['token'] == null
        ? null
        : TokenDefinition.fromJson(
            Map<String, dynamic>.from(row['token'] as Map),
          );
    return _listCard(
      ListTile(
        title: Text(
          '${_ft(context, 'singleTransfer')} · ${_ft(context, 'state_${row['state']}')}',
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText('${tx.sender} → ${row['recipient'] ?? ''}'),
            if (network != null && row['amount'] != null)
              Text(
                '${_fundAmount(BigInt.parse(row['amount'] as String), token?.decimals ?? network.nativeDecimals)} ${token?.symbol ?? network.nativeSymbol}',
              ),
            SelectableText(tx.hash),
            if (network != null)
              _TransactionLink(network: network, hash: tx.hash),
            if (!['confirmed', 'failed'].contains(row['state']))
              _button(
                'rebroadcast',
                c.busy || network == null
                    ? null
                    : () => _run(() async {
                        final protection = r.vault.protection;
                        final authorization = protection == null
                            ? null
                            : await _reviewWalletOperation(
                                context,
                                protection,
                                WalletApprovalPurpose.transfer,
                                tx.hash,
                              );
                        if (!mounted ||
                            protection != null && authorization == null) {
                          return;
                        }
                        await c.rebroadcastSingle(
                          tx.hash,
                          authorization: authorization,
                        );
                      }),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateGasWallet(EvmNetwork network) async {
    final generated = WalletAccount.generatePrivateKey();
    final name = '${_ft(context, 'gasWallet')} · ${network.name}';
    final accountName = tr(context, MessageCode.msgAccountMore, [1]);
    final replacing = r.gasWallets.containsKey(network.id);
    final saved = await showWalletPanel<bool>(
      context: context,
      width: 640,
      dismissible: false,
      mobileFullscreen: true,
      builder: (context) => _PrivateKeyCreationPanel(
        theme: _fundTheme(context),
        account: generated,
        networks: [network],
        currentNetwork: network,
        backupNote: _ft(
          context,
          replacing ? 'replaceGasWalletNote' : 'generateGasWalletNote',
        ),
        saveLabel: _ft(context, 'saveGasWallet'),
        onSave: (_) => r.createGasWallet(
          network.id,
          generated,
          name: name,
          accountName: accountName,
        ),
      ),
    );
    if (saved == true) await r.refreshSources();
  }

  Future<void> _editGasWallet(int chain) async {
    await r.refreshSources();
    if (!mounted) return;
    final network = fundNetwork(chain);
    final wallet = r.gasWallets[chain];
    final defaults = FundGasWallet.defaultLimits(chain);
    final eligible = r.accounts.values.where(
      (a) => a.chain == chain && a.canFundGas,
    );
    await _form(
      '${_ft(context, 'gasWallet')} · ${network.name}',
      [
        _FundField(
          'gasWallet',
          _ft(context, 'gasWallet'),
          value: wallet?.account ?? '',
          options: [
            ('', _ft(context, 'gasWalletOff')),
            for (final a in eligible)
              (a.key, '${a.primary.label} · ${a.address}'),
          ],
        ),
        _FundField(
          'gasTopUpCap',
          '${_ft(context, 'gasTopUpCap')} (${network.nativeSymbol})',
          value: _fundAmount(
            wallet?.topUpCap ?? defaults.topUpCap,
            network.nativeDecimals,
          ),
        ),
        _FundField(
          'dailyCap',
          '${_ft(context, 'dailyCap')} (${network.nativeSymbol})',
          value: _fundAmount(
            wallet?.dailyCap ?? defaults.dailyCap,
            network.nativeDecimals,
          ),
        ),
      ],
      (v) => r.configureGasWallet(
        chain,
        v['gasWallet']!.isEmpty
            ? null
            : FundGasWallet(
                account: v['gasWallet']!,
                topUpCap: parseNativeAmount(
                  v['gasTopUpCap']!,
                  network.nativeDecimals,
                ),
                dailyCap: parseNativeAmount(
                  v['dailyCap']!,
                  network.nativeDecimals,
                ),
              ),
      ),
      note: _ft(
        context,
        eligible.isEmpty ? 'noGasWalletCandidates' : 'gasWalletNote',
      ),
    );
  }

  Widget _resourceSection({
    required String title,
    required IconData icon,
    required String note,
    required List<Widget> children,
  }) {
    final theme = _fundTheme(context);
    final styles = Theme.of(context).textTheme;
    return WalletCard(
      theme: theme,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: theme.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: styles.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(note, style: styles.bodySmall?.copyWith(color: theme.muted)),
          if (children.isNotEmpty) const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _gasWalletRow(EvmNetwork network) {
    final wallet = r.gasWallets[network.id];
    final address = r.accounts[wallet?.account]?.address;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(network.name, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 2),
        if (address != null)
          SelectableText(address)
        else
          Text(
            _ft(context, wallet == null ? 'gasWalletOff' : 'source_missing'),
            style: TextStyle(color: _fundTheme(context).muted),
          ),
      ],
    );
    final actions = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        TextButton(
          key: ValueKey('generate-gas-wallet-${network.id}'),
          onPressed: c.busy
              ? null
              : () => _run(() => _generateGasWallet(network)),
          child: Text(
            _ft(
              context,
              wallet == null ? 'generateGasWallet' : 'replaceGasWallet',
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.edit_outlined, size: 20),
          tooltip: '${_ft(context, 'gasWallet')} · ${network.name}',
          onPressed: c.busy
              ? null
              : () => _run(() => _editGasWallet(network.id)),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 440
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  details,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actions,
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 12),
                  actions,
                ],
              ),
      ),
    );
  }

  Widget _resources() => ListView(
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      _resourceSection(
        title: _ft(context, 'oneTimeGasWallet'),
        icon: Icons.local_gas_station_outlined,
        note: _ft(context, 'gasWalletNote'),
        children: [
          _gasWalletRow(bnbSmartChainNetwork),
          Divider(height: 1, color: _fundTheme(context).border),
          _gasWalletRow(tronMainnetNetwork),
        ],
      ),
      if (c.automation.supported) ...[
        const SizedBox(height: 12),
        _resourceSection(
          title: _ft(context, 'automationSection'),
          icon: Icons.schedule_outlined,
          note: _ft(context, 'autoForeground'),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _button(
                  c.automation.paused ? 'autoResume' : 'autoPause',
                  () => _run(_toggleAutomation),
                  icon: c.automation.paused ? Icons.play_arrow : Icons.pause,
                ),
                for (final chain in [56, tronMainnetNetwork.id])
                  TextButton(
                    onPressed: () => _run(() => _editAutomaticFees(chain)),
                    child: Text(
                      '${fundNetwork(chain).name} · ${_ft(context, 'autoFees')}',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      _resourceSection(
        title: _ft(context, 'monitorSection'),
        icon: Icons.monitor_heart_outlined,
        note: _ft(context, 'monitorNote'),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _button(
              'newProject',
              () => _form(
                _ft(context, 'newProject'),
                [_FundField('name', _ft(context, 'name'))],
                (v) => r.saveProject(
                  'local:${DateTime.now().microsecondsSinceEpoch}',
                  v['name']!,
                ),
              ),
              icon: Icons.add,
            ),
          ),
          for (final e in r.projects.entries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(e.value),
              subtitle: Text(
                '${r.settings[e.key]?['enabled'] == true ? _ft(context, 'enabled') : _ft(context, 'disabled')} · ${r.settings[e.key]?['seconds'] ?? 300} s',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.settings_outlined, size: 20),
                onPressed: () => _form(
                  e.value,
                  [
                    _FundField(
                      'enabled',
                      _ft(context, 'monitor'),
                      value: '${r.settings[e.key]?['enabled'] == true}',
                      options: [
                        ('false', _ft(context, 'disabled')),
                        ('true', _ft(context, 'enabled')),
                      ],
                    ),
                    _FundField(
                      'seconds',
                      _ft(context, 'interval'),
                      value: '${r.settings[e.key]?['seconds'] ?? 300}',
                    ),
                  ],
                  (v) => r.configureMonitor(
                    e.key,
                    v['enabled'] == 'true',
                    seconds: int.parse(v['seconds']!),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _resourceSection(
        title: _ft(context, 'resourceAccount'),
        icon: Icons.bolt_outlined,
        note: _ft(context, 'resourceNote'),
        children: [
          for (final a in r.accounts.values.where(
            (a) =>
                a.binding.purpose == FundPurpose.fee ||
                a.binding.purpose == FundPurpose.resource,
          ))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${a.primary.label} · ${_ft(context, 'purpose_${a.binding.purpose.name}')}',
              ),
              subtitle: SelectableText(
                '${fundNetwork(a.chain).name} · ${a.address}',
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      _resourceSection(
        title: _ft(context, 'provider'),
        icon: Icons.hub_outlined,
        note: _ft(context, 'providerNote'),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('fund-add-provider'),
              onPressed: () => _editProvider(),
              icon: const Icon(Icons.add, size: 18),
              label: Text(_ft(context, 'add')),
            ),
          ),
          for (final provider in c.providers.values)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(provider.name),
              subtitle: Text(
                _ft(context, provider.enabled ? 'enabled' : 'disabled'),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => _editProvider(provider),
              ),
            ),
        ],
      ),
    ],
  );

  Future<void> _editProvider([RentalProviderConfig? provider]) => _form(
    _ft(context, 'provider'),
    [
      _FundField('name', _ft(context, 'name'), value: provider?.name ?? ''),
      _FundField(
        'config',
        _ft(context, 'providerConfig'),
        value: const JsonEncoder.withIndent(
          '  ',
        ).convert(provider?.config ?? _rentalTemplate),
        lines: 15,
      ),
      _FundField('key', _ft(context, 'apiKey'), secret: true),
    ],
    (v) async {
      final config = Map<String, Object?>.from(jsonDecode(v['config']!) as Map);
      final p = RentalProviderConfig(
        id: provider?.id ?? 'http:${DateTime.now().microsecondsSinceEpoch}',
        name: v['name']!,
        config: config,
      );
      await c.saveProvider(p, v['key']!.isEmpty ? null : v['key']);
    },
    note: _ft(context, 'providerNote'),
  );
}

Widget _fundStepTile(
  BuildContext context,
  SweepStep s,
  FundRepository r, {
  VoidCallback? onResolve,
  String? policyName,
}) {
  final chain =
          r.accounts[s.source]?.chain ?? int.parse(s.source.split(':').first),
      network = fundNetwork(chain);
  return ListTile(
    title: Text(
      '${_ft(context, 'kind_${s.kind}')} · ${_ft(context, 'state_${s.state}')}',
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(network.name),
        if (policyName != null) Text('Omni · $policyName'),
        if (s.token != null) SelectableText(s.token!.contract),
        SelectableText(
          '${r.accounts[s.source]?.address ?? s.source} → ${s.recipient}',
        ),
        Text(
          '${_ft(context, 'amount')}: ${s.kind == 'rentWait' ? s.amount.toString() : _fundAmount(s.amount, s.token?.decimals ?? network.nativeDecimals)} ${s.kind == 'rentWait' ? s.resource : s.token?.symbol ?? network.nativeSymbol}${s.resource.isEmpty || s.kind == 'rentWait' ? '' : ' · ${s.resource}'}',
        ),
        Text(
          '${_ft(context, 'fee')}: ${_fundAmount(s.feeLimit, network.nativeDecimals)} ${network.nativeSymbol}',
        ),
        if (s.estimatedFee != null)
          Text(
            '${_ft(context, 'estimatedFee')}: ${_fundAmount(s.estimatedFee!, network.nativeDecimals)} ${network.nativeSymbol}',
          ),
        if (s.actualFee != null)
          Text(
            '${_ft(context, 'actualFee')}: ${_fundAmount(s.actualFee!, network.nativeDecimals)} ${network.nativeSymbol}',
          ),
        if (s.kind == 'rentOrder') ...[
          SelectableText(
            '${_ft(context, 'rentalOrderId')}: ${s.orderId.isEmpty ? '—' : s.orderId}',
          ),
          SelectableText('${_ft(context, 'rentalRequestId')}: ${s.id}'),
        ],
        if (s.manualReason.isNotEmpty)
          Text('${_ft(context, 'releaseReason')}: ${s.manualReason}'),
        if (onResolve != null)
          OutlinedButton(
            onPressed: onResolve,
            child: Text(_ft(context, 'resolveRental')),
          ),
        if (s.error.isNotEmpty) Text(_fundReason(context, s.error)),
        if (s.signed != null) ...[
          SelectableText('${_ft(context, 'hash')}: ${s.signed!.hash}'),
          _TransactionLink(network: network, hash: s.signed!.hash),
        ],
      ],
    ),
  );
}

class _SweepReview extends StatefulWidget {
  const _SweepReview({
    required this.controller,
    required this.plan,
    this.automatic,
  });
  final FundController controller;
  final SweepPlan plan;
  final AutomaticSweepRule? automatic;
  @override
  State<_SweepReview> createState() => _SweepReviewState();
}

class _SweepReviewState extends State<_SweepReview> {
  bool busy = false;
  String? error;
  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: _fundTheme(context).surface,
    shape: _fundDialogShape(context),
    title: Text(_ft(context, widget.plan.oneTime ? 'oneTimeSweep' : 'preview')),
    content: SizedBox(
      width: 850,
      height: 520,
      child: ListView(
        children: [
          if (widget.automatic case final auto?) ...[
            Text(_ft(context, 'autoForeground')),
            Text(
              '${fundNetwork(auto.policy.chain).name} · ${auto.policy.token?.symbol ?? fundNetwork(auto.policy.chain).nativeSymbol}',
            ),
            Text('${auto.policy.project} / ${auto.policy.platform}'),
            SelectableText(auto.policy.recipient),
            Text('${_ft(context, 'feeAccount')} · ${auto.feeWallet}'),
            if (auto.policy.resourceAccount.isNotEmpty)
              Text(
                '${_ft(context, 'resourceAccount')} · ${auto.policy.resourceAccount}',
              ),
            if (auto.policy.rental.isNotEmpty)
              Text(
                '${_ft(context, 'provider')} · ${widget.controller.providers[auto.policy.rental]?.name ?? auto.policy.rental}',
              ),
            Text(
              '${_ft(context, 'autoAmountCap')} · ${_fundAmount(auto.dailyAmount, auto.policy.token?.decimals ?? fundNetwork(auto.policy.chain).nativeDecimals)}',
            ),
            Text(
              '${_ft(context, 'dailyCap')} · ${_fundAmount(auto.dailyFees, fundNetwork(auto.policy.chain).nativeDecimals)} ${fundNetwork(auto.policy.chain).nativeSymbol}',
            ),
          ] else
            Text(_ft(context, 'previewNote')),
          if (widget.plan.oneTime && widget.plan.steps.isNotEmpty)
            Text(
              '${_ft(context, 'sweepAddressCount')}: ${widget.plan.steps.where((s) => s.kind == 'transfer').map((s) => s.source).toSet().length}',
            ),
          if (widget.plan.steps.any(
            (s) => s.source.startsWith('${tronMainnetNetwork.id}:'),
          ))
            Text(_ft(context, 'tronBudgetNote')),
          for (final id
              in widget.plan.steps
                  .map((s) => int.parse(s.source.split(':').first))
                  .toSet())
            Text(
              '${_ft(context, 'totalFee')}: ${_fundAmount(widget.plan.steps.where((s) => s.source.startsWith('$id:')).fold<BigInt>(BigInt.zero, (sum, s) => sum + s.feeLimit + (s.kind == 'rentOrder' ? s.amount : BigInt.zero)), fundNetwork(id).nativeDecimals)} ${fundNetwork(id).nativeSymbol}',
            ),
          for (final e in widget.plan.releases.entries)
            Text('${_ft(context, 'releaseReason')}: ${e.key} · ${e.value}'),

          if (widget.plan.steps.isEmpty) Text(_ft(context, 'noSteps')),
          for (final s in widget.plan.steps)
            _fundStepTile(
              context,
              s,
              widget.controller.repository,
              policyName: widget.plan.platformPolicyIds.contains(s.policy)
                  ? (widget.plan.policies[s.policy]?['name'] as String?)
                  : null,
            ),
          for (final e in widget.plan.skipped.entries)
            ListTile(
              title: SelectableText(e.key),
              subtitle: Text(
                '${_ft(context, 'skipped')}: ${_fundReason(context, e.value)}',
              ),
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(_ft(context, 'cancel')),
      ),
      FilledButton(
        key: const ValueKey('fund-confirm-sweep'),
        onPressed: busy || widget.automatic == null && widget.plan.steps.isEmpty
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  final protection =
                      widget.controller.repository.vault.protection;
                  if (widget.automatic case final rule?) {
                    final approval = await _reviewWalletOperation(
                      context,
                      protection!,
                      WalletApprovalPurpose.configure,
                      rule.revision,
                    );
                    if (approval == null || !mounted) return;
                    await widget.controller.automation.enable(
                      rule,
                      approval: approval,
                    );
                    if (context.mounted) Navigator.pop(context);
                    return;
                  }
                  final authorization = protection == null
                      ? null
                      : await _reviewWalletOperation(
                          context,
                          protection,
                          WalletApprovalPurpose.sweep,
                          widget.plan.id,
                        );
                  if (!mounted || protection != null && authorization == null) {
                    return;
                  }
                  await widget.controller.approve(
                    widget.plan,
                    authorization: authorization,
                  );
                  if (context.mounted) Navigator.pop(context, true);
                  unawaited(widget.controller.execute(widget.plan));
                } catch (e) {
                  if (mounted) setState(() => error = _fundError(context, e));
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(
          _ft(context, widget.automatic == null ? 'confirm' : 'autoEnable'),
        ),
      ),
    ],
  );
}

const _rentalTemplate = <String, Object?>{
  'enabled': false,
  'paymentMode': 'prepaid',
  'resources': ['ENERGY', 'BANDWIDTH'],
  'queryByClientRequestId': true,
  'headers': {'Authorization': r'Bearer ${apiKey}'},
  'paymentAddresses': <String>[],
  'quote': {
    'method': 'POST',
    'url': 'https://provider.example/quote',
    'request': {
      'receiver': r'${receiver}',
      'resource': r'${resource}',
      'units': r'${units}',
      'duration': r'${duration}',
    },
    'fields': {
      'id': 'data.quote_id',
      'units': 'data.units',
      'price': 'data.price_sun',
      'expiresAt': 'data.expires_at_ms',
      'paymentAddress': 'data.payment_address',
    },
  },
  'create': {
    'method': 'POST',
    'url': 'https://provider.example/orders',
    'request': {
      'quote_id': r'${quoteId}',
      'receiver': r'${receiver}',
      'resource': r'${resource}',
      'units': r'${units}',
      'duration': r'${duration}',
      'client_request_id': r'${clientRequestId}',
    },
    'fields': {
      'orderId': 'data.order_id',
      'status': 'data.status',
      'price': 'data.price_sun',
      'paymentAddress': 'data.payment_address',
    },
  },
  'query': {
    'method': 'GET',
    'url': 'https://provider.example/orders/query',
    'request': {
      'order_id': r'${orderId}',
      'client_request_id': r'${clientRequestId}',
    },
    'fields': {'orderId': 'data.order_id', 'status': 'data.status'},
  },
  'statusMap': {
    'ready': ['ready', 'completed'],
    'pending': ['pending', 'paid'],
    'failed': ['failed', 'cancelled'],
  },
};
