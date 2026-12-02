part of 'wallet_core.dart';

typedef OmniPoolConnectionSetup = ({
  bool configured,
  bool enabled,
  bool needsPassword,
  bool usesS3Key,
  bool managed,
  String directory,
  String? preferredDirectory,
});

typedef OmniPoolConnectionReport = ({
  int verified,
  int pending,
  Map<String, String> issues,
  Map<String, String> directoryIssues,
});

typedef _PoolHistoryScan = ({
  Map<String, _PoolRecoveryChoice> choices,
  Map<String, String> issues,
  Map<String, String> blocked,
});

String _connectionStoreKey(OmniPoolConnection c) =>
    'stone_wallet.v2.omni_connection.${_digest(_poolBytes(c.service))}';

/// Only accept mutually consistent snapshots. A restored wallet may have added
/// a fresh seed, so time or the number of addresses alone cannot order them.
class _PoolRecoveryChoice {
  final _candidates = <Map<String, Object?>>[];
  Map<String, Object?>? get content => _candidates.firstOrNull;
  bool get ambiguous => _candidates.length > 1;

  void add(Map<String, Object?> next) {
    if (_candidates.any((current) => _covers(current, next))) return;
    _candidates.removeWhere((current) => _covers(next, current));
    _candidates.add(next);
  }

  static bool _covers(Map<String, Object?> next, Map<String, Object?> old) {
    final seeds = {for (final row in _poolRows(next['seeds'])) row['id']: row};
    for (final row in _poolRows(old['seeds'])) {
      final seed = seeds[row['id']];
      if (seed == null || seed['identity'] != row['identity']) return false;
    }
    final batches = {
      for (final row in _poolRows(next['batches'])) row['id']: row,
    };
    return _poolRows(
      old['batches'],
    ).every((row) => mapEquals(batches[row['id']], row));
  }
}

String _backupSalt(Uint8List bytes) {
  final start = _poolBackupHeader.length;
  if (bytes.length < start + 44 ||
      bytes.length > _poolBackupLimit ||
      !listEquals(bytes.sublist(0, start), _poolBytes(_poolBackupHeader))) {
    throw const AddressPoolException('backup');
  }
  return base64.encode(bytes.sublist(start, start + 16));
}

Future<Map<String, Object?>> _openPoolSnapshot(
  Uint8List bytes,
  String encodedKey, {
  String errorCode = 'backup',
}) => Isolate.run(() {
  final key = base64.decode(encodedKey);
  final start = _poolBackupHeader.length + 16;
  try {
    _backupSalt(bytes);
    final plain = _automaticCipher(
      false,
      Uint8List.sublistView(bytes, start + 12),
      key,
      Uint8List.sublistView(bytes, start, start + 12),
    );
    try {
      final data = _poolObject(jsonDecode(utf8.decode(plain)));
      _verifyPoolBackup(
        data,
        data['service'] as String,
        data['platform'] as String,
      );
      return data;
    } finally {
      plain.fillRange(0, plain.length, 0);
    }
  } catch (_) {
    throw AddressPoolException(errorCode);
  } finally {
    key.fillRange(0, key.length, 0);
  }
});

extension OmniPoolConnectionManagement on OmniPoolAutomaticMaintenance {
  Future<Map<String, Object?>> _readRecord(String key) async {
    final raw = await pools._vault._omniStore.read(key);
    return raw == null ? {} : _poolObject(jsonDecode(raw));
  }

  Future<Map<String, Object?>> _connectionConfig(OmniPoolConnection c) =>
      _readRecord(_connectionStoreKey(c));

  Future<void> _saveConnectionConfig(
    OmniPoolConnection c,
    Map<String, Object?> config,
  ) =>
      pools._vault._omniStore.write(_connectionStoreKey(c), jsonEncode(config));

  // A previously enabled platform already has the user's backup key and
  // directory choice. Adopt that opt-in once, leaving its snapshots and keys
  // available for recovery. A saved connection pause always takes precedence.
  Future<void> _adoptEnabledPlatform(OmniPoolProject project) async {
    if (project.archived || project.platforms.isEmpty) return;
    final c = project.connection;
    final unchecked =
        project.platforms
            .map((p) => p.code)
            .where((p) => !_checkedLegacy.contains((c.service, p)))
            .toList()
          ..sort();
    if (unchecked.isEmpty) return;
    if ((await _connectionConfig(c)).isEmpty) {
      for (final p in unchecked) {
        final old = await _legacyConfig(c, p);
        if (old['enabled'] != true || !_hasLocalBackup(old)) continue;
        await _saveConnectionConfig(c, {
          'enabled': true,
          'directory': old['directory'],
          'directory_bookmark': old['directory_bookmark'] ?? old['bookmark'],
          'managed': false,
          'key': old['key'],
          'salt': old['salt'],
          'adopted_from': p,
          'writer': _poolID(),
          'generation': _poolID(),
        });
        break;
      }
    }
    _checkedLegacy.addAll(unchecked.map((p) => (c.service, p)));
  }

  // The connection keeps its chosen folder while an app-owned directory
  // serves as the local destination. Rotate the generation only on a switch
  // so every wallet gets a fresh verified snapshot in the new destination.
  Future<Map<String, Object?>> _resolveAutomaticDirectory(
    OmniPoolConnection c,
    int epoch,
  ) => pools._vault._serialize(() async {
    _check(epoch);
    final saved = await _connectionConfig(c);
    if (saved['enabled'] != true) return saved;
    final preferred = saved['preferred_directory'] as String?;
    if (saved['managed'] == true && preferred == null) {
      final path = await defaultDirectory(c);
      if (saved['directory'] != path) {
        final moved = {...saved, 'directory': path, 'generation': _poolID()};
        await _withLocalBackupDirectory(moved, epoch, (_) async {});
        await _rememberSource(c, saved);
        _check(epoch);
        await _saveConnectionConfig(c, moved);
        return moved;
      }
      return saved;
    }
    final custom = {
      ...saved,
      if (preferred != null) ...{
        'directory': preferred,
        'directory_bookmark': saved['preferred_bookmark'],
        'bookmark': saved['preferred_bookmark'],
        'managed': false,
      },
    };
    try {
      await _withLocalBackupDirectory(custom, epoch, (_) async {});
    } on AddressPoolException catch (e) {
      if (e.code != 'backup_directory') rethrow;
      final path = await defaultDirectory(c);
      if (preferred != null && saved['directory'] == path) return saved;
      final fallback = {
        ...saved,
        'preferred_directory': custom['directory'],
        'preferred_bookmark':
            custom['directory_bookmark'] ?? custom['bookmark'],
        'directory': path,
        'managed': true,
        'directory_bookmark': null,
        'bookmark': null,
        'generation': _poolID(),
      };
      await _withLocalBackupDirectory(fallback, epoch, (_) async {});
      _check(epoch);
      await _saveConnectionConfig(c, fallback);
      return fallback;
    }
    if (preferred != null) {
      await _rememberSource(c, saved);
      custom.remove('preferred_directory');
      custom.remove('preferred_bookmark');
      custom['generation'] = _poolID();
    }
    _check(epoch);
    if (!mapEquals(saved, custom)) await _saveConnectionConfig(c, custom);
    return custom;
  });

  String _progressKey(OmniPoolConnection c, String p) =>
      '${_connectionStoreKey(c)}.platform.${_scope(c, p)}';
  Future<Map<String, Object?>> _progress(OmniPoolConnection c, String p) async {
    final key = _progressKey(c, p);
    return {...await _readRecord(key), ...await _readRecord('$key.s3')};
  }

  Future<void> _saveProgress(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> progress,
  ) => pools._vault._omniStore.write(
    _progressKey(c, p),
    jsonEncode(
      Map.of(progress)
        ..remove('s3_target')
        ..remove('s3_revision'),
    ),
  );

  Future<void> _afterRestore(OmniPoolConnection c, String p) async {
    final legacy = await _legacyConfig(c, p);
    if (legacy.isNotEmpty) {
      await pools._vault._omniStore.write(
        _key(c, p),
        jsonEncode({...legacy, 'enabled': false}),
      );
    }
    final progress = _progressKey(c, p);
    await pools._vault._omniStore.delete('$progress.s3');
    await _saveProgress(c, p, {
      'needs_initial_sync': true,
      if ((await _connectionConfig(c))['adopted_from'] != null)
        'pause_after_restore': true,
    });
    _backupTargetChanged();
  }

  Future<String> _revision(OmniPoolConnection c, String p) async =>
      (await pools._db<String>('backupRevision', pools._scope(c, p)))!;

  Future<Set<String>> _localPlatforms(OmniPoolProject project) async => {
    ...project.platforms.map((p) => p.code),
    ...(await pools._db<List<Object?>>('localPlatforms', {
              'service': project.id,
            }) ??
            [])
        .cast<String>(),
  };

  Future<String> defaultDirectory(OmniPoolConnection c) async => (await pools
      ._db<String>('defaultBackupDirectory', {'service': c.service}))!;

  Future<OmniPoolConnectionSetup> connectionSettings(
    OmniPoolProject project,
  ) async {
    final c = project.connection;
    final saved = await _connectionConfig(c);
    final profile = await pools.s3Backups._profile(c);
    return (
      configured: saved.isNotEmpty,
      enabled: saved['enabled'] == true,
      needsPassword: saved['key'] == null && profile?.key == null,
      usesS3Key: saved.isEmpty ? profile?.key != null : saved['s3_key'] == true,
      managed: saved['managed'] != false,
      directory: saved['directory'] as String? ?? await defaultDirectory(c),
      preferredDirectory: saved['preferred_directory'] as String?,
    );
  }

  /// A selected directory carries a macOS security bookmark. An empty selection
  /// requests the app-managed folder. A null selection keeps the current one.
  Future<void> configureConnection(
    OmniPoolProject project, {
    required bool enabled,
    Map<String, Object?>? selection,
    String? passphrase,
  }) async {
    if (project.archived) throw const AddressPoolException('access');
    final c = project.connection;
    _cancel();
    final epoch = _epoch;
    await pools._vault._serialize(() async {
      final previous = await _connectionConfig(c);
      final config = {...previous, 'enabled': enabled}..remove('adopted_from');
      final profile = await pools.s3Backups._profile(c);
      if (enabled && profile != null && profile.key == null) {
        throw const AddressPoolException('s3_read_only');
      }
      if (config['key'] == null) {
        if (profile?.key != null) {
          config.addAll({
            'key': profile!.key,
            'salt': profile.salt,
            's3_key': true,
          });
        } else {
          if (passphrase == null || passphrase.runes.length < 12) {
            throw const AddressPoolException('passphrase');
          }
          final salt = _poolRandom(16);
          final key = await _automaticBackupKey(passphrase, salt);
          try {
            config.addAll({
              'key': base64.encode(key),
              'salt': base64.encode(salt),
            });
          } finally {
            key.fillRange(0, key.length, 0);
          }
        }
      }
      if (selection != null || previous.isEmpty) {
        config.remove('preferred_directory');
        config.remove('preferred_bookmark');
        final managed = selection?['path'] == null;
        config.addAll({
          'managed': managed,
          'directory': managed ? await defaultDirectory(c) : selection!['path'],
          'directory_bookmark': selection?['bookmark'],
          'bookmark': selection?['bookmark'],
        });
      }
      config['writer'] ??= _poolID();
      if (previous['directory'] != config['directory'] ||
          config['generation'] == null) {
        config['generation'] = _poolID();
      }
      if (enabled || selection != null || previous.isEmpty) {
        await _withLocalBackupDirectory(config, epoch, (dir) async {
          if (previous.isEmpty || selection != null) {
            try {
              config['directory_started_empty'] = !await dir
                  .list(followLinks: false)
                  .any((entry) => entry.path.endsWith('.akpool'));
            } on FileSystemException {
              throw const AddressPoolException('backup_directory');
            }
          }
        });
      }
      // Keep a previous custom folder discoverable after moving this connection.
      if (previous.isNotEmpty && previous['directory'] != config['directory']) {
        await _rememberSource(c, previous);
      }
      if (selection != null && previous['preferred_directory'] != null) {
        await _rememberSource(c, {
          'directory': previous['preferred_directory'],
          'directory_bookmark': previous['preferred_bookmark'],
        });
      }
      _check(epoch);
      await _saveConnectionConfig(c, config);
    });
    _directoryErrors.remove(c.service);
    if (passphrase != null) {
      final scan = await _scanHistory(
        project,
        await _localPlatforms(project),
        epoch,
        password: passphrase,
      );
      _directoryErrors[c.service] = scan.issues;
    }
    _backupTargetChanged();
  }

  Future<OmniPoolConnectionReport> connectionReport(
    OmniPoolProject project,
  ) async {
    final c = project.connection;
    final config = await _connectionConfig(c);
    final profile = await pools.s3Backups._profile(c);
    final issues = <String, String>{};
    var verified = 0, pending = 0;
    final platforms = await _localPlatforms(project);
    for (final p in platforms) {
      final scope = _scope(c, p);
      final error = _historyErrors[scope] ?? status(c, p).errorCode;
      if (error != null) issues[p] = error;
      final progress = await _progress(c, p);
      final revision = await _revision(c, p);
      final local =
          config.isNotEmpty &&
          progress['generation'] == config['generation'] &&
          progress['local_revision'] == revision;
      final remote =
          profile?.key != null &&
          progress['s3_target'] == profile!.id &&
          progress['s3_revision'] == revision;
      if (!_historyErrors.containsKey(scope) &&
          (config.isNotEmpty ? local : remote) &&
          (profile?.key == null || remote)) {
        verified++;
      } else if (config['enabled'] == true || await pools.hasSeed(c, p)) {
        pending++;
      }
    }
    return (
      verified: verified,
      pending: pending,
      issues: issues,
      directoryIssues: Map<String, String>.unmodifiable(
        _directoryErrors[c.service] ?? const {},
      ),
    );
  }

  Future<void> _rememberSource(
    OmniPoolConnection c,
    Map<String, Object?> value,
  ) async {
    final record = '${_connectionStoreKey(c)}.sources';
    final sources = await _readRecord(record);
    final path = (value['directory'] ?? value['path']) as String;
    sources[path] = {
      'directory': path,
      'managed': value['managed'] == true,
      'directory_bookmark': value['directory_bookmark'] ?? value['bookmark'],
    };
    await pools._vault._omniStore.write(record, jsonEncode(sources));
  }

  Future<Map<String, String>> _savedKeys(OmniPoolConnection c) async =>
      (await _readRecord(
        '${_connectionStoreKey(c)}.keys',
      )).cast<String, String>();
  Future<void> _rememberKeys(
    OmniPoolConnection c,
    Map<String, String> keys,
  ) async {
    if (keys.isEmpty) return;
    await pools._vault._serialize(() async {
      final all = await _savedKeys(c);
      await pools._vault._omniStore.write(
        '${_connectionStoreKey(c)}.keys',
        jsonEncode({...all, ...keys}),
      );
    });
  }

  Future<void> addHistoryDirectory(
    OmniPoolProject project,
    Map<String, Object?> selection, {
    String? password,
  }) async {
    final c = project.connection;
    final epoch = _epoch;
    await pools._vault._serialize(() => _rememberSource(c, selection));
    final codes = await _localPlatforms(project);
    final scan = await _scanHistory(
      project,
      codes,
      epoch,
      onlyPath: selection['path'] as String,
      password: password,
    );
    _backupTargetChanged();
    if (scan.issues.isNotEmpty) {
      throw AddressPoolException(scan.issues.values.first);
    }
  }

  Future<_PoolHistoryScan> _scanHistory(
    OmniPoolProject project,
    Set<String> codes,
    int epoch, {
    String? onlyPath,
    String? password,
  }) async {
    final c = project.connection;
    final config = await _connectionConfig(c);
    final profile = await pools.s3Backups._profile(c);
    final sources = <String, Map<String, Object?>>{};
    final keys = await _savedKeys(c);
    final unlocked = <String, String>{};
    final choices = <String, _PoolRecoveryChoice>{};
    final blocked = <String, String>{};
    final issues = <String, String>{};
    final knownNames = <String, String>{};
    final sourcePlatforms = <String, Set<String>>{};
    void block(Iterable<String> platforms, String code) {
      for (final p in platforms) {
        blocked[p] = code;
      }
    }

    void addSource(Map<String, Object?> value) {
      if (value['directory'] case final String path when path.isNotEmpty) {
        sources[path] = value;
      }
      if (value['salt'] case final String salt) {
        if (value['key'] case final String key) keys[salt] = key;
      }
    }

    final missing = <String>{};
    final preferred = config['preferred_directory'] as String?;
    if (preferred != null && config['directory_started_empty'] == true) {
      // This destination was checked before enabling. Only platforms that
      // subsequently wrote a snapshot can have missing wallet history here.
      sourcePlatforms[preferred] = {};
    }
    final rollingFiles = <String, String>{};
    for (final p in codes) {
      if (!await pools.hasSeed(c, p)) missing.add(p);
      final legacy = await _legacyConfig(c, p);
      addSource(legacy);
      if (legacy['directory'] case final String path) {
        final previousPlatforms = sourcePlatforms.putIfAbsent(path, () => {});
        if (legacy['backup_file'] case final String file) {
          knownNames['$path/$file'] = p;
          previousPlatforms.add(p);
        }
      }
      final progress = await _progress(c, p);
      if (progress['backup_file'] case final String name) {
        if (progress['generation'] == config['generation']) {
          rollingFiles["${config['directory']}/$name"] = p;
        }
        if (preferred != null) {
          sourcePlatforms.putIfAbsent(preferred, () => {}).add(p);
        }
      }
    }
    for (final entry in (await _readRecord(
      '${_connectionStoreKey(c)}.sources',
    )).values) {
      addSource(_poolObject(entry));
    }
    if (preferred != null) {
      addSource({
        'directory': preferred,
        'directory_bookmark': config['preferred_bookmark'],
      });
    }
    addSource(config);
    if (profile?.key != null) keys[profile!.salt!] = profile.key!;
    for (final entry in sources.entries) {
      if (onlyPath != null && entry.key != onlyPath) continue;
      try {
        await _withDirectory(Map.of(entry.value), epoch, (dir) async {
          await for (final file in dir.list(followLinks: false)) {
            _check(epoch);
            if (file is! File || !file.path.endsWith('.akpool')) continue;
            final name = file.uri.pathSegments.last;
            final managedName = RegExp(
              r'^asterkeel-.*-([0-9a-f]{64})-([0-9a-f]{48})\.akpool$',
            ).firstMatch(name);
            final associated =
                knownNames[file.path] ??
                rollingFiles[file.path] ??
                (managedName == null
                    ? null
                    : codes
                          .where((p) => _scope(c, p) == managedName.group(1))
                          .firstOrNull);
            final currentFile =
                rollingFiles.containsKey(file.path) ||
                managedName != null &&
                    associated != null &&
                    managedName.group(2) == config['writer'] &&
                    entry.key == config['directory'];
            if (currentFile && !missing.contains(associated)) {
              continue;
            }
            final stat = await file.stat();
            final fileKey = (c.service, file.path);
            final stamp = (profile?.id ?? '', stat.size, stat.modified);
            final previous = _historyFiles[fileKey];
            if (previous != null &&
                previous.stamp == stamp &&
                !missing.contains(previous.platform)) {
              continue;
            }
            try {
              final bytes = await _readBounded(
                file.openRead(),
                _poolBackupLimit,
              );
              final salt = _backupSalt(bytes);
              final savedKey = keys[salt] ?? unlocked[salt];
              String? key = savedKey;
              if (key == null && password != null) {
                final derived = await _automaticBackupKey(
                  password,
                  base64.decode(salt),
                );
                key = base64.encode(derived);
                derived.fillRange(0, derived.length, 0);
              }
              if (key == null) {
                throw const AddressPoolException('history_password');
              }
              final data = await _openPoolSnapshot(
                bytes,
                key,
                errorCode: savedKey == null ? 'history_password' : 'backup',
              );
              if (data['service'] != c.service) continue;
              final p = data['platform'] as String;
              if (password != null) unlocked[salt] = key;
              if (missing.contains(p)) {
                choices.putIfAbsent(p, _PoolRecoveryChoice.new).add(data);
              }
              if (profile?.key != null && !currentFile) {
                await pools.s3Backups._archive(
                  c,
                  p,
                  profile!,
                  bytes,
                  data,
                  () => _check(epoch),
                );
              }
              _historyFiles[fileKey] = (platform: p, stamp: stamp);
            } on AddressPoolException catch (error) {
              if (error.code == 'maintenance_cancelled') rethrow;
              issues[entry.key] = error.code;
              if (associated != null) {
                blocked[associated] = error.code;
              } else if (managedName == null &&
                  (error.code == 'history_password' ||
                      error.code == 'backup')) {
                // With an encrypted legacy filename the platform is unknowable
                // until the original password unlocks it.
                block(missing, error.code);
              }
            }
          }
        }, readOnly: true);
      } on AddressPoolException catch (error) {
        if (error.code == 'maintenance_cancelled') rethrow;
        final code =
            error.code == 'backup_directory' && entry.key != config['directory']
            ? 'history_directory'
            : error.code;
        issues[entry.key] = code;
        block(sourcePlatforms[entry.key] ?? missing, code);
      } on FileSystemException {
        final code = entry.key == config['directory']
            ? 'backup_directory'
            : 'history_directory';
        issues[entry.key] = code;
        block(sourcePlatforms[entry.key] ?? missing, code);
      }
    }
    await _rememberKeys(c, unlocked);
    return (choices: choices, issues: issues, blocked: blocked);
  }

  Future<void> _protectHistory(
    OmniPoolConnection c,
    String p,
    Map<String, Object?> config,
    _PoolS3Profile? profile,
    int epoch,
  ) async {
    final rev = await _revision(c, p);
    final progress = await _progress(c, p);
    final remote =
        profile?.key != null &&
        (progress['s3_revision'] != rev ||
            progress['s3_target'] != profile!.id);
    var local =
        config.isNotEmpty &&
        (progress['local_revision'] != rev ||
            progress['generation'] != config['generation']);
    if (!local && config.isNotEmpty) {
      // A restored, moved or externally removed file invalidates a saved
      // revision even if the SQLite contents have not changed.
      try {
        local = await _withDirectory(Map.of(config), epoch, (directory) async {
          final name = progress['backup_file'] as String?;
          if (name == null) return true;
          final file = File('${directory.path}/$name');
          if (await FileSystemEntity.type(file.path, followLinks: false) !=
              FileSystemEntityType.file) {
            return true;
          }
          final stat = await file.stat();
          return stat.size != progress['local_bytes'] ||
              stat.modified.microsecondsSinceEpoch !=
                  progress['local_modified'];
        }, readOnly: true);
      } on AddressPoolException catch (error) {
        if (error.code == 'maintenance_cancelled') rethrow;
        local = true;
      } on FileSystemException {
        local = true;
      }
    }
    if (!remote && !local) return;
    await pools._withSyncLog(c, p, 'backup_history', (log) async {
      // Previously generated wallet data can reach S3 even when an old local
      // directory is offline. New public batches still pass both gates.
      try {
        if (local) {
          await pools._vault._serialize(
            () => _saveLocalBackup(c, p, epoch, log: log),
          );
        }
      } finally {
        if (remote) await _backupToS3(c, p, epoch, log: log);
      }
    }, serialized: false);
  }

  Future<void> _preparePlatform(
    OmniPoolConnection c,
    String p,
    int epoch,
    _PoolRecoveryChoice? local,
    String? blocker,
    _OmniPoolLog log,
  ) async {
    if (await pools.hasSeed(c, p)) return;
    final choice = local ?? _PoolRecoveryChoice();
    await pools.s3Backups._findAutomatic(c, p, choice, () => _check(epoch));
    if (choice.ambiguous) throw const AddressPoolException('history_conflict');
    if (blocker != null &&
        (choice.content == null ||
            !{'history_directory', 'backup_directory'}.contains(blocker))) {
      throw AddressPoolException(blocker);
    }
    await pools._vault._serialize(() async {
      _check(epoch);
      if (await pools.hasSeed(c, p)) return;
      final scope = pools._scope(c, p);
      final content = choice.content;
      if (content == null) {
        await pools._db<void>('create', {
          ...scope,
          ..._poolSeed(pools.newMnemonic()),
        });
        await log.event({'type': 'automatic_seed'});
      } else {
        await pools._db<void>('restore', {
          ...scope,
          'seeds': content['seeds'],
          'batches': content['batches'],
          'active': _poolSeed(pools.newMnemonic()),
        });
        await log.event({'type': 'automatic_restore'});
      }
      final progress = await _progress(c, p);
      await _saveProgress(c, p, {...progress, 'needs_initial_sync': true});
    });
  }
}

extension _ConnectionS3History on OmniPoolS3Backups {
  String _archivePrefix(_PoolS3Profile profile, String scope) =>
      '${profile.target.prefix}/history/$scope/';

  Future<void> _archive(
    OmniPoolConnection c,
    String p,
    _PoolS3Profile profile,
    Uint8List original,
    Map<String, Object?> content,
    void Function() check,
  ) async {
    final scope = _scope(c, p);
    final path =
        '${_archivePrefix(profile, scope)}${profile.writer}-${_digest(original)}.akpool';
    final key = base64.decode(profile.key!);
    final salt = base64.decode(profile.salt!);
    try {
      await _withClient(profile, (client) async {
        var bytes = await client.get(path);
        if (bytes == null) {
          final encrypted = await _automaticEncryptInBackground(
            content,
            key,
            salt,
          );
          check();
          await client.put(path, encrypted);
          bytes = await client.get(path);
        }
        if (bytes == null) throw const AddressPoolException('s3_invalid');
        try {
          await _automaticVerifyInBackground(bytes, content, key, salt);
        } catch (_) {
          throw const AddressPoolException('s3_invalid');
        }
        check();
        await _assertTarget(c, profile.id);
      });
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  Future<void> _findAutomatic(
    OmniPoolConnection c,
    String p,
    _PoolRecoveryChoice choice,
    void Function() check, {
    String? password,
    Map<String, String>? newlyUnlocked,
    _PoolS3Profile? candidate,
  }) async {
    final profile = candidate ?? await _profile(c);
    if (profile == null) return;
    final scope = _scope(c, p);
    final prefix = _remotePrefix(profile, scope);
    final keys = candidate == null
        ? await _pools.maintenance._savedKeys(c)
        : <String, String>{};
    if (profile.key != null) keys[profile.salt!] = profile.key!;
    final derived = <String, String>{...keys, ...?newlyUnlocked};
    Future<String> keyFor(String salt) async {
      if (derived[salt] case final String value) return value;
      if (password == null || derived.length - keys.length >= 64) {
        throw const AddressPoolException('s3_recovery');
      }
      final key = await _automaticBackupKey(password, base64.decode(salt));
      try {
        return derived[salt] = base64.encode(key);
      } finally {
        key.fillRange(0, key.length, 0);
      }
    }

    Future<void> accept(Uint8List bytes) async {
      final salt = _backupSalt(bytes);
      final key = await keyFor(salt);
      final data = await _openPoolSnapshot(
        bytes,
        key,
        errorCode: password != null ? 's3_recovery' : 's3_invalid',
      );
      if (data['service'] != c.service || data['platform'] != p) {
        throw const AddressPoolException('s3_invalid');
      }
      check();
      choice.add(data);
      if (password != null) newlyUnlocked?[salt] = key;
    }

    await _withClient(profile, (client) async {
      final heads = <String, Map<String, Object?>>{};
      final writers = <String>{};
      await for (final path in client.keys(prefix)) {
        check();
        final name = path.substring(prefix.length);
        final match = RegExp(
          r'^([0-9a-f]{48})/([0-3])\.(json|akpool)$',
        ).firstMatch(name);
        if (match == null) continue;
        final writer = match.group(1)!;
        writers.add(writer);
        if (match.group(3) != 'json') continue;
        final marker = await _readMarker(client, path);
        if (marker == null) throw const AddressPoolException('s3_invalid');
        final salt = marker['salt'] as String;
        final encodedKey = await keyFor(salt);
        final key = base64.decode(encodedKey);
        try {
          if (!OmniPoolS3Backups._validMarker(
            marker,
            scope,
            writer,
            int.parse(match.group(2)!),
            key,
          )) {
            throw const AddressPoolException('s3_recovery');
          }
        } finally {
          key.fillRange(0, key.length, 0);
        }
        if (heads[writer] == null ||
            (heads[writer]!['revision'] as int) < (marker['revision'] as int)) {
          heads[writer] = marker;
        }
      }
      if (writers.length != heads.length) {
        throw const AddressPoolException('s3_invalid');
      }
      for (final entry in heads.entries) {
        final marker = entry.value;
        await accept(
          await _readSnapshot(
            client,
            '$prefix${entry.key}/${marker['slot']}',
            marker,
          ),
        );
      }
      final history = _archivePrefix(profile, scope);
      await for (final path in client.keys(history)) {
        check();
        if (!RegExp(
          r'^[0-9a-f]{48}-[0-9a-f]{64}\.akpool$',
        ).hasMatch(path.substring(history.length))) {
          continue;
        }
        final bytes = await client.get(path);
        if (bytes == null) throw const AddressPoolException('s3_invalid');
        await accept(bytes);
      }
    });
    if (candidate == null) {
      await _assertTarget(c, profile.key == null ? null : profile.id);
    }
  }
}

extension OmniPoolConnectionRecovery on OmniPoolAutomaticMaintenance {
  Future<void> unlockHistory(
    OmniPoolProject project,
    String recoveryKey,
  ) async {
    final c = project.connection;
    final learned = <String, String>{};
    final epoch = _epoch;
    try {
      for (final p in await _localPlatforms(project)) {
        await pools.s3Backups._findAutomatic(
          c,
          p,
          _PoolRecoveryChoice(),
          () => _check(epoch),
          password: recoveryKey,
          newlyUnlocked: learned,
        );
      }
    } finally {
      await _rememberKeys(c, learned);
      if (learned.isNotEmpty) _backupTargetChanged();
    }
    if (learned.isEmpty) throw const AddressPoolException('s3_recovery');
  }
}
