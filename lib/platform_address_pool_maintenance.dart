part of 'wallet_core.dart';

final _poolBatchRecordId = RegExp(r'^(?:refill-)?[0-9a-f]{48}$');
final _poolRefillJobId = RegExp(r'^refill-[0-9a-f]{48}$');
final _poolAutomaticControllers = Expando<OmniPoolAutomaticMaintenance>();

extension OmniPoolAutomaticAccess on OmniAddressPools {
  OmniPoolAutomaticMaintenance get maintenance =>
      _poolAutomaticControllers[this] ??= OmniPoolAutomaticMaintenance(this);
}

class OmniPoolAutomaticSettings {
  const OmniPoolAutomaticSettings({this.enabled = false, this.directory = ''});
  final bool enabled;
  final String directory;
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
  final _directoryNext = <String, DateTime>{};
  final _nextChain = <(String, String), DateTime>{};
  final _clients = <OmniPoolClient>{};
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
    if (!pools._vault.supportsOmniVaultImport) return;
    _active = true;
    _timer ??= Timer.periodic(const Duration(seconds: 15), (_) {
      unawaited(checkNow().catchError((Object _) {}));
    });
  }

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

  Future<Map<String, Object?>> _config(OmniPoolConnection c, String p) async {
    final raw = await pools._vault._store.read(_key(c, p));
    return raw == null ? {} : _poolObject(jsonDecode(raw));
  }

  Future<OmniPoolAutomaticSettings> settings(
    OmniPoolConnection c,
    String p,
  ) async {
    final value = await _config(c, p);
    return OmniPoolAutomaticSettings(
      enabled: value['enabled'] == true,
      directory: value['directory'] as String? ?? '',
    );
  }

  Future<void> configure(
    OmniPoolConnection c,
    String p, {
    required bool enabled,
    String? directory,
    String? directoryBookmark,
    String? passphrase,
  }) async {
    _cancel(); // A change must not race a previously approved upload.
    await pools._vault._serialize(() async {
      final previous = await _config(c, p);
      if (!enabled) {
        await pools._vault._store.write(
          _key(c, p),
          jsonEncode({
            'enabled': false,
            'directory': previous['directory'] ?? '',
            'directory_bookmark': previous['directory_bookmark'],
            'abandoned': previous['abandoned'] ?? [],
          }),
        );
      } else {
        if (directory == null ||
            !await Directory(directory).exists() ||
            passphrase == null ||
            passphrase.runes.length < 12 ||
            !await pools.hasSeed(c, p)) {
          throw const AddressPoolException('input');
        }
        final salt = _poolRandom(16);
        final key = await _automaticBackupKey(passphrase, salt);
        try {
          await pools._vault._store.write(
            _key(c, p),
            jsonEncode({
              'enabled': true,
              'directory': Directory(directory).absolute.path,
              'directory_bookmark': directoryBookmark,
              'salt': base64.encode(salt),
              'key': base64.encode(key),
              'abandoned': previous['abandoned'] ?? [],
            }),
          );
        } finally {
          key.fillRange(0, key.length, 0);
        }
      }
    });
    _next.remove(_scope(c, p));
    _directoryNext.remove(c.service);
    _states[_scope(c, p)] = OmniPoolMaintenanceState(
      enabled ? 'ready' : 'monitoring',
    );
    notifyListeners();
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
    await pools._vault._serialize(() async {
      final config = await _config(c, p);
      if (config['enabled'] != true) throw const AddressPoolException('input');
      final access = await pools._db<Map<Object?, Object?>>(
        'beginBackupAccess',
        {'directory': selection['path'], 'bookmark': selection['bookmark']},
      );
      if (access == null) throw const AddressPoolException('backup');
      try {
        config['directory'] = access['path'];
        config['directory_bookmark'] = access['bookmark'];
        await pools._vault._store.write(_key(c, p), jsonEncode(config));
      } finally {
        await pools._db<void>('endBackupAccess', {'token': access['token']});
      }
    });
    _next.remove(_scope(c, p));
    _directoryNext.remove(c.service);
    _states[_scope(c, p)] = const OmniPoolMaintenanceState('ready');
    notifyListeners();
  }

  Future<void> _abandon(OmniPoolConnection c, String p, String id, int epoch) =>
      pools._vault._serialize(() async {
        _check(epoch);
        final value = await _config(c, p);
        final ids = {...(value['abandoned'] as List? ?? []).cast<String>(), id};
        value['abandoned'] = ids.toList();
        await pools._vault._store.write(_key(c, p), jsonEncode(value));
      });

  Future<T> _remote<T>(
    OmniPoolConnection c,
    int epoch,
    Future<T> Function(OmniPoolClient) run, {
    _OmniPoolLog? log,
  }) async {
    _check(epoch);
    final device = await pools.device();
    _check(epoch);
    final client = OmniPoolClient(
      c,
      deviceKey: device.fingerprint,
      client: pools._clientFactory?.call(),
      onRequestLog: log?.event,
      sign: (message) async {
        _check(epoch);
        return (await pools._db<Uint8List>('sign', {'message': message}))!;
      },
      verify: (key, message, signature) async =>
          await pools._db<bool>('verify', {
            'key': key,
            'message': message,
            'signature': signature,
          }) ==
          true,
    );
    _clients.add(client);
    try {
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
    _OmniPoolLog? log,
  }) => _remote(c, epoch, (client) async {
    await client.request(
      'POST',
      'health',
      query: {'platform': p},
      payload: {'state': state, 'error_code': code},
    );
  }, log: log);

  Future<Map<String, Object?>?> _claim(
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
    if (response['job'] == null) return null;
    final job = _poolObject(response['job']);
    if (job['id'] is! String ||
        !_poolRefillJobId.hasMatch(job['id'] as String) ||
        job['device'] != c.device ||
        job['platform'] != p ||
        job['chain'] != chain ||
        job['quantity'] is! int ||
        (job['quantity'] as int) < 1 ||
        (job['quantity'] as int) > 1000 ||
        job['expires_at'] is! int ||
        (job['expires_at'] as int) <= _clock().millisecondsSinceEpoch ~/ 1000) {
      throw const AddressPoolException('response');
    }
    return job;
  }, log: log);

  Future<void> _generate(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> job,
    int epoch,
  ) => pools._vault._serialize(() async {
    _check(epoch);
    final id = job['id'] as String, chain = job['chain'] as String;
    if (await pools._loadBatch(c, p, id) != null) return;
    final scope = pools._scope(c, p);
    final seed = await pools._db<Map<Object?, Object?>>('active', scope);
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
  });

  Future<void> _backup(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> config,
    int epoch,
  ) => pools._vault
      ._serialize(() async {
        _check(epoch);
        final scope = pools._scope(c, p);
        final data = _poolObject(
          await pools._db<Map<Object?, Object?>>('backup', scope),
        );
        final content = {'service': c.service, 'platform': p, ...data};
        final key = base64.decode(config['key'] as String);
        final salt = base64.decode(config['salt'] as String);
        String? accessToken;
        try {
          if (key.length != 32 || salt.length != 16) {
            throw const AddressPoolException('backup');
          }
          final access = await pools
              ._db<Map<Object?, Object?>>('beginBackupAccess', {
                'directory': config['directory'],
                'bookmark': config['directory_bookmark'],
              });
          if (access == null) throw const AddressPoolException('backup');
          accessToken = access['token'] as String;
          _check(epoch);
          config['directory'] = access['path'];
          config['directory_bookmark'] = access['bookmark'];
          await pools._vault._store.write(_key(c, p), jsonEncode(config));
          final directory = Directory(access['path'] as String);
          if (!await directory.exists()) {
            throw const AddressPoolException('backup');
          }
          final raw = await _automaticEncryptInBackground(content, key, salt);
          _check(epoch);
          final file = File(
            '${directory.path}${Platform.pathSeparator}automatic-${_poolID()}.akpool',
          );
          await file.create(exclusive: true);
          await file.writeAsBytes(raw, flush: true);
          final received = BytesBuilder(copy: false);
          await for (final chunk in file.openRead()) {
            if (received.length + chunk.length > _poolBackupLimit) {
              throw const AddressPoolException('backup');
            }
            received.add(chunk);
          }
          final reopened = received.takeBytes();
          await _automaticVerifyInBackground(reopened, content, key, salt);
          _check(epoch);
          await pools._db<void>('markBackedUp', {
            ...scope,
            'ids': [
              for (final batch in _poolRows(data['batches']))
                {'id': batch['id']},
            ],
          });
        } finally {
          key.fillRange(0, key.length, 0);
          if (accessToken != null) {
            await pools._db<void>('endBackupAccess', {'token': accessToken});
          }
        }
      })
      .catchError((Object error) {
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

  Future<void> _finish(
    OmniPoolConnection c,
    String p,
    String id,
    Map<String, Object?> config,
    int epoch,
    _OmniPoolLog log,
  ) async {
    final batch = await pools._loadBatch(c, p, id);
    if (batch == null) throw const AddressPoolException('binding');
    final payload = pools._publicUploadPayload(batch, p, id);
    final existing = await _lookup(c, p, id, epoch, log);
    if (existing != null) {
      if (!pools._sameBatch(existing, payload)) {
        throw const AddressPoolException('binding');
      }
    } else {
      final job = await _claim(c, p, batch['chain'] as String, epoch, log);
      if (job == null || job['id'] != id) {
        await _abandon(c, p, id, epoch);
        return;
      }
      if (job['quantity'] != (payload['addresses'] as List).length) {
        throw const AddressPoolException('binding');
      }
      if (batch['backed_up'] != 1) await _backup(c, p, config, epoch);
      await _heartbeat(c, p, 'ready', epoch, log: log);
      try {
        await _remote(c, epoch, (client) async {
          final receipt = await client.request(
            'POST',
            'batches',
            payload: payload,
          );
          if (receipt['id'] != id) throw const AddressPoolException('response');
        }, log: log);
      } on AddressPoolException catch (error) {
        if (error.code != 'refill_expired' && error.code != 'refill_changed') {
          rethrow;
        }
        await _remote(c, epoch, (client) async {
          await client.request(
            'POST',
            'refill/fail',
            query: {'platform': p},
            payload: {'id': id, 'error_code': 'UPLOAD_FAILED'},
          );
        }, log: log);
        await _abandon(c, p, id, epoch);
        return;
      }
    }
    _check(epoch);
    await pools._vault._serialize(() async {
      _check(epoch);
      await pools._db<void>('markUploaded', {
        ...pools._scope(c, p),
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
  }

  Future<void> _rememberHealth(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> health,
    int epoch,
  ) async {
    final rows = _poolRows(health['inventory']);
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
      throw const AddressPoolException('response');
    }
    await pools._vault._serialize(() async {
      _check(epoch);
      final previous = await pools.snapshot(c, p);
      await pools._db<void>('saveSnapshot', {
        ...pools._scope(c, p),
        'payload': jsonEncode({
          ...previous,
          'inventory': [
            for (final r in rows)
              {
                for (final k in [
                  'chain',
                  'available',
                  'allocated',
                  'threshold',
                ])
                  k: r[k],
              },
          ],
          'health_checked_at': _clock().toUtc().toIso8601String(),
        }),
      });
    });
  }

  Future<void> checkNow({bool force = false}) {
    if (!_active || !pools._vault.supportsOmniVaultImport) {
      return Future.value();
    }
    if (_running case final running?) return running;
    final run = _run(force);
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  Future<void> _run(bool force) async {
    final epoch = _epoch;
    for (final project in await pools.projects()) {
      _check(epoch);
      if (project.archived) continue;
      final c = project.connection;
      final directoryDue = _directoryNext[c.service];
      if (!force && directoryDue != null && _clock().isBefore(directoryDue)) {
        continue;
      }
      _directoryNext[c.service] = _clock().add(const Duration(seconds: 60));
      List<Map<String, Object?>> directory;
      try {
        directory = await pools.platforms(c);
      } catch (_) {
        continue;
      }
      for (final platform in directory) {
        _check(epoch);
        final p = platform['code'] as String,
            scope = _scope(c, platform['code'] as String);
        final next = _next[scope];
        if (!force && next != null && _clock().isBefore(next)) continue;
        _next[scope] = _clock().add(const Duration(seconds: 60));
        final log = _OmniPoolLog(pools, pools._scope(c, p));
        String? failure;
        var state = 'monitoring';
        await log.start('maintenance', null);
        try {
          final config = await _config(c, p);
          final health = await _remote(
            c,
            epoch,
            (client) => client.read('health', query: {'platform': p}),
            log: log,
          );
          final policies = _poolRows(health['policies']);
          if (policies.length != 2 ||
              policies.map((x) => x['chain']).toSet().length != 2) {
            throw const AddressPoolException('response');
          }
          var interval = 3600;
          for (final policy in policies) {
            final seconds = policy['check_interval_seconds'];
            if (!_poolChains.contains(policy['chain']) ||
                policy['enabled'] is! bool ||
                seconds is! int ||
                seconds < 30 ||
                seconds > 3600) {
              throw const AddressPoolException('response');
            }
            if (seconds < interval) interval = seconds;
          }
          _next[scope] = _clock().add(Duration(seconds: interval));
          await _rememberHealth(c, p, health, epoch);
          state = config['enabled'] == true ? 'ready' : 'monitoring';
          if (state == 'ready' && !await pools.hasSeed(c, p)) {
            state = 'backup_required';
            await _heartbeat(
              c,
              p,
              state,
              epoch,
              code: 'LOCAL_WALLET_UNAVAILABLE',
              log: log,
            );
          } else {
            await _heartbeat(c, p, state, epoch, log: log);
          }
          if (state == 'ready') {
            var hadWork = false;
            final abandoned = (config['abandoned'] as List? ?? [])
                .cast<String>()
                .toSet();
            for (final batch in await pools.batches(c, p)) {
              final id = batch['id'] as String;
              if (_poolRefillJobId.hasMatch(id) &&
                  batch['uploaded'] != 1 &&
                  !abandoned.contains(id)) {
                hadWork = true;
                await _finish(c, p, id, config, epoch, log);
              }
            }
            for (final policy in policies) {
              final chain = policy['chain'] as String;
              final due = _nextChain[(scope, chain)];
              if (policy['enabled'] != true ||
                  !force && due != null && _clock().isBefore(due)) {
                continue;
              }
              _nextChain[(scope, chain)] = _clock().add(
                Duration(seconds: policy['check_interval_seconds'] as int),
              );
              final job = await _claim(c, p, chain, epoch, log);
              if (job == null) continue;
              hadWork = true;
              await _generate(c, p, job, epoch);
              await _finish(c, p, job['id'] as String, config, epoch, log);
            }
            if (hadWork) {
              final latest = await _remote(
                c,
                epoch,
                (client) => client.read('health', query: {'platform': p}),
                log: log,
              );
              await _rememberHealth(c, p, latest, epoch);
            }
          }
        } on AddressPoolException catch (error) {
          failure = error.code;
          if (!_active ||
              epoch != _epoch ||
              error.code == 'maintenance_cancelled') {
            return;
          }
          state = error.httpStatus == 404
              ? 'unsupported'
              : error.code == 'backup' || error.code == 'passphrase'
              ? 'backup_required'
              : 'error';
          try {
            await _heartbeat(
              c,
              p,
              state == 'backup_required' ? state : 'error',
              epoch,
              code: state == 'backup_required'
                  ? 'BACKUP_FAILED'
                  : 'UPLOAD_FAILED',
              log: log,
            );
          } catch (_) {}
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
      final deadlines = [
        for (final item in directory) _next[_scope(c, item['code'] as String)],
      ].whereType<DateTime>();
      if (deadlines.isNotEmpty) {
        _directoryNext[c.service] = deadlines.reduce(
          (a, b) => a.isBefore(b) ? a : b,
        );
      }
    }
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
