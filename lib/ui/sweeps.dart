part of '../main.dart';

typedef _SweepDraft = ({
  RecurringSweepCadence? cadence,
  SweepTargets targets,
  Set<String> assets,
  SweepSources sources,
  Map<String, BigInt> thresholds,
});

int _sweepChain(String asset) => int.parse(asset.split(':').first);

String _sweepAssetLabel(String key, TokenDefinition? token) {
  final network = fundNetwork(_sweepChain(key));
  final chain = network.isTron ? 'TRON' : 'BSC';
  return '${token?.symbol ?? network.nativeSymbol} · $chain';
}

class _NewSweep extends StatefulWidget {
  const _NewSweep({
    required this.options,
    required this.catalog,
    required this.recurringAvailable,
  });
  final List<SweepSourceOption> options;
  final Map<String, TokenDefinition?> catalog;
  final bool recurringAvailable;

  @override
  State<_NewSweep> createState() => _NewSweepState();
}

class _NewSweepState extends State<_NewSweep> {
  bool recurring = false, allAccounts = true;
  RecurringSweepCadence cadence = RecurringSweepCadence.weekly;
  final assets = <String>{};
  final selected = <SweepSourceKey>{};
  final search = <SweepSourceKind, TextEditingController>{};
  late final allSources = SweepSources.select(widget.options);
  SweepSources get sources => allAccounts
      ? allSources
      : SweepSources.select(widget.options, selected: selected);
  final recipients = <int, TextEditingController>{};
  final fees = <int, TextEditingController>{};
  final thresholds = <String, TextEditingController>{};
  String? error;

  Set<int> get chains => assets.map(_sweepChain).toSet();

  @override
  void dispose() {
    for (final controller in [
      ...recipients.values,
      ...fees.values,
      ...thresholds.values,
      ...search.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    try {
      if (assets.isEmpty) throw const FundsException('sweep_assets_required');
      final targets = <int, ({String recipient, BigInt feeCap})>{};
      final scope = sources;
      if (scope.accounts.isEmpty) {
        throw const FundsException('sweep_sources_required');
      }
      if (!scope.chains.containsAll(chains)) {
        throw const FundsException('no_sweep_wallets');
      }
      final walletChains = scope.walletChains;
      for (final chain in chains.where(walletChains.contains)) {
        final network = fundNetwork(chain);
        final destination = recipients[chain]!.text.trim();
        network.validateAddress(destination);
        final fee = network.parseAmount(fees[chain]!.text);
        if (fee <= BigInt.zero) throw const FundsException('invalid_policy');
        targets[chain] = (recipient: destination, feeCap: fee);
      }
      final amounts = <String, BigInt>{};
      if (recurring && cadence == RecurringSweepCadence.threshold) {
        for (final key in assets) {
          final input = thresholds[key]!.text.trim();
          if (input.isEmpty) {
            throw const FundsException('sweep_threshold_required');
          }
          final amount = parseNativeAmount(
            input,
            widget.catalog[key]?.decimals ??
                fundNetwork(_sweepChain(key)).nativeDecimals,
          );
          if (amount <= BigInt.zero) {
            throw const FundsException('sweep_threshold_required');
          }
          amounts[key] = amount;
        }
      }
      closeWalletPanel(context, (
        cadence: recurring ? cadence : null,
        targets: targets,
        assets: Set<String>.of(assets),
        sources: scope,
        thresholds: amounts,
      ));
    } catch (e) {
      setState(() => error = _fundError(context, e));
    }
  }

  Widget _sourceSection(
    SweepSourceKind kind,
    String label, {
    bool platforms = false,
  }) {
    final kinds = platforms
        ? const [SweepSourceKind.omni, SweepSourceKind.importTag]
        : [kind];
    final options = widget.options
        .where((option) => kinds.contains(option.kind))
        .toList();
    final count = options
        .where((option) => selected.contains(option.key))
        .length;
    return ExpansionTile(
      key: ValueKey('sweep-sources-${kind.name}'),
      tilePadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: count > 0 ? Text('$count / ${options.length}') : null,
      children: [
        if (options.isNotEmpty)
          TextField(
            key: ValueKey('sweep-search-${kind.name}'),
            controller: search.putIfAbsent(kind, TextEditingController.new),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: _ft(context, 'sweepSourceSearch'),
            ),
          ),
        const SizedBox(height: 6),
        Builder(
          builder: (context) {
            final query = search[kind]?.text.trim().toLowerCase() ?? '';
            final visible = options
                .where((option) => option.label.toLowerCase().contains(query))
                .toList();
            final rows = <Widget Function()>[
              for (final group in kinds) ...[
                if (platforms)
                  () => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      _ft(
                        context,
                        group == SweepSourceKind.omni
                            ? 'sweepOmniPlatforms'
                            : 'sweepImportTags',
                      ),
                    ),
                  ),
                if (!visible.any((option) => option.kind == group))
                  () => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_ft(context, 'empty')),
                  ),
                for (final option in visible.where(
                  (option) => option.kind == group,
                ))
                  () => CheckboxListTile(
                    key: ValueKey((option.key.$1.name, option.key.$2)),
                    contentPadding: EdgeInsets.zero,
                    title: Text(option.label),
                    subtitle: Text(
                      AppLocalizations.of(
                        context,
                      ).omniPoolBatchAddressCount(option.addressCount),
                    ),
                    value: selected.contains(option.key),
                    onChanged: (checked) => setState(() {
                      if (checked == true) {
                        selected.add(option.key);
                      } else {
                        selected.remove(option.key);
                      }
                    }),
                  ),
              ],
            ];
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.builder(
                primary: false,
                shrinkWrap: true,
                itemCount: rows.length,
                itemBuilder: (_, index) => rows[index](),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final scope = sources;
    final walletChains = scope.walletChains;
    final styles = Theme.of(context).textTheme;
    final recurringAmount =
        recurring && cadence == RecurringSweepCadence.threshold;
    return WalletPanel(
      theme: _fundTheme(context),
      title: _ft(context, 'newSweep'),
      footer: FilledButton(
        key: const ValueKey('submit-new-sweep'),
        onPressed: _submit,
        child: Text(_ft(context, recurring ? 'reviewSchedule' : 'preview')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final mode in [false, true])
                ChoiceChip(
                  key: ValueKey(
                    mode ? 'sweep-mode-recurring' : 'sweep-mode-once',
                  ),
                  selected: recurring == mode,
                  label: Text(
                    _ft(context, mode ? 'recurringSweep' : 'oneTimeSweep'),
                  ),
                  onSelected: mode && !widget.recurringAvailable
                      ? null
                      : (selected) {
                          if (selected) setState(() => recurring = mode);
                        },
                ),
            ],
          ),
          if (recurring) ...[
            const SizedBox(height: 16),
            Text(_ft(context, 'sweepSchedulePreset'), style: styles.titleSmall),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final option in RecurringSweepCadence.values)
                  ChoiceChip(
                    key: ValueKey('sweep-preset-${option.name}'),
                    selected: cadence == option,
                    label: Text(_ft(context, 'sweep_${option.name}')),
                    onSelected: (selected) {
                      if (selected) setState(() => cadence = option);
                    },
                  ),
              ],
            ),
            Text(
              _ft(context, recurringAmount ? 'thresholdNote' : 'recurringNote'),
              style: styles.bodySmall,
            ),
          ],
          const SizedBox(height: 18),
          Text(_ft(context, 'sweepAssets'), style: styles.titleSmall),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final e in widget.catalog.entries)
                Tooltip(
                  message:
                      e.value?.contract ?? fundNetwork(_sweepChain(e.key)).name,
                  child: FilterChip(
                    key: ValueKey('sweep-asset-${e.key}'),
                    label: Text(_sweepAssetLabel(e.key, e.value)),
                    selected: assets.contains(e.key),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        assets.add(e.key);
                      } else {
                        assets.remove(e.key);
                      }
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(_ft(context, 'sweepScope'), style: styles.titleSmall),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final all in [true, false])
                ChoiceChip(
                  key: ValueKey(all ? 'sweep-scope-all' : 'sweep-scope-custom'),
                  selected: allAccounts == all,
                  label: Text(
                    _ft(
                      context,
                      all ? 'sweepAllSources' : 'sweepCustomSources',
                    ),
                  ),
                  onSelected: (checked) {
                    if (checked) setState(() => allAccounts = all);
                  },
                ),
            ],
          ),
          if (!allAccounts) ...[
            _sourceSection(SweepSourceKind.mnemonic, s.manageMnemonicCategory),
            _sourceSection(
              SweepSourceKind.privateKey,
              s.managePrivateKeyCategory,
            ),
            _sourceSection(
              SweepSourceKind.omni,
              _ft(context, 'platform'),
              platforms: true,
            ),
          ],
          if (scope.platforms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _ft(context, 'sweepPlatformPolicyNote'),
              style: styles.bodySmall,
            ),
          ],
          for (final chain in chains.where(walletChains.contains)) ...[
            const SizedBox(height: 12),
            TextField(
              key: ValueKey('sweep-recipient-$chain'),
              controller: recipients.putIfAbsent(
                chain,
                TextEditingController.new,
              ),
              autocorrect: false,
              decoration: InputDecoration(
                labelText:
                    '${fundNetwork(chain).name} · ${_ft(context, 'recipient')}',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: fees.putIfAbsent(
                chain,
                () => TextEditingController(
                  text: fundNetwork(chain).isTron ? '100' : '0.01',
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText:
                    '${_ft(context, recurring ? 'sweepRunFeeCap' : 'feeCapPerTransfer')} (${fundNetwork(chain).nativeSymbol})',
              ),
            ),
          ],
          if (recurringAmount)
            for (final asset in assets) ...[
              const SizedBox(height: 12),
              TextField(
                key: ValueKey('sweep-threshold-$asset'),
                controller: thresholds.putIfAbsent(
                  asset,
                  () => TextEditingController(
                    text:
                        {'USDT', 'USDC'}.contains(widget.catalog[asset]?.symbol)
                        ? '1000'
                        : '',
                  ),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      '${_ft(context, 'sweepThreshold')} · ${_sweepAssetLabel(asset, widget.catalog[asset])}',
                ),
              ),
            ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: TextStyle(color: _fundTheme(context).danger)),
          ],
        ],
      ),
    );
  }
}
