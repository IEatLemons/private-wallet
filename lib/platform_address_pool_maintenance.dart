part of 'wallet_core.dart';

final _poolBatchRecordId = RegExp(r'^(?:refill-)?[0-9a-f]{48}$');
final _poolRefillJobId = RegExp(r'^refill-[0-9a-f]{48}$');
final _poolAutomaticControllers = Expando<OmniPoolAutomaticMaintenance>();

extension OmniPoolAutomaticAccess on OmniAddressPools {
  OmniPoolAutomaticMaintenance get maintenance =>
      _poolAutomaticControllers[this] ??= OmniPoolAutomaticMaintenance(this);
}

class OmniPoolAutomaticSettings {
  const OmniPoolAutomaticSettings({
    this.enabled = false,
    this.backupConfigured = false,
    this.needsBackupSetup = false,
    this.usingFallback = false,
    this.directory = '',
    this.backupFile,
    this.backedUpAt,
  });
  final bool enabled;
  final bool backupConfigured;
  final bool needsBackupSetup;
  final bool usingFallback;
  final String directory;
  final String? backupFile;
  final DateTime? backedUpAt;
}

class OmniPoolMaintenanceState {
  const OmniPoolMaintenanceState(this.code, {this.checkedAt, this.errorCode});
  final String code;
  final DateTime? checkedAt;
  final String? errorCode;
}

class OmniPoolAutomaticMaintenance extends ChangeNotifier {
  OmniPoolAutomaticMaintenance(this.pools, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final OmniAddressPools pools;
  final DateTime Function() _clock;
  final _states = <String, OmniPoolMaintenanceState>{};
  final _next = <String, DateTime>{};
  final _historyNext = <String, DateTime>{};
  final _historyErrors = <String, String>{};
  final _historyFiles =
      <(String, String), ({String platform, (String, int, DateTime) stamp})>{};
  final _directoryErrors = <String, Map<String, String>>{};
  final _checkedLegacy = <(String, String)>{};
  final _directoryNext = <String, DateTime>{};
  final _nextChain = <(String, String), DateTime>{};
  final _clients = <OmniPoolClient>{};
  final _manualRefillScopes = <String>{};
  Timer? _timer;
  Future<void>? _running;
  bool _active = true;
  int _epoch = 0;

  String _scope(OmniPoolConnection c, String p) =>
      _digest(_poolBytes('${c.service}\n$p'));
  String _key(OmniPoolConnection c, String p) =>
      'stone_wallet.v1.omni_refill.${_scope(c, p)}';
  OmniPoolMaintenanceState status(OmniPoolConnection c, String p) =>
      _states[_scope(c, p)] ?? const OmniPoolMaintenanceState('monitoring');

  void start() {
    if (!pools._vault.supportsOmniManagement) return;
    _active = true;
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _schedule());
    unawaited(_startEnabled(_epoch).catchError((Object _) {}));
  }

  Future<void> _startEnabled(int epoch) async {
    for (final project in await pools.projects()) {
      if (project.archived) continue;
      final c = project.connection;
      if ((await _connectionConfig(c))['enabled'] == true ||
          (await pools.s3Backups._profile(c))?.key != null) {
        _check(epoch);
        _schedule();
        return;
      }
    }
  }

  void _schedule() => unawaited(checkNow().catchError((Object _) {}));

  void stop() {
    _active = false;
    _cancel();
    _timer?.cancel();
    _timer = null;
  }

  void _cancel() {
    _epoch++;
    for (final client in _clients.toList()) {
      client.close();
    }
    _clients.clear();
  }

  void _check(int epoch) {
    if (!_active || epoch != _epoch) {
      throw const AddressPoolException('maintenance_cancelled');
    }
  }

  Future<Map<String, Object?>> _legacyConfig(
    OmniPoolConnection c,
    String p,
  ) async {
    final raw = await pools._vault._omniStore.read(_key(c, p));
    return raw == null ? {} : _poolObject(jsonDecode(raw));
  }

  Future<Map<String, Object?>> _config(OmniPoolConnection c, String p) async {
    final connection = await _connectionConfig(c);
    final legacy = await _legacyConfig(c, p);
    if (connection.isEmpty) return legacy;
    final progress = await _progress(c, p);
    return {
      ...connection,
      if (progress['generation'] == connection['generation']) ...progress,
      if (legacy['backup_file'] is String &&
          legacy['directory'] == connection['directory'] &&
          legacy['salt'] == connection['salt'] &&
          legacy['key'] == connection['key'])
        'use_legacy_filename': true,
      if (connection['adopted_from'] != null &&
          progress['pause_after_restore'] == true)
        'enabled': false,
      'abandoned': progress['abandoned'] ?? legacy['abandoned'] ?? [],
    };
  }

  Future<OmniPoolAutomaticSettings> settings(
    OmniPoolConnection c,
    String p,
  ) async {
    final value = await _config(c, p);
    final configured = _hasLocalBackup(value);
    return OmniPoolAutomaticSettings(
      enabled: value['enabled'] == true && configured,
      backupConfigured: configured,
      needsBackupSetup: value['enabled'] == true && !configured,
      usingFallback:
          value['enabled'] == true && value['preferred_directory'] != null,
      directory: value['directory'] as String? ?? '',
      backupFile: value['backup_file'] as String?,
      backedUpAt: DateTime.tryParse(value['backed_up_at'] as String? ?? ''),
    );
  }

  bool _hasLocalBackup(Map<String, Object?> config) {
    final directory = config['directory'];
    return directory is String &&
        directory.isNotEmpty &&
        config['key'] is String &&
        config['salt'] is String;
  }

  Future<void> _saveConfig(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> config,
  ) async {
    if (config['writer'] == null) {
      await pools._vault._omniStore.write(_key(c, p), jsonEncode(config));
      return;
    }
    final progress = await _progress(c, p);
    for (final field in [
      'generation',
      'backup_file',
      'backed_up_at',
      'local_revision',
      'local_bytes',
      'local_modified',
      'abandoned',
    ]) {
      if (config.containsKey(field)) progress[field] = config[field];
    }
    await _saveProgress(c, p, progress);
    final connection = await _connectionConfig(c);
    if (connection['generation'] == config['generation'] &&
        (connection['directory_bookmark'] != config['directory_bookmark'] ||
            connection['directory'] != config['directory'])) {
      connection['directory_bookmark'] = config['directory_bookmark'];
      connection['directory'] = config['directory'];
      await _saveConnectionConfig(c, connection);
    }
  }

  Future<void> configureBackup(
    OmniPoolConnection c,
    String p, {
    required String directory,
    String? directoryBookmark,
    required String passphrase,
  }) async {
    if (directory.trim().isEmpty || passphrase.runes.length < 12) {
      throw const AddressPoolException('input');
    }
    _cancel();
    final epoch = _epoch;
    await pools._vault._serialize(() async {
      final previous = await _config(c, p);
      final path = Directory(directory).absolute.path;
      final bookmark = directoryBookmark ?? await _backupBookmark(path);
      final salt = _poolRandom(16);
      final key = await _automaticBackupKey(passphrase, salt);
      try {
        final config = <String, Object?>{
          'enabled': previous['enabled'] == true && _hasLocalBackup(previous),
          'directory': path,
          'bookmark': bookmark,
          'directory_bookmark': bookmark,
          'salt': base64.encode(salt),
          'key': base64.encode(key),
          'abandoned': previous['abandoned'] ?? [],
        };
        await _writeLocalBackup(c, p, config, epoch);
        _check(epoch);
        await _saveConfig(c, p, config);
      } finally {
        key.fillRange(0, key.length, 0);
      }
    });
    _settingsChanged(c, p, (await settings(c, p)).enabled);
  }

  Future<void> configure(
    OmniPoolConnection c,
    String p, {
    required bool enabled,
  }) async {
    _cancel();
    final epoch = _epoch;
    await pools._vault._serialize(() async {
      final config = await _config(c, p);
      if (enabled) await _writeLocalBackup(c, p, config, epoch);
      _check(epoch);
      await _saveConfig(c, p, {...config, 'enabled': enabled});
    });
    _settingsChanged(c, p, enabled);
  }

  void _settingsChanged(OmniPoolConnection c, String p, bool enabled) {
    final scope = _scope(c, p);
    _next.remove(scope);
    _nextChain.removeWhere((key, _) => key.$1 == scope);
    _directoryNext.remove(c.service);
    _states[scope] = OmniPoolMaintenanceState(
      enabled ? 'checking' : 'monitoring',
    );
    notifyListeners();
    _checkAfterSettingsChange();
  }

  void _checkAfterSettingsChange() {
    if (_timer != null) {
      // A cancelled pass may still be draining. Start after it has released the lock.
      final configuredEpoch = _epoch;
      final running = _running;
      unawaited(() async {
        try {
          await running;
        } catch (_) {}
        if (_active && _epoch == configuredEpoch) _schedule();
      }());
    }
  }

  void _backupTargetChanged() {
    _historyNext.clear();
    _historyFiles.clear();
    _historyErrors.clear();
    _next.clear();
    _nextChain.clear();
    _directoryNext.clear();
    _checkAfterSettingsChange();
    notifyListeners();
  }

  Future<String> _backupBookmark(String path) async {
    final data = await pools._db<Uint8List>('backupBookmark', {'path': path});
    if (data == null || data.isEmpty) {
      throw const AddressPoolException('backup_directory');
    }
    return base64.encode(data);
  }

  Future<Map<String, Object?>?> selectBackupDirectory(String title) async {
    final selection = await pools._db<Map<Object?, Object?>>(
      'selectBackupDirectory',
      {'title': title},
    );
    return selection == null ? null : _poolObject(selection);
  }

  Future<void> changeBackupDirectory(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> selection,
  ) async {
    _cancel();
    final epoch = _epoch;
    await pools._vault._serialize(() async {
      final config = await _config(c, p);
      config['directory'] = selection['path'];
      config['directory_bookmark'] = selection['bookmark'];
      config['bookmark'] = selection['bookmark'];
      await _writeLocalBackup(c, p, config, epoch);
      _check(epoch);
      await _saveConfig(c, p, config);
    });
    _settingsChanged(c, p, (await settings(c, p)).enabled);
  }

  Future<void> updateBackup(OmniPoolConnection c, String p) async {
    final epoch = _epoch;
    await _backupCurrent(c, p, epoch);
    notifyListeners();
  }

  Future<String?> _backupCurrent(
    OmniPoolConnection c,
    String p,
    int epoch, {
    String? batchId,
    _OmniPoolLog? log,
  }) async {
    await pools._vault._serialize(
      () => _saveLocalBackup(c, p, epoch, log: log),
    );
    return _backupToS3(c, p, epoch, batchId: batchId, log: log);
  }

  // The caller holds the wallet's mutation lock.
  Future<void> _saveLocalBackup(
    OmniPoolConnection c,
    String p,
    int epoch, {
    _OmniPoolLog? log,
  }) async {
    final config = await _config(c, p);
    if (await _writeLocalBackup(c, p, config, epoch)) {
      _check(epoch);
      await _saveConfig(c, p, config);
      await log?.event({'type': 'automatic_backup'});
    }
  }

  Future<String?> _backupToS3(
    OmniPoolConnection c,
    String p,
    int epoch, {
    String? batchId,
    _OmniPoolLog? log,
  }) async {
    final profile = await pools.s3Backups._profile(c);
    if (profile == null) return null;
    if (profile.key == null) {
      if ((await _connectionConfig(c))['enabled'] == true) {
        throw const AddressPoolException('s3_read_only');
      }
      return null;
    }
    final revision = await _revision(c, p);
    final target = await pools.s3Backups._ensure(
      c,
      p,
      batchId: batchId,
      check: () => _check(epoch),
      log: log,
    );
    _check(epoch);
    await pools._vault._omniStore.write(
      '${_progressKey(c, p)}.s3',
      jsonEncode({'s3_target': target, 's3_revision': revision}),
    );
    return target;
  }

  Future<void> _abandon(OmniPoolConnection c, String p, String id, int epoch) =>
      pools._vault._serialize(() async {
        _check(epoch);
        final value = await _config(c, p);
        final ids = {...(value['abandoned'] as List? ?? []).cast<String>(), id};
        value['abandoned'] = ids.toList();
        await _saveConfig(c, p, value);
      });

  Future<T> _remote<T>(
    OmniPoolConnection c,
    int epoch,
    Future<T> Function(OmniPoolClient) run, {
    _OmniPoolLog? log,
  }) async {
    _check(epoch);
    await pools._vault._checkWorker();
    final client = await pools._openClient(
      c,
      log: log,
      checkActive: () => _check(epoch),
    );
    _clients.add(client);
    try {
      _check(epoch);
      final result = await run(client);
      _check(epoch);
      return result;
    } finally {
      _clients.remove(client);
      client.close();
    }
  }

  Future<void> _heartbeat(
    OmniPoolConnection c,
    String p,
    String state,
    int epoch, {
    String code = '',
    bool monitoringOnly = false,
    _OmniPoolLog? log,
  }) => _remote(c, epoch, (client) async {
    final response = await client.request(
      'POST',
      'health',
      query: {'platform': p},
      payload: {
        'state': state,
        'error_code': code,
        if (_manualRefillScopes.contains(_scope(c, p)))
          'client_capabilities': {
            'version': 1,
            'manual_refill': true,
            'generate_backup_upload': true,
            'chains': ['bsc', 'tron'],
          },
      },
    );
    _validateHealthHeartbeat(response, state, monitoringOnly: monitoringOnly);
  }, log: log);

  Future<({Map<String, Object?>? job, String reason})> _claim(
    OmniPoolConnection c,
    String p,
    String chain,
    int epoch,
    _OmniPoolLog log,
  ) => _remote(c, epoch, (client) async {
    final response = await client.request(
      'POST',
      'refill',
      query: {'platform': p},
      payload: {'chain': chain},
    );
    final reason = response['reason'];
    final poll = response['poll_after_seconds'];
    if (reason is! String ||
        poll is! int ||
        poll < 30 ||
        poll > 3600 ||
        !response.containsKey('job')) {
      throw const AddressPoolException('response');
    }
    _nextChain[(_scope(c, p), chain)] = _clock().add(Duration(seconds: poll));
    final raw = response['job'];
    if (raw == null) {
      if (!const {
        'healthy',
        'target_reached',
        'busy',
        'wallet_not_ready',
        'disabled_or_not_required',
      }.contains(reason)) {
        throw const AddressPoolException('response');
      }
      return (job: null, reason: reason);
    }
    if (raw is! Map || !const {'refill', 'resume'}.contains(reason)) {
      throw const AddressPoolException('response');
    }
    final job = _poolObject(raw);
    if (job['id'] is! String ||
        !_poolRefillJobId.hasMatch(job['id'] as String) ||
        job['device'] != c.device ||
        job['platform'] != p ||
        job['chain'] != chain ||
        job['state'] != 'leased' ||
        job['quantity'] is! int ||
        (job['quantity'] as int) < 1 ||
        (job['quantity'] as int) > 1000 ||
        job['expires_at'] is! int ||
        (job['expires_at'] as int) <= _clock().millisecondsSinceEpoch ~/ 1000) {
      throw const AddressPoolException('response');
    }
    return (job: job, reason: reason);
  }, log: log);

  Future<void> _generate(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> job,
    int epoch,
    _OmniPoolLog log,
  ) => pools._vault._serialize(() async {
    _check(epoch);
    final id = job['id'] as String, chain = job['chain'] as String;
    if (await pools._loadBatch(c, p, id) != null) return;
    await pools._vault.background._activity(OmniBackgroundPhase.refilling);
    final scope = pools._scope(c, p);
    var seed = await pools._db<Map<Object?, Object?>>('active', scope);
    if (seed == null) {
      _check(epoch);
      await pools._db<void>('create', {
        ...scope,
        ..._poolSeed(pools.newMnemonic()),
      });
      await log.event({'type': 'automatic_seed'});
      seed = await pools._db<Map<Object?, Object?>>('active', scope);
    }
    if (seed == null) throw const AddressPoolException('input');
    final first = seed['${chain}_next'] as int, count = job['quantity'] as int;
    final addresses = await _derivePoolInBackground(
      seed['mnemonic'] as String,
      chain,
      first,
      count,
    );
    _check(epoch);
    final wallet = seed['id'] as String;
    await pools._db<void>('generate', {
      ...scope,
      'id': id,
      'chain': chain,
      'seed': wallet,
      'first_index': first,
      'count': count,
      'payload': jsonEncode({
        'id': id,
        'platform': p,
        'addresses': [
          for (final address in addresses)
            {'chain': chain, 'address': address, 'wallet_id': wallet},
        ],
      }),
    });
    await log.event({
      'type': 'automatic_generated',
      'chain': chain,
      'count': count,
    });
  });

  Future<T> _withLocalBackupDirectory<T>(
    Map<String, Object?> config,
    int epoch,
    Future<T> Function(Directory) action,
  ) async {
    _check(epoch);
    if (!_hasLocalBackup(config)) {
      throw const AddressPoolException('local_backup_setup');
    }
    return _withDirectory(config, epoch, action);
  }

  Future<T> _withDirectory<T>(
    Map<String, Object?> config,
    int epoch,
    Future<T> Function(Directory) action, {
    bool readOnly = false,
  }) async {
    _check(epoch);
    final access = await pools._db<Map<Object?, Object?>>('beginBackupAccess', {
      'readOnly': readOnly,
      'managed': config['managed'] == true,
      'directory': config['directory'],
      'bookmark': config['directory_bookmark'] ?? config['bookmark'],
    });
    if (access == null) throw const AddressPoolException('backup_directory');
    try {
      _check(epoch);
      final directory = Directory(access['path'] as String);
      if (!await directory.exists()) {
        throw const AddressPoolException('backup_directory');
      }
      final result = await action(directory);
      config['directory'] = directory.path;
      config['directory_bookmark'] = access['bookmark'];
      config['bookmark'] = access['bookmark'];
      return result;
    } finally {
      await pools._db<void>('endBackupAccess', {'token': access['token']});
    }
  }

  // A fresh platform only needs a writable directory until its first batch.
  Future<bool> _writeLocalBackup(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> config,
    int epoch,
  ) =>
      _withLocalBackupDirectory(config, epoch, (directory) async {
        if (!await pools.hasSeed(c, p)) return false;
        final scope = pools._scope(c, p);
        final data = _poolObject(
          await pools._db<Map<Object?, Object?>>('backup', scope),
        );
        final content = {'service': c.service, 'platform': p, ...data};
        final key = base64.decode(config['key'] as String);
        final salt = base64.decode(config['salt'] as String);
        File? staging;
        try {
          if (key.length != 32 || salt.length != 16) {
            throw const AddressPoolException('backup');
          }
          final raw = await _automaticEncryptInBackground(content, key, salt);
          _check(epoch);
          final safePlatform = p.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
          final platformName = safePlatform.substring(
            0,
            min(32, safePlatform.length),
          );
          final backupId =
              config['writer'] == null || config['use_legacy_filename'] == true
              ? _digest(salt).substring(0, 20)
              : '${_scope(c, p)}-${config['writer']}';
          final name = 'asterkeel-$platformName-$backupId.akpool';
          final file = File('${directory.path}${Platform.pathSeparator}$name');
          final partial = File(
            '${directory.path}${Platform.pathSeparator}.$name.${_poolID()}.partial',
          );
          await partial.create(exclusive: true);
          staging = partial;
          await partial.writeAsBytes(raw, flush: true);
          final received = BytesBuilder(copy: false);
          await for (final chunk in partial.openRead()) {
            if (received.length + chunk.length > _poolBackupLimit) {
              throw const AddressPoolException('backup');
            }
            received.add(chunk);
          }
          await _automaticVerifyInBackground(
            received.takeBytes(),
            content,
            key,
            salt,
          );
          _check(epoch);
          final existing = await FileSystemEntity.type(
            file.path,
            followLinks: false,
          );
          if (existing != FileSystemEntityType.notFound &&
              existing != FileSystemEntityType.file) {
            throw const AddressPoolException('backup');
          }
          if (existing == FileSystemEntityType.file &&
              config['writer'] != null &&
              config['local_revision'] == null) {
            // On adoption or return to a folder, the file may be the only
            // copy of history written while this directory was unavailable.
            final old = await _openPoolSnapshot(
              await _readBounded(file.openRead(), _poolBackupLimit),
              config['key'] as String,
            );
            if (old['service'] != c.service ||
                old['platform'] != p ||
                !_PoolRecoveryChoice._covers(content, old)) {
              throw const AddressPoolException('history_conflict');
            }
          }
          _check(epoch);
          await partial.rename(file.path);
          staging = null;
          config['backup_file'] = name;
          if (config['writer'] != null) {
            final stat = await file.stat();
            config['local_bytes'] = stat.size;
            config['local_modified'] = stat.modified.microsecondsSinceEpoch;
            config['local_revision'] = await _revision(c, p);
          }
          config['backed_up_at'] = _clock().toUtc().toIso8601String();
          _check(epoch);
          await pools._db<void>('markBackedUp', {
            ...scope,
            'ids': [
              for (final batch in _poolRows(data['batches']))
                {'id': batch['id']},
            ],
          });
          return true;
        } finally {
          key.fillRange(0, key.length, 0);
          if (staging != null) {
            try {
              await staging.delete();
            } on FileSystemException {
              // A failed or interrupted write is always encrypted.
            }
          }
        }
      }).catchError((Object error) {
        if (error is AddressPoolException) throw error;
        throw const AddressPoolException('backup');
      });

  Future<Map<String, Object?>?> _lookup(
    OmniPoolConnection c,
    String p,
    String id,
    int epoch,
    _OmniPoolLog log,
  ) => _remote(c, epoch, (client) async {
    try {
      return await client.read('batches', query: {'platform': p, 'id': id});
    } on AddressPoolException catch (error) {
      if (error.code == 'batch_missing') return null;
      rethrow;
    }
  }, log: log);

  Future<bool> _finish(
    OmniPoolConnection c,
    String p,
    String id,
    int epoch,
    _OmniPoolLog log,
  ) async {
    final batch = await pools._loadBatch(c, p, id);
    if (batch == null) throw const AddressPoolException('binding');
    final payload = pools._publicUploadPayload(batch, p, id);
    void checkReceipt(Map<String, Object?> receipt) {
      if (!pools._sameBatch(receipt, payload)) {
        throw const AddressPoolException('binding');
      }
    }

    final existing = await _lookup(c, p, id, epoch, log);
    if (existing != null) {
      checkReceipt(existing);
    } else {
      final (job: job, reason: reason) = await _claim(
        c,
        p,
        batch['chain'] as String,
        epoch,
        log,
      );
      if (job == null &&
          const {
            'wallet_not_ready',
            'busy',
            'disabled_or_not_required',
          }.contains(reason)) {
        return false;
      }
      if (job == null || job['id'] != id) {
        await _abandon(c, p, id, epoch);
        return true;
      }
      if (job['quantity'] != (payload['addresses'] as List).length) {
        throw const AddressPoolException('binding');
      }
      final target = await _backupCurrent(c, p, epoch, batchId: id, log: log);
      await _heartbeat(c, p, 'ready', epoch, log: log);
      try {
        await _remote(c, epoch, (client) async {
          await pools.s3Backups._assertTarget(c, target);
          _check(epoch);
          final receipt = await client.request(
            'POST',
            'batches',
            payload: payload,
          );
          if (receipt['id'] != id) throw const AddressPoolException('response');
        }, log: log);
      } on AddressPoolException catch (error, stack) {
        if (error.uploadReceiptUncertain) {
          final Map<String, Object?>? confirmed;
          try {
            confirmed = await _lookup(c, p, id, epoch, log);
          } on AddressPoolException {
            _check(epoch);
            Error.throwWithStackTrace(error, stack);
          }
          if (confirmed == null) rethrow;
          checkReceipt(confirmed);
        } else if (const {
          'refill_expired',
          'refill_changed',
          'refill_missing',
        }.contains(error.code)) {
          await _abandon(c, p, id, epoch);
          if (error.code != 'refill_missing') {
            await _remote(c, epoch, (client) async {
              await client.request(
                'POST',
                'refill/fail',
                query: {'platform': p},
                payload: {'id': id, 'error_code': 'UPLOAD_FAILED'},
              );
            }, log: log);
          }
          return true;
        } else {
          rethrow;
        }
      }
    }
    _check(epoch);
    await pools._vault._serialize(() async {
      _check(epoch);
      await pools._db<void>('markUploaded', {
        ...pools._scope(c, p),
        'sync_addresses': true,
        'ids': [
          {'id': id},
        ],
      });
    });
    await log.event({
      'type': 'batch',
      'chain': batch['chain'],
      'count': (payload['addresses'] as List).length,
    });
    return true;
  }

  Future<void> _rememberHealth(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> health,
    int epoch, {
    _OmniPoolLog? log,
  }) async {
    if (health['platform'] != p) {
      throw const AddressPoolException('health_scope');
    }
    final inventory = health['inventory'];
    if (inventory is! List || inventory.any((r) => r is! Map)) {
      throw const AddressPoolException('health_inventory');
    }
    final rows = _poolRows(inventory);
    if (rows.length != 2 ||
        rows.map((r) => r['chain']).toSet().length != 2 ||
        rows.any(
          (r) =>
              !_poolChains.contains(r['chain']) ||
              [
                'available',
                'allocated',
                'threshold',
              ].any((k) => r[k] is! int || (r[k] as int) < 0),
        )) {
      throw const AddressPoolException('health_inventory');
    }
    await pools._vault._serialize(() async {
      _check(epoch);
      final previous = await pools.snapshot(c, p);
      final checkedAt = _clock().toUtc().toIso8601String();
      await pools._saveSnapshot(c, p, {
        ...previous,
        'inventory': [
          for (final r in rows)
            {
              for (final k in ['chain', 'available', 'allocated', 'threshold'])
                k: r[k],
            },
        ],
        'health_checked_at': checkedAt,
        'inventory_checked_at': checkedAt,
      }, checkedAt);
    });
    if (log != null) {
      for (final row in rows) {
        await log.event({
          'type': 'inventory',
          'chain': row['chain'],
          'available': row['available'],
          'allocated': row['allocated'],
          'threshold': row['threshold'],
        });
      }
    }
  }

  Future<void> checkNow({bool force = false}) {
    if (!_active || !pools._vault.supportsOmniManagement) {
      return Future.value();
    }
    if (_running case final running?) return running;
    final run = _run(force);
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  Future<void> _run(bool force) async {
    final epoch = _epoch;
    final vault = pools._vault;
    final grant = vault._workerGrant;
    final managedGrants = await vault.background._managed();
    if (vault.background.available &&
        await vault.background._paused(OmniJobKind.refill)) {
      return;
    }
    for (final project in await pools.projects()) {
      _check(epoch);
      if (project.archived) continue;
      final c = project.connection;
      var management = await _connectionConfig(c);
      final profile = await pools.s3Backups._profile(c);
      final managed = management['enabled'] == true;
      final historyDue = _historyNext[c.service];
      final runHistory =
          grant == null &&
          managedGrants.isEmpty &&
          (management.isNotEmpty || profile?.key != null) &&
          (force || historyDue == null || !_clock().isBefore(historyDue));
      var scanned = <String>{};
      _PoolHistoryScan? history;
      String? destinationError;
      if (runHistory) {
        if (managed) {
          try {
            management = await _resolveAutomaticDirectory(c, epoch);
          } on AddressPoolException catch (error) {
            _check(epoch);
            destinationError = error.code;
          }
        }
        _historyNext[c.service] = _clock().add(const Duration(seconds: 60));
        scanned = (await _localPlatforms(project))
            .where(
              (p) => !managedGrants.contains(OmniBackground.refillId(c, p)),
            )
            .toSet();
        history = await _scanHistory(project, scanned, epoch);
        _directoryErrors[c.service] = history.issues;
        for (final p in scanned) {
          final scope = _scope(c, p);
          try {
            if (await pools.hasSeed(c, p)) {
              await _protectHistory(c, p, management, profile, epoch);
            }
            _historyErrors.remove(scope);
          } on AddressPoolException catch (error) {
            _check(epoch);
            _historyErrors[scope] = error.code;
          }
        }
        notifyListeners();
      }
      final directoryDue = _directoryNext[c.service];
      var directory = project.platforms;
      final refreshDirectory =
          force || directoryDue == null || !_clock().isBefore(directoryDue);
      if (refreshDirectory) {
        _directoryNext[c.service] = _clock().add(const Duration(seconds: 60));
        try {
          final refreshed = await pools.refreshProject(project);
          _check(epoch);
          notifyListeners();
          if (refreshed.archived ||
              refreshed.status != OmniPoolProjectStatus.connected) {
            continue;
          }
          directory = refreshed.platforms;
        } on AddressPoolException {
          continue;
        }
      } else if (project.status != OmniPoolProjectStatus.connected ||
          !directory.any(
            (p) => !(_next[_scope(c, p.code)]?.isAfter(_clock()) ?? false),
          )) {
        continue;
      }
      final codes = directory.map((p) => p.code).toSet();
      for (final platform in directory) {
        _check(epoch);
        final p = platform.code, scope = _scope(c, platform.code);
        if (grant != null &&
            (grant.service != c.service || grant.platform != p)) {
          continue;
        }
        if (managedGrants.contains(OmniBackground.refillId(c, p))) continue;
        final next = _next[scope];
        if (!force && next != null && _clock().isBefore(next)) continue;
        _next[scope] = _clock().add(const Duration(seconds: 60));
        final log = _OmniPoolLog(pools, pools._scope(c, p));
        String? failure;
        var state = 'monitoring';
        var monitoringOnly = false;
        await log.start('maintenance', null);
        try {
          final config = await _config(c, p);
          if (destinationError != null) {
            throw AddressPoolException(destinationError);
          }
          if (config['preferred_directory'] != null) {
            await log.event({'type': 'automatic_backup_fallback'});
          }
          if (_historyErrors[scope] case final String failure) {
            throw AddressPoolException(failure);
          }
          if (managed && config['enabled'] == true) {
            await _withLocalBackupDirectory(config, epoch, (_) async {});
            if (!await pools.hasSeed(c, p)) {
              if (grant != null) {
                throw const AddressPoolException('background_scope');
              }
              if (!refreshDirectory) {
                final current = await pools.refreshProject(project);
                _check(epoch);
                if (current.status != OmniPoolProjectStatus.connected ||
                    current.archived ||
                    !current.platforms.any((platform) => platform.code == p)) {
                  throw AddressPoolException(current.failure ?? 'access');
                }
              }
              if (history == null || !scanned.contains(p)) {
                scanned = {
                  ...scanned,
                  ...codes.where(
                    (code) => !managedGrants.contains(
                      OmniBackground.refillId(c, code),
                    ),
                  ),
                };
                history = await _scanHistory(project, scanned, epoch);
              }
              await _preparePlatform(
                c,
                p,
                epoch,
                history.choices[p],
                history.blocked[p],
                log,
              );
              await _backupCurrent(c, p, epoch, log: log);
            } else if (grant == null) {
              await _protectHistory(c, p, management, profile, epoch);
            }
            _historyErrors.remove(scope);
          }
          await vault.background._activity(
            OmniBackgroundPhase.checkingInventory,
          );
          final health = await _remote(
            c,
            epoch,
            (client) => client.read('health', query: {'platform': p}),
            log: log,
          );
          await _rememberHealth(c, p, health, epoch, log: log);
          final manualRefill = health['manual_refill_supported'] == true;
          if (manualRefill) {
            _manualRefillScopes.add(scope);
          } else {
            _manualRefillScopes.remove(scope);
          }
          final requestedRaw = manualRefill
              ? health['requested_chains']
              : const <Object?>[];
          if (requestedRaw is! List ||
              requestedRaw.any((v) => !_poolChains.contains(v))) {
            throw const AddressPoolException('health_policy');
          }
          final requestedChains = requestedRaw.cast<String>().toSet();
          final capability = health['automatic_refill_supported'];
          final leaseSeconds = health['lease_seconds'];
          monitoringOnly = capability == false;
          if (!monitoringOnly &&
              ((health.containsKey('automatic_refill_supported') &&
                      capability != true) ||
                  leaseSeconds is! int ||
                  leaseSeconds <= 0)) {
            throw const AddressPoolException('health_capability');
          }
          final policyRows = health['policies'];
          if (policyRows is! List || policyRows.any((r) => r is! Map)) {
            throw const AddressPoolException('health_policy');
          }
          final policies = _poolRows(policyRows);
          if (policies.length != 2 ||
              policies.map((x) => x['chain']).toSet().length != 2) {
            throw const AddressPoolException('health_policy');
          }
          var interval = 3600;
          for (final policy in policies) {
            final seconds = policy['check_interval_seconds'];
            if (!_poolChains.contains(policy['chain']) ||
                policy['enabled'] is! bool ||
                seconds is! int ||
                seconds < 30 ||
                seconds > 3600) {
              throw const AddressPoolException('health_policy');
            }
            if (!monitoringOnly) {
              final threshold = policy['threshold'];
              final target = policy['target'];
              final batchSize = policy['batch_size'];
              if (threshold is! int ||
                  threshold < 1 ||
                  threshold > 1000000 ||
                  target is! int ||
                  target < 1 ||
                  target > 1000000 ||
                  policy['enabled'] == true && target <= threshold ||
                  batchSize is! int ||
                  batchSize < 1 ||
                  batchSize > 1000) {
                throw const AddressPoolException('health_policy');
              }
            }
            if (seconds < interval) interval = seconds;
          }
          _next[scope] = _clock().add(
            Duration(seconds: manualRefill ? 5 : interval),
          );
          final automatic = config['enabled'] == true;
          if (automatic && !managed) {
            await _withLocalBackupDirectory(config, epoch, (_) async {});
          }
          state = !monitoringOnly && automatic ? 'ready' : 'monitoring';
          await _heartbeat(
            c,
            p,
            state,
            epoch,
            monitoringOnly: monitoringOnly,
            log: log,
          );
          if (monitoringOnly) state = 'monitoring_only';
          final localBatches = automatic
              ? await pools.batches(c, p)
              : const <Map<String, Object?>>[];
          if (localBatches.any(
            (batch) =>
                !_poolRefillJobId.hasMatch(batch['id'] as String) &&
                batch['backed_up'] != 1,
          )) {
            await _backupCurrent(c, p, epoch, log: log);
          }
          if (state == 'ready') {
            var hadWork = false;
            final deferredChains = <String>{};
            final abandoned = (config['abandoned'] as List? ?? [])
                .cast<String>()
                .toSet();
            for (final batch in localBatches) {
              final id = batch['id'] as String;
              if (_poolRefillJobId.hasMatch(id) &&
                  batch['uploaded'] != 1 &&
                  !abandoned.contains(id)) {
                hadWork = true;
                if (!await _finish(c, p, id, epoch, log)) {
                  deferredChains.add(batch['chain'] as String);
                }
              }
            }
            for (final policy in policies) {
              final chain = policy['chain'] as String;
              if (policy['enabled'] == false &&
                  !requestedChains.contains(chain)) {
                await log.event({
                  'type': 'refill_decision',
                  'chain': chain,
                  'reason': 'policy_disabled',
                });
                continue;
              }
              final due = _nextChain[(scope, chain)];
              if (deferredChains.contains(chain) ||
                  !force &&
                      !requestedChains.contains(chain) &&
                      due != null &&
                      _clock().isBefore(due)) {
                continue;
              }
              _nextChain[(scope, chain)] = _clock().add(
                Duration(seconds: policy['check_interval_seconds'] as int),
              );
              final (job: job, reason: reason) = await _claim(
                c,
                p,
                chain,
                epoch,
                log,
              );
              if (job == null) {
                await log.event({
                  'type': 'refill_decision',
                  'chain': chain,
                  'reason': reason,
                });
                continue;
              }
              hadWork = true;
              await _generate(c, p, job, epoch, log);
              await _finish(c, p, job['id'] as String, epoch, log);
            }
            if (hadWork) {
              final latest = await _remote(
                c,
                epoch,
                (client) => client.read('health', query: {'platform': p}),
                log: log,
              );
              await _rememberHealth(c, p, latest, epoch);
            } else if (policies.every((policy) => policy['enabled'] == false)) {
              state = manualRefill ? 'awaiting_preparation' : 'policy_disabled';
            }
          }
          if (state == 'monitoring_only' ||
              state == 'policy_disabled' ||
              state == 'awaiting_preparation') {
            await log.event({'type': 'maintenance_status', 'status': state});
          }
          if (automatic &&
              ((await _config(c, p))['backup_file'] == null ||
                  (await pools.s3Backups.status(c, p))?.pending == true) &&
              await pools.hasSeed(c, p)) {
            await _backupCurrent(c, p, epoch, log: log);
          }
          final needsInitialSync =
              managed &&
              ((await _progress(c, p))['needs_initial_sync'] == true ||
                  (await pools.snapshot(c, p))['synced_at'] == null);
          if (automatic &&
              (needsInitialSync ||
                  await pools._db<bool>(
                        'needsAddressSync',
                        pools._scope(c, p),
                      ) ==
                      true)) {
            _check(epoch);
            try {
              await pools.sync(c, p);
              if (needsInitialSync) {
                await pools._vault._serialize(() async {
                  final progress = await _progress(c, p);
                  progress.remove('needs_initial_sync');
                  await _saveProgress(c, p, progress);
                });
              }
            } catch (_) {
              // The separate sync run records the error. The pending refresh
              // survives a connection failure or an application restart.
              await log.event({'type': 'automatic_sync_pending'});
            }
          }
        } on AddressPoolException catch (error) {
          failure = error.code;
          if (!_active ||
              epoch != _epoch ||
              error.code == 'maintenance_cancelled') {
            return;
          }
          _next[scope] = _clock().add(const Duration(seconds: 60));
          state = error.code == 'endpoint'
              ? 'unsupported'
              : const {
                  'backup',
                  'history_conflict',
                  'history_directory',
                  'history_password',
                  's3_read_only',
                  's3_recovery',
                  'local_backup_setup',
                  'backup_directory',
                  'passphrase',
                  's3_settings',
                  's3_access',
                  's3_unavailable',
                  's3_timeout',
                  's3_invalid',
                }.contains(error.code)
              ? 'backup_required'
              : 'error';
          if (state != 'unsupported' && !error.code.startsWith('health_')) {
            try {
              await _heartbeat(
                c,
                p,
                state == 'backup_required' ? state : 'error',
                epoch,
                code: state == 'backup_required'
                    ? 'BACKUP_FAILED'
                    : 'UPLOAD_FAILED',
                monitoringOnly: monitoringOnly,
                log: log,
              );
            } catch (_) {}
          }
        } catch (_) {
          failure = 'unknown';
          state = 'error';
          if (!_active || epoch != _epoch) return;
          try {
            await _heartbeat(
              c,
              p,
              'error',
              epoch,
              code: 'UPLOAD_FAILED',
              monitoringOnly: monitoringOnly,
              log: log,
            );
          } catch (_) {}
        } finally {
          await log.finish(failure);
        }
        _check(epoch);
        _states[scope] = OmniPoolMaintenanceState(
          state,
          checkedAt: _clock(),
          errorCode: failure,
        );
        notifyListeners();
      }
    }
  }
}

void _validateHealthHeartbeat(
  Map<String, Object?> response,
  String state, {
  required bool monitoringOnly,
}) {
  if (monitoringOnly &&
      response['state'] == 'recorded' &&
      !response.containsKey('server_time')) {
    return;
  }
  final serverTime = response['server_time'];
  if (response['state'] != state ||
      serverTime is! String ||
      DateTime.tryParse(serverTime) == null) {
    throw const AddressPoolException('health_heartbeat');
  }
}

Future<Uint8List> _automaticBackupKey(String passphrase, Uint8List salt) =>
    Isolate.run(() {
      final password = _poolBytes(passphrase);
      final key = Uint8List(32);
      try {
        final argon = Argon2BytesGenerator()
          ..init(
            Argon2Parameters(
              Argon2Parameters.ARGON2_id,
              salt,
              desiredKeyLength: 32,
              iterations: 3,
              memory: 65536,
              lanes: 4,
            ),
          );
        argon.deriveKey(password, 0, key, 0);
        return key;
      } finally {
        password.fillRange(0, password.length, 0);
      }
    });

Uint8List _automaticCipher(
  bool encrypt,
  Uint8List bytes,
  Uint8List key,
  Uint8List nonce,
) =>
    (GCMBlockCipher(AESEngine())..init(
          encrypt,
          AEADParameters(
            KeyParameter(key),
            128,
            nonce,
            _poolBytes(_poolBackupHeader),
          ),
        ))
        .process(bytes);

Uint8List _automaticEncrypt(
  Map<String, Object?> content,
  Uint8List key,
  Uint8List salt,
) {
  final raw = _poolBytes(jsonEncode(content));
  try {
    if (raw.length > _poolBackupLimit - 128) {
      throw const AddressPoolException('backup');
    }
    final nonce = _poolRandom(12);
    return Uint8List.fromList([
      ..._poolBytes(_poolBackupHeader),
      ...salt,
      ...nonce,
      ..._automaticCipher(true, raw, key, nonce),
    ]);
  } finally {
    raw.fillRange(0, raw.length, 0);
  }
}

void _automaticVerify(
  Uint8List raw,
  Map<String, Object?> content,
  Uint8List key,
  Uint8List salt,
) {
  final offset = _poolBackupHeader.length;
  if (raw.length < offset + 44 ||
      utf8.decode(raw.sublist(0, offset)) != _poolBackupHeader ||
      !listEquals(raw.sublist(offset, offset + 16), salt)) {
    throw const AddressPoolException('backup');
  }
  final plain = _automaticCipher(
    false,
    Uint8List.sublistView(raw, offset + 28),
    key,
    Uint8List.sublistView(raw, offset + 16, offset + 28),
  );
  try {
    final decoded = _poolObject(jsonDecode(utf8.decode(plain)));
    if (jsonEncode(decoded) != jsonEncode(content)) {
      throw const AddressPoolException('backup');
    }
    _verifyPoolBackup(
      decoded,
      content['service'] as String,
      content['platform'] as String,
    );
  } finally {
    plain.fillRange(0, plain.length, 0);
  }
}

Future<Uint8List> _automaticEncryptInBackground(
  Map<String, Object?> content,
  Uint8List key,
  Uint8List salt,
) => Isolate.run(() => _automaticEncrypt(content, key, salt));
Future<void> _automaticVerifyInBackground(
  Uint8List raw,
  Map<String, Object?> content,
  Uint8List key,
  Uint8List salt,
) => Isolate.run(() => _automaticVerify(raw, content, key, salt));
