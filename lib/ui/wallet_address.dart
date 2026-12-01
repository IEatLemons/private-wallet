part of '../main.dart';

extension _WalletAddressNavigation on _WalletShellState {
  void _showWalletAddress(WalletEntry entry, EvmNetwork network) {
    final address = entry.addressFor(network);
    unawaited(
      _showAddressDetails(
        address: address,
        label: entry.displayName,
        network: network,
        signer: entry.legacyAddressMode
            ? null
            : () => vault.signingWalletAccount(entry.id),
        readOnlyReason: entry.legacyAddressMode
            ? AppLocalizations.of(context).legacyAddressBadge
            : null,
      ),
    );
  }

  Future<void> _showOmniAddress(
    String project,
    String platform,
    EvmNetwork network,
    String address,
    List<String> metadata,
  ) async {
    final repository = funds.repository;
    final key = fundAccountKey(network.id, address);
    Future<FundAccount> readSource() async {
      await funds.initialize();
      await repository.refreshSources();
      final source = repository.accounts[key];
      if (source == null ||
          !source.sources.any(
            (s) =>
                s.kind == 'pool' &&
                s.project == project &&
                s.platform == platform,
          )) {
        throw const FundsException('source_missing');
      }
      return source;
    }

    FundAccount? source;
    try {
      source = await readSource();
    } catch (_) {
      // Known public addresses can still be inspected without a verified signer.
    }
    if (!mounted) return;
    final strings = AppLocalizations.of(context);
    final signable =
        source?.collectionSource != null && source?.needsRelease == false;
    final reason = source?.binding.frozen == true
        ? _ft(context, 'frozen')
        : source?.conflict == true || source?.needsRelease == true
        ? _ft(context, source!.conflict ? 'conflict' : 'release_required')
        : source == null
        ? _ft(context, 'binding_changed')
        : strings.omniConnectionMissingSeed;
    await _showAddressDetails(
      address: address,
      label: '${repository.projects[project] ?? project} · $platform',
      network: network,
      metadata: metadata,
      readOnlyReason: signable ? null : reason,
      signer: signable
          ? () async {
              final current = await readSource();
              await repository.validateCurrent(current);
              if (current.collectionSource == null || current.needsRelease) {
                throw const FundsException('binding_changed');
              }
              return repository.signingAccount(current, nativePoolOnly: true);
            }
          : null,
    );
  }

  Future<void> _showAddressDetails({
    required String address,
    required String label,
    required EvmNetwork network,
    Future<WalletAccount> Function()? signer,
    String? readOnlyReason,
    List<String> metadata = const [],
  }) => showWalletPanel<void>(
    context: context,
    width: 620,
    builder: (_) => _WalletAddressDetails(
      shell: this,
      address: address,
      label: label,
      network: network,
      signer: signer,
      readOnlyReason: readOnlyReason,
      metadata: metadata,
    ),
  );

  void _receiveAt(String name, EvmNetwork network, String address) {
    unawaited(
      showWalletPanel<void>(
        context: context,
        builder: (context) => ActionSheet(
          action: WalletAction.receive,
          theme: theme,
          walletName: name,
          network: network,
          address: address,
          onConfirm: () {
            Navigator.of(context).pop();
            Clipboard.setData(ClipboardData(text: address));
            _showMessage(const WalletMessage(MessageCode.msgAddressCopied));
          },
        ),
      ),
    );
  }
}

class _WalletAddressDetails extends StatefulWidget {
  const _WalletAddressDetails({
    required this.shell,
    required this.address,
    required this.label,
    required this.network,
    this.signer,
    this.readOnlyReason,
    required this.metadata,
  });

  final _WalletShellState shell;
  final String address, label;
  final EvmNetwork network;
  final Future<WalletAccount> Function()? signer;
  final String? readOnlyReason;
  final List<String> metadata;

  @override
  State<_WalletAddressDetails> createState() => _WalletAddressDetailsState();
}

class _WalletAddressDetailsState extends State<_WalletAddressDetails> {
  late final rpc = widget.shell.funds.makeService(widget.network.id);
  late final tokens = widget.shell.watchedTokens
      .where((token) => token.networkId == widget.network.id)
      .toList();
  final balances = <String, BigInt?>{};
  bool _loading = true;
  DateTime? _attempted;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(widget.shell.funds.initialize().catchError((Object _) {}));
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    Future<BigInt?> tryQuery(Future<BigInt> Function() run) async {
      try {
        return await run();
      } catch (_) {
        return null;
      }
    }

    final result = await Future.wait([
      tryQuery(
        () async =>
            (await rpc.getNativeBalanceForAddress(widget.address)).getInWei,
      ),
      for (final token in tokens)
        tryQuery(() => rpc.getTokenBalanceForAddress(widget.address, token)),
    ]);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _attempted = DateTime.now();
      balances['native'] = result.first;
      for (var i = 0; i < tokens.length; i++) {
        balances[tokens[i].key] = result[i + 1];
      }
    });
  }

  Future<void> _send(TokenDefinition? token) async {
    final signer = widget.signer;
    if (signer == null) return;
    final shell = widget.shell;
    final current = shell.activeEntry?.id;
    final network = shell.selectedNetwork?.id;
    await shell._showAddressSend(
      service: rpc,
      address: widget.address,
      signer: signer,
      token: token,
      balance: balances[token?.key ?? 'native'],
      check: () {
        if (!mounted ||
            !shell.mounted ||
            shell.activeEntry?.id != current ||
            shell.selectedNetwork?.id != network) {
          throw const WalletInputException(
            MessageCode.msgTheAccountHasChangedReopenThisAsset,
          );
        }
      },
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final network = widget.network;
    final address = widget.address;
    final shell = widget.shell;
    final chainKey = fundAccountKey(network.id, address);
    return WalletPanel(
      theme: shell.theme,
      title: widget.label,
      subtitle: network.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(address),
          for (final item in widget.metadata) SelectableText(item),
          if (widget.readOnlyReason case final reason?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${_ft(context, 'watchOnly')} · $reason'),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_ft(context, 'signable')),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (widget.signer != null)
                FilledButton.icon(
                  onPressed: () =>
                      shell._receiveAt(widget.label, network, address),
                  icon: const Icon(Icons.qr_code),
                  label: Text(s.msgReceive),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: address));
                  if (mounted) {
                    shell._showMessage(
                      const WalletMessage(MessageCode.msgAddressCopied),
                    );
                  }
                },
                icon: const Icon(Icons.copy_outlined),
                label: Text(s.omniDashboardCopyAddress),
              ),
              OutlinedButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
                label: Text(s.msgRefreshAssets),
              ),
              if (network.explorerAddress(address) case final url?)
                _AddressExplorerButton(url: url),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_attempted case final time?)
            Text(
              '${s.walletAddressChecked} · ${DateFormat.yMd().add_jm().format(time)}',
            ),
          for (final token in [null, ...tokens])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(token?.symbol ?? network.nativeSymbol),
              subtitle: Text(switch (balances[token?.key ?? 'native']) {
                final units? => _fundAmount(
                  units,
                  token?.decimals ?? network.nativeDecimals,
                ),
                _ => '—',
              }),
              trailing: widget.signer == null
                  ? null
                  : TextButton(
                      onPressed: () => _send(token),
                      child: Text(s.msgSend),
                    ),
            ),
          const Divider(),
          ListenableBuilder(
            listenable: shell.funds,
            builder: (context, _) {
              final transactions =
                  shell.funds.singleTransactions.values
                      .where((row) => row['source'] == chainKey)
                      .toList()
                    ..sort(
                      (a, b) => (b['createdAt'] as int? ?? 0).compareTo(
                        a['createdAt'] as int? ?? 0,
                      ),
                    );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.activityTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (transactions.isEmpty) Text(_ft(context, 'empty')),
                  for (final row in transactions.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_ft(context, 'state_${row['state']}')),
                      subtitle: _TransactionLink(
                        network: network,
                        hash: row['hash'] as String,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
