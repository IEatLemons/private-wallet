part of '../main.dart';

String _omniS3StatusLabel(
  AppLocalizations strings,
  OmniPoolS3PlatformStatus status,
) {
  final time = status.verifiedAt;
  return [
    if (status.pending) strings.omniS3Pending,
    if (time != null)
      '${strings.omniS3Verified} · ${DateFormat.yMd(strings.localeName).add_Hm().format(time.toLocal())}',
  ].join(' · ');
}

class _OmniPoolS3Center extends StatefulWidget {
  const _OmniPoolS3Center({
    required this.pools,
    required this.projects,
    required this.selected,
    this.connection,
  });

  final OmniPoolConnection? connection;
  final OmniAddressPools pools;
  final List<OmniPoolProject> projects;
  final (String?, String?) selected;

  @override
  State<_OmniPoolS3Center> createState() => _OmniPoolS3CenterState();
}

class _OmniPoolS3CenterState extends State<_OmniPoolS3Center> {
  final _endpoint = TextEditingController();
  final _bucket = TextEditingController();
  final _prefix = TextEditingController(text: 'asterkeel');
  final _region = TextEditingController(text: 'us-east-1');
  final _access = TextEditingController();
  final _secret = TextEditingController();
  final _recovery = TextEditingController();
  OmniPoolS3Settings? _settings;
  bool _editing = false;
  bool _busy = true;
  bool _hasSeed = false;
  String? _error, _notice, _generatedKey;
  OmniPoolS3PlatformStatus? _status;
  List<OmniPoolS3Version>? _versions;
  OmniPoolS3Version? _version;

  late final _platforms = [
    for (final project in widget.projects)
      if (!project.archived)
        for (final platform in project.platforms) (project, platform),
  ];
  int? _selection;

  AppLocalizations get _strings => AppLocalizations.of(context);
  OmniPoolS3Backups get _backups => widget.pools.s3Backups;

  @override
  void initState() {
    super.initState();
    final selected = _platforms.indexWhere(
      (item) => (item.$1.id, item.$2.code) == widget.selected,
    );
    if (_platforms.isNotEmpty) _selection = selected < 0 ? 0 : selected;
    unawaited(
      _execute(() async {
        final settings = await _backups.settings(widget.connection);
        if (!mounted) return;
        _settings = settings;
        _editing = settings == null;
        if (settings != null) {
          _endpoint.text = settings.endpoint;
          _bucket.text = settings.bucket;
          _prefix.text = settings.prefix;
          _region.text = settings.region;
        }
        await _readPlatform();
      }),
    );
  }

  @override
  void dispose() {
    for (final field in [
      _endpoint,
      _bucket,
      _prefix,
      _region,
      _access,
      _secret,
      _recovery,
    ]) {
      field.dispose();
    }
    _generatedKey = null;
    super.dispose();
  }

  Future<void> _execute(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = _notice = null;
    });
    try {
      await action();
    } on AddressPoolException catch (error) {
      if (mounted) {
        _error =
            _omniRequestErrorText(_strings, error.code) ??
            _strings.omniS3Invalid;
      }
    } catch (_) {
      if (mounted) _error = _strings.omniS3Invalid;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _readPlatform() async {
    final index = _selection;
    if (index == null) return;
    final (project, platform) = _platforms[index];
    final hasSeed = await widget.pools.hasSeed(
      project.connection,
      platform.code,
    );
    final status = await _backups.status(project.connection, platform.code);
    if (!mounted) return;
    _hasSeed = hasSeed;
    _status = status;
    _versions = null;
    _version = null;
    _recovery.clear();
  }

  Future<void> _connect({
    required bool createKey,
    bool useExisting = false,
  }) async {
    await _execute(() async {
      final target = OmniPoolS3Target(
        endpoint: _endpoint.text,
        bucket: _bucket.text.trim(),
        prefix: _prefix.text.trim(),
        region: _region.text.trim(),
        accessKey: _access.text.trim(),
        secretKey: _secret.text.trim(),
      );
      String? recovery;
      if (useExisting) {
        recovery = await showDialog<String>(
          context: context,
          builder: (_) => _OmniPoolSecretDialog(
            restore: true,
            title: _strings.omniS3RecoveryKey,
          ),
        );
        if (recovery == null || !mounted) return;
        recovery = recovery.trim();
      } else if (createKey) {
        recovery = _generatedKey ??= _backups.newRecoveryKey();
        final saved = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(_strings.omniS3RecoveryKey),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_strings.omniS3SaveKey),
                const SizedBox(height: 12),
                SelectableText(
                  recovery!,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(_strings.manageCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(_strings.omniS3KeySaved),
              ),
            ],
          ),
        );
        if (saved != true || !mounted) return;
      }
      await _backups.connect(
        target,
        recoveryKey: recovery,
        connection: widget.connection,
        unlockExisting: useExisting,
      );
      final settings = await _backups.settings(widget.connection);
      if (!mounted) return;
      _generatedKey = null;
      _access.clear();
      _secret.clear();
      _settings = settings;
      _editing = false;
      _endpoint.text = settings!.endpoint;
      await _readPlatform();
      if (mounted) _notice = _strings.omniS3Connected;
    });
  }

  Future<void> _findVersions() async {
    final (project, platform) = _platforms[_selection!];
    _version = null;
    _versions = null;
    await _execute(() async {
      final versions = await _backups.versions(
        project.connection,
        platform.code,
        _recovery.text.trim(),
      );
      if (!mounted) return;
      _versions = versions;
      _version = versions.firstOrNull;
    });
  }

  Future<void> _restore() async {
    final (project, platform) = _platforms[_selection!];
    final selected = _version!;
    await _execute(() async {
      await _backups.restore(
        project.connection,
        platform.code,
        selected,
        _recovery.text.trim(),
      );
      if (!mounted) return;
      await _readPlatform();
      if (mounted) _notice = _strings.omniS3Restored;
    });
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool secret = false,
    String? hint,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      enabled: !_busy,
      obscureText: secret,
      enableSuggestions: false,
      autocorrect: false,
      decoration: InputDecoration(labelText: label, hintText: hint),
      onChanged: onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = _strings;
    final settings = _settings;
    final selection = _selection;
    final title = Theme.of(context).textTheme.titleMedium;
    return WalletPanel(
      theme: _omniDashboardTheme(context),
      title: s.omniS3Center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          if (_error case final error?)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_notice case final notice?) Text(notice),
          const SizedBox(height: 12),
          if (_editing) ...[
            Text(s.omniS3Destination, style: title),
            const SizedBox(height: 8),
            Text(s.omniS3SetupHelp),
            const SizedBox(height: 12),
            _field(_endpoint, s.omniS3Endpoint, hint: 'http://127.0.0.1:9000'),
            _field(_bucket, s.omniS3Bucket),
            _field(_prefix, s.omniS3Prefix),
            _field(_region, s.omniS3Region),
            _field(_access, s.omniS3AccessKey),
            _field(_secret, s.omniS3SecretKey, secret: true),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _connect(createKey: settings?.canBackup != true),
                  child: Text(
                    settings?.canBackup == true
                        ? s.omniS3Connect
                        : s.omniS3CreateKey,
                  ),
                ),
                if (settings?.canBackup != true)
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _connect(
                            createKey: false,
                            useExisting: widget.connection != null,
                          ),
                    child: Text(
                      widget.connection == null
                          ? s.omniS3RestoreOnly
                          : s.omniConnectionUseKey,
                    ),
                  ),
                if (widget.connection != null && settings?.canBackup != true)
                  TextButton(
                    onPressed: _busy ? null : () => _connect(createKey: false),
                    child: Text(s.omniS3RestoreOnly),
                  ),
                if (settings != null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _access.clear();
                            _secret.clear();
                            _editing = false;
                          }),
                    child: Text(s.manageCancel),
                  ),
              ],
            ),
          ] else if (settings != null) ...[
            Text(s.omniS3Destination, style: title),
            const SizedBox(height: 8),
            SelectableText(
              '${settings.endpoint}/${settings.bucket}/${settings.prefix}',
            ),
            Text(settings.local ? s.omniS3Local : s.omniS3Remote),
            const SizedBox(height: 4),
            Text(settings.canBackup ? s.omniS3Automatic : s.omniS3RestoreOnly),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _busy ? null : () => setState(() => _editing = true),
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: Text(s.omniS3Configure),
              ),
            ),
            const Divider(),
            ExpansionTile(
              title: Text(s.omniConnectionManualRecovery, style: title),
              tilePadding: EdgeInsets.zero,
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                if (selection == null)
                  Text(s.omniS3NoPlatforms)
                else ...[
                  DropdownButtonFormField<int>(
                    initialValue: selection,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.omniS3Platform),
                    items: [
                      for (var i = 0; i < _platforms.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            '${_platforms[i].$1.name} / ${_platforms[i].$2.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _busy
                        ? null
                        : (index) {
                            _selection = index;
                            unawaited(_execute(_readPlatform));
                          },
                  ),
                  const SizedBox(height: 8),
                  if (_status case final status?)
                    Text(_omniS3StatusLabel(s, status)),
                  if (_hasSeed)
                    Text(s.omniS3ExistingWallet)
                  else ...[
                    const SizedBox(height: 8),
                    _field(
                      _recovery,
                      s.omniS3RecoveryKey,
                      secret: true,
                      onChanged: (_) {
                        if (_versions != null) {
                          setState(() {
                            _versions = null;
                            _version = null;
                          });
                        }
                      },
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton(
                        onPressed: _busy ? null : _findVersions,
                        child: Text(s.omniS3FindVersions),
                      ),
                    ),
                    if (_versions case final versions?)
                      if (versions.isEmpty)
                        Text(s.omniS3NoVersions)
                      else ...[
                        const SizedBox(height: 8),
                        DropdownButton<OmniPoolS3Version>(
                          value: _version,
                          isExpanded: true,
                          items: [
                            for (final version in versions)
                              DropdownMenuItem(
                                value: version,
                                child: Text(
                                  version.archived
                                      ? '${s.omniConnectionBackupSource} · ${version.source.substring(0, 8)} · ${s.omniPoolBatches} ${version.batchCount}'
                                      : '${DateFormat.yMd(s.localeName).add_Hms().format(version.time!.toLocal())}'
                                            ' · ${version.source.substring(0, 8)} · #${version.revision}',
                                ),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (version) => setState(() => _version = version),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FilledButton.icon(
                            onPressed: _busy || _version == null
                                ? null
                                : _restore,
                            icon: const Icon(Icons.settings_backup_restore),
                            label: Text(s.omniS3Restore),
                          ),
                        ),
                      ],
                  ],
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
