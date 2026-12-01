part of 'wallet_core.dart';

class OmniPoolS3Target {
  OmniPoolS3Target({
    required String endpoint,
    required this.bucket,
    required this.prefix,
    required this.accessKey,
    required this.secretKey,
    this.region = 'us-east-1',
  }) : endpoint = Uri.tryParse(endpoint.trim()) ?? Uri() {
    final uri = this.endpoint;
    final loopback = uri.host == '127.0.0.1' || uri.host == '::1';
    if (uri.host.isEmpty ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && !(loopback && uri.scheme == 'http')) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        !RegExp(r'^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$').hasMatch(bucket) ||
        !RegExp(r'^[A-Za-z0-9_-]+(?:/[A-Za-z0-9_-]+)*$').hasMatch(prefix) ||
        prefix.length > 160 ||
        !RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(region) ||
        accessKey.isEmpty ||
        secretKey.isEmpty) {
      throw const AddressPoolException('s3_settings');
    }
  }

  final Uri endpoint;
  final String bucket, prefix, accessKey, secretKey, region;

  bool get isLocal => endpoint.host == '127.0.0.1' || endpoint.host == '::1';

  String get _destination => '${endpoint.origin}/$bucket/$prefix';
}

typedef OmniPoolS3Settings = ({
  String endpoint,
  String bucket,
  String prefix,
  String region,
  bool canBackup,
  bool local,
});

typedef OmniPoolS3PlatformStatus = ({bool pending, DateTime? verifiedAt});

class _PoolS3Client {
  _PoolS3Client(this.target, this.httpClient)
    : _signer = sigv4.AWSSigV4Signer(
        credentialsProvider: aws.AWSCredentialsProvider(
          aws.AWSCredentials(target.accessKey, target.secretKey),
        ),
      );

  final OmniPoolS3Target target;
  final http.Client httpClient;
  final sigv4.AWSSigV4Signer _signer;

  Future<Uint8List?> _request(
    aws.AWSHttpMethod method, {
    String? key,
    Map<String, String>? query,
    Uint8List? body,
    int limit = _poolBackupLimit,
    bool allowMissing = false,
  }) async {
    try {
      final endpoint = target.endpoint;
      final signed = await _signer.sign(
        aws.AWSHttpRequest(
          method: method,
          uri: endpoint.replace(
            path: key == null ? '/${target.bucket}' : '/${target.bucket}/$key',
            queryParameters: query,
          ),
          body: body,
        ),
        credentialScope: sigv4.AWSCredentialScope(
          region: target.region,
          service: aws.AWSService.s3,
        ),
        serviceConfiguration: sigv4.S3ServiceConfiguration(),
      );
      final request = http.Request(method.value, signed.uri)
        ..followRedirects = false
        ..headers.addAll(signed.headers);
      if (body != null) request.bodyBytes = body;
      final response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 404 && allowMissing) {
        await response.stream.listen(null).cancel();
        return null;
      }
      if (response.statusCode != 200 && response.statusCode != 204) {
        await response.stream.listen(null).cancel();
        throw AddressPoolException(
          response.statusCode == 401 || response.statusCode == 403
              ? 's3_access'
              : 's3_unavailable',
        );
      }
      return await _readBounded(
        response.stream,
        limit,
      ).timeout(const Duration(seconds: 60));
    } on AddressPoolException {
      rethrow;
    } on TimeoutException {
      throw const AddressPoolException('s3_timeout');
    } catch (_) {
      throw const AddressPoolException('s3_unavailable');
    }
  }

  Future<void> put(String key, Uint8List body) async {
    await _request(aws.AWSHttpMethod.put, key: key, body: body, limit: 8192);
  }

  Future<Uint8List?> get(String key, {int limit = _poolBackupLimit}) =>
      _request(
        aws.AWSHttpMethod.get,
        key: key,
        allowMissing: true,
        limit: limit,
      );

  Stream<String> markers(String prefix) => keys(prefix).where(
    (key) => RegExp(
      r'^[0-9a-f]{48}/[0-3]\.json$',
    ).hasMatch(key.substring(prefix.length)),
  );

  Stream<String> keys(String prefix) async* {
    String? token;
    final tokens = <String>{};
    do {
      final bytes = await _request(
        aws.AWSHttpMethod.get,
        query: {
          'list-type': '2',
          'prefix': prefix,
          'max-keys': '1000',
          'continuation-token': ?token,
        },
        limit: 2 * 1024 * 1024,
      );
      try {
        final root = xml.XmlDocument.parse(utf8.decode(bytes!)).rootElement;
        if (root.name.local != 'ListBucketResult') {
          throw const AddressPoolException('s3_invalid');
        }
        for (final row in root.childElements.where(
          (element) => element.name.local == 'Contents',
        )) {
          final key = row.childElements
              .where((element) => element.name.local == 'Key')
              .singleOrNull
              ?.innerText;
          if (key == null || !key.startsWith(prefix)) continue;
          yield key;
        }
        final truncated = root.childElements
            .where((element) => element.name.local == 'IsTruncated')
            .single
            .innerText;
        if (truncated != 'true' && truncated != 'false') {
          throw const AddressPoolException('s3_invalid');
        }
        token = truncated == 'true'
            ? root.childElements
                  .where(
                    (element) => element.name.local == 'NextContinuationToken',
                  )
                  .single
                  .innerText
            : null;
        if (token != null &&
            (token.isEmpty || !tokens.add(token) || tokens.length >= 100)) {
          throw const AddressPoolException('s3_invalid');
        }
      } catch (_) {
        throw const AddressPoolException('s3_invalid');
      }
    } while (token != null);
  }
}

Future<Uint8List> _readBounded(Stream<List<int>> stream, int limit) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (bytes.length + chunk.length > limit) {
      throw const AddressPoolException('s3_invalid');
    }
    bytes.add(chunk);
  }
  return bytes.takeBytes();
}

class _PoolS3Profile {
  const _PoolS3Profile(this.target, this.writer, this.salt, this.key);

  final OmniPoolS3Target target;
  final String writer;
  final String? salt, key;

  String get id => _digest(_poolBytes('${target._destination}\n$writer'));

  Map<String, Object?> toJson() => {
    'endpoint': target.endpoint.origin,
    'bucket': target.bucket,
    'prefix': target.prefix,
    'region': target.region,
    'access': target.accessKey,
    'secret': target.secretKey,
    'writer': writer,
    'salt': salt,
    'key': key,
  };

  factory _PoolS3Profile.fromJson(Map<String, Object?> data) => _PoolS3Profile(
    OmniPoolS3Target(
      endpoint: data['endpoint'] as String,
      bucket: data['bucket'] as String,
      prefix: data['prefix'] as String,
      region: data['region'] as String,
      accessKey: data['access'] as String,
      secretKey: data['secret'] as String,
    ),
    data['writer'] as String,
    data['salt'] as String?,
    data['key'] as String?,
  );
}

class OmniPoolS3Version {
  OmniPoolS3Version._(this._marker, this._target, this._slotKey);

  final Map<String, Object?> _marker;
  final String _target, _slotKey;

  String get source => _marker['source'] as String;
  DateTime? get time => DateTime.tryParse(_marker['time'] as String? ?? '');
  int? get revision => _marker['revision'] as int?;
  bool get archived => _marker['archive'] == true;
  int get batchCount => _marker['batches'] as int? ?? 0;
}

class OmniPoolS3Backups {
  OmniPoolS3Backups._(this._pools, this._clientFactory);

  static const _profileKey = 'stone_wallet.v1.omni_s3';
  final OmniAddressPools _pools;
  final http.Client Function()? _clientFactory;
  final _running = <String, Future<void>>{};
  bool _connecting = false;

  String _profileStorage(OmniPoolConnection? c) => c == null
      ? _profileKey
      : '$_profileKey.connection.${_digest(_poolBytes(c.service))}';

  // Called under the vault lock. Settings from the formerly shared backup
  // center belong to the connections present when the wallet is upgraded.
  Future<void> _adoptLegacy(List<OmniPoolProject> projects) async {
    if (projects.isEmpty) return;
    final store = _pools._vault._omniStore;
    final legacy = await store.read(_profileKey);
    if (legacy == null) return;
    for (final project in projects) {
      final key = _profileStorage(project.connection);
      if (await store.read(key) == null) await store.write(key, legacy);
    }
    await store.delete(_profileKey);
  }

  Future<_PoolS3Profile?> _profile([OmniPoolConnection? c]) async {
    final raw = await _pools._vault._omniStore.read(_profileStorage(c));
    return raw == null
        ? null
        : _PoolS3Profile.fromJson(_poolObject(jsonDecode(raw)));
  }

  Future<OmniPoolS3Settings?> settings([OmniPoolConnection? connection]) async {
    final profile = await _profile(connection);
    if (profile == null) return null;
    final t = profile.target;
    return (
      endpoint: t.endpoint.origin,
      bucket: t.bucket,
      prefix: t.prefix,
      region: t.region,
      canBackup: profile.key != null,
      local: t.isLocal,
    );
  }

  String newRecoveryKey() => base64Url.encode(_poolRandom(24));

  Future<void> connect(
    OmniPoolS3Target target, {
    String? recoveryKey,
    OmniPoolConnection? connection,
    bool unlockExisting = false,
  }) async {
    if (!_pools._vault.supportsOmniManagement ||
        _connecting ||
        (unlockExisting && (connection == null || recoveryKey == null))) {
      throw const AddressPoolException('s3_settings');
    }
    _connecting = true;
    try {
      final previous = await _profile(connection);
      final sameTarget = previous?.target._destination == target._destination;
      final keepsKey = recoveryKey == null && previous?.key != null;
      if (recoveryKey != null &&
          !RegExp(r'^[A-Za-z0-9_-]{32}$').hasMatch(recoveryKey)) {
        throw const AddressPoolException('s3_settings');
      }
      final writer = sameTarget && recoveryKey == null
          ? previous!.writer
          : _poolID();
      final salt = recoveryKey == null ? null : _poolRandom(16);
      String? key = keepsKey ? previous!.key : null;
      if (salt != null) {
        final derived = await _automaticBackupKey(recoveryKey!, salt);
        try {
          key = base64.encode(derived);
        } finally {
          derived.fillRange(0, derived.length, 0);
        }
      }
      final profile = _PoolS3Profile(
        target,
        writer,
        salt == null ? previous?.salt : base64.encode(salt),
        key,
      );
      await _withClient(profile, (client) async {
        await client.markers('${target.prefix}/v1/').isEmpty;
        if (profile.key == null) return;
        final path = '${target.prefix}/probe/$writer';
        final sample = _poolRandom(32);
        await client.put(path, sample);
        if (!listEquals(await client.get(path, limit: 32), sample)) {
          throw const AddressPoolException('s3_invalid');
        }
      });
      final learned = <String, String>{};
      if (unlockExisting) {
        final project = (await _pools.projects())
            .where((p) => p.id == connection!.service)
            .firstOrNull;
        if (project == null) throw const AddressPoolException('s3_settings');
        for (final p in await _pools.maintenance._localPlatforms(project)) {
          await _findAutomatic(
            project.connection,
            p,
            _PoolRecoveryChoice(),
            () {},
            password: recoveryKey,
            newlyUnlocked: learned,
            candidate: profile,
          );
        }
        await _pools.maintenance._rememberKeys(project.connection, learned);
      }
      await _pools._vault._serialize(() async {
        _pools.maintenance._cancel();
        await _pools._vault._omniStore.write(
          _profileStorage(connection),
          jsonEncode(profile.toJson()),
        );
        if (connection == null) {
          await _adoptLegacy(await _pools._loadProjects());
        }
        _pools.maintenance._backupTargetChanged();
      });
    } finally {
      _connecting = false;
    }
  }

  Future<T> _withClient<T>(
    _PoolS3Profile profile,
    Future<T> Function(_PoolS3Client) run,
  ) async {
    final client = _clientFactory?.call() ?? http.Client();
    try {
      return await run(_PoolS3Client(profile.target, client));
    } finally {
      client.close();
    }
  }

  String _scope(OmniPoolConnection c, String platform) =>
      _digest(_poolBytes('${c.service}\n$platform'));

  String _stateKey(_PoolS3Profile profile, String scope) =>
      '$_profileKey.${profile.id}.$scope';

  String _remotePrefix(_PoolS3Profile profile, String scope) =>
      '${profile.target.prefix}/v1/$scope/';

  Future<Map<String, Object?>> _state(
    _PoolS3Profile profile,
    String scope,
  ) async {
    final raw = await _pools._vault._omniStore.read(_stateKey(profile, scope));
    return raw == null ? {} : _poolObject(jsonDecode(raw));
  }

  Future<OmniPoolS3PlatformStatus?> status(
    OmniPoolConnection c,
    String platform,
  ) async {
    final profile = await _profile(c);
    if (profile?.key == null) return null;
    final state = await _state(profile!, _scope(c, platform));
    final confirmed = state['confirmed'] as Map?;
    return (
      pending:
          state['needs_confirmation'] == true ||
          state['pending'] != null ||
          confirmed == null,
      verifiedAt: DateTime.tryParse(confirmed?['time'] as String? ?? ''),
    );
  }

  Future<String?> _ensure(
    OmniPoolConnection c,
    String platform, {
    String? batchId,
    void Function()? check,
    _OmniPoolLog? log,
  }) async {
    final profile = await _profile(c);
    if (profile?.key == null) return null;
    final scope = _scope(c, platform);
    final lock = '${profile!.id}/$scope';
    final waiting = _running[lock];
    if (waiting != null) {
      await waiting;
      check?.call();
      return _ensure(c, platform, batchId: batchId, check: check, log: log);
    }
    final work = _publish(profile, c, platform, scope, batchId, check, log);
    _running[lock] = work;
    try {
      await work;
      return profile.id;
    } finally {
      _running.remove(lock);
    }
  }

  Future<void> _assertTarget(OmniPoolConnection c, String? id) async {
    final profile = await _profile(c);
    if ((profile?.key == null ? null : profile!.id) != id) {
      throw const AddressPoolException('s3_unavailable');
    }
  }

  Future<void> _publish(
    _PoolS3Profile profile,
    OmniPoolConnection c,
    String platform,
    String scope,
    String? batchId,
    void Function()? check,
    _OmniPoolLog? log,
  ) async {
    check?.call();
    await log?.event({'type': 's3_backup_started'});
    final dbScope = _pools._scope(c, platform);
    final data = _poolObject(
      await _pools._db<Map<Object?, Object?>>('backup', dbScope),
    );
    final batches = _poolRows(data['batches']);
    if (_poolRows(data['seeds']).isEmpty ||
        (batchId != null && !batches.any((batch) => batch['id'] == batchId))) {
      throw const AddressPoolException('backup_required');
    }
    final content = {'service': c.service, 'platform': platform, ...data};
    final key = base64.decode(profile.key!);
    final salt = base64.decode(profile.salt!);
    final fingerprint = _mac(key, 'snapshot\n${jsonEncode(content)}');
    final state = await _state(profile, scope);
    final prefix = '${_remotePrefix(profile, scope)}${profile.writer}/';
    Future<void> save() => _pools._vault._omniStore.write(
      _stateKey(profile, scope),
      jsonEncode(state),
    );
    try {
      final confirmed = state['confirmed'];
      var current =
          confirmed != null &&
          state['fingerprint'] == fingerprint &&
          state['pending'] == null;
      if (current && (batchId != null || state['needs_confirmation'] == true)) {
        // A previous read-back is durable. Check that its confirmation still exists.
        try {
          await _withClient(profile, (client) async {
            final marker = _poolObject(confirmed);
            final remote = await _readMarker(
              client,
              '$prefix${marker['slot']}.json',
            );
            if (!_sameMarker(remote, marker)) {
              throw const AddressPoolException('s3_invalid');
            }
            await _readSnapshot(client, '$prefix${marker['slot']}', marker);
          });
        } on AddressPoolException catch (error) {
          state['needs_confirmation'] = true;
          await save();
          if (error.code != 's3_invalid') rethrow;
          current = false;
        }
      }
      if (!current) {
        final staging = await _pools._db<String>('s3StagingDirectory');
        if (staging == null) throw const AddressPoolException('backup');
        final file = File(
          '$staging${Platform.pathSeparator}${profile.id}-$scope.akpool',
        );
        var pending = state['pending'] == null
            ? null
            : _poolObject(state['pending']);
        Uint8List? bytes;
        if (pending != null &&
            state['pending_fingerprint'] == fingerprint &&
            await file.exists()) {
          bytes = await _readBounded(file.openRead(), _poolBackupLimit);
          if (pending['sha256'] != _digest(bytes)) bytes = null;
        }
        // Remember progress before contacting S3 so an initial outage is visible.
        state['needs_confirmation'] = true;
        await save();
        if (bytes == null) {
          final latest = await _withClient(profile, (client) async {
            var revision = (confirmed as Map?)?['revision'] as int? ?? 0;
            for (var slot = 0; slot < 4; slot++) {
              final marker = await _catalogMarker(client, '$prefix$slot.json');
              if (marker != null &&
                  _validMarker(marker, scope, profile.writer, slot, key)) {
                revision = max(revision, marker['revision'] as int);
              }
            }
            return revision;
          });
          check?.call();
          final revision = latest + 1;
          bytes = await _automaticEncryptInBackground(content, key, salt);
          final partial = File('${file.path}.partial');
          try {
            await partial.writeAsBytes(bytes, flush: true);
            final reopened = await _readBounded(
              partial.openRead(),
              _poolBackupLimit,
            );
            await _automaticVerifyInBackground(reopened, content, key, salt);
            check?.call();
            await partial.rename(file.path);
          } finally {
            if (await partial.exists()) await partial.delete();
          }
          pending = {
            'version': 1,
            'scope': scope,
            'source': profile.writer,
            'slot': revision % 4,
            'revision': revision,
            'time': DateTime.now().toUtc().toIso8601String(),
            'salt': profile.salt,
            'sha256': _digest(bytes),
            'length': bytes.length,
          };
          pending['mac'] = _markerMac(key, pending);
          state['pending'] = pending;
          state['pending_fingerprint'] = fingerprint;
          await save();
        }
        final candidate = pending!;
        final snapshot = bytes;
        final slotKey = '$prefix${candidate['slot']}';
        await _withClient(profile, (client) async {
          final remote = await _catalogMarker(client, '$slotKey.json');
          if (!_sameMarker(remote, candidate)) {
            if (remote != null &&
                _validMarker(
                  remote,
                  scope,
                  profile.writer,
                  candidate['slot'] as int,
                  key,
                ) &&
                (remote['revision'] as int) >= (candidate['revision'] as int)) {
              throw const AddressPoolException('s3_invalid');
            }
            check?.call();
            await client.put('$slotKey.akpool', snapshot);
            check?.call();
            await _readSnapshot(client, slotKey, candidate);
            await log?.event({'type': 's3_ciphertext_verified'});
            check?.call();
            await client.put(
              '$slotKey.json',
              _poolBytes(jsonEncode(candidate)),
            );
            final committed = await _readMarker(client, '$slotKey.json');
            if (!_sameMarker(committed, candidate)) {
              throw const AddressPoolException('s3_invalid');
            }
          } else {
            await _readSnapshot(client, slotKey, candidate);
          }
        });
        check?.call();
        await _assertTarget(c, profile.id);
        state['confirmed'] = candidate;
        state['fingerprint'] = fingerprint;
        state.remove('pending');
        state.remove('pending_fingerprint');
      }
      check?.call();
      await _assertTarget(c, profile.id);
      state.remove('needs_confirmation');
      await save();
      await log?.event({'type': 's3_backup_verified'});
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  Future<List<OmniPoolS3Version>> versions(
    OmniPoolConnection c,
    String platform,
    String recoveryKey,
  ) async {
    final profile = await _profile(c);
    if (profile == null) throw const AddressPoolException('s3_settings');
    final scope = _scope(c, platform);
    final prefix = _remotePrefix(profile, scope);
    final keys = <String, Uint8List>{};
    final results = <String, List<OmniPoolS3Version>>{};
    var sawMarker = false;
    final archives = <OmniPoolS3Version>[];
    try {
      await _withClient(profile, (client) async {
        await for (final path in client.markers(prefix)) {
          sawMarker = true;
          final marker = await _catalogMarker(client, path);
          if (marker == null) continue;
          final name = path.substring(prefix.length).split('/');
          final salt = marker['salt'] as String;
          if (!keys.containsKey(salt) && keys.length >= 32) {
            throw const AddressPoolException('s3_invalid');
          }
          final key = keys[salt] ??= await _automaticBackupKey(
            recoveryKey,
            base64.decode(salt),
          );
          final slot = int.parse(name.last[0]);
          if (!_validMarker(marker, scope, name.first, slot, key)) continue;
          results
              .putIfAbsent(name.first, () => [])
              .add(
                OmniPoolS3Version._(
                  marker,
                  profile.id,
                  path.substring(0, path.length - 5),
                ),
              );
        }
        final history = _archivePrefix(profile, scope);
        await for (final path in client.keys(history)) {
          final name = path.substring(history.length);
          if (!RegExp(r'^[0-9a-f]{48}-[0-9a-f]{64}\.akpool$').hasMatch(name)) {
            continue;
          }
          sawMarker = true;
          final bytes = await client.get(path);
          if (bytes == null) throw const AddressPoolException('s3_invalid');
          final salt = _backupSalt(bytes);
          if (!keys.containsKey(salt) && keys.length >= 32) {
            throw const AddressPoolException('s3_invalid');
          }
          final key = keys[salt] ??= await _automaticBackupKey(
            recoveryKey,
            base64.decode(salt),
          );
          try {
            final data = await _openPoolSnapshot(bytes, base64.encode(key));
            if (data['service'] != c.service || data['platform'] != platform) {
              continue;
            }
            archives.add(
              OmniPoolS3Version._(
                {
                  'archive': true,
                  'scope': scope,
                  'source': name.substring(49, 113),
                  'sha256': _digest(bytes),
                  'length': bytes.length,
                  'batches': _poolRows(data['batches']).length,
                },
                profile.id,
                path.substring(0, path.length - 7),
              ),
            );
          } on AddressPoolException {
            // Historical files may have been written under another recovery key.
            continue;
          }
        }
      });
      if (results.isEmpty && archives.isEmpty && sawMarker) {
        throw const AddressPoolException('s3_recovery');
      }
      final recent = [
        for (final group in results.values)
          ...(group..sort((a, b) => b.revision!.compareTo(a.revision!))).take(
            3,
          ),
      ]..sort((a, b) => b.time!.compareTo(a.time!));
      return [...recent, ...archives];
    } finally {
      for (final key in keys.values) {
        key.fillRange(0, key.length, 0);
      }
    }
  }

  Future<void> restore(
    OmniPoolConnection c,
    String platform,
    OmniPoolS3Version version,
    String recoveryKey,
  ) async {
    final profile = await _profile(c);
    if (profile == null ||
        profile.id != version._target ||
        version._marker['scope'] != _scope(c, platform) ||
        await _pools.hasSeed(c, platform)) {
      throw const AddressPoolException('s3_recovery');
    }
    final bytes = await _withClient(profile, (client) async {
      if (version.archived) {
        return _readSnapshot(client, version._slotKey, version._marker);
      }
      final marker = await _readMarker(client, '${version._slotKey}.json');
      if (!_sameMarker(marker, version._marker)) {
        throw const AddressPoolException('s3_invalid');
      }
      return _readSnapshot(client, version._slotKey, version._marker);
    });
    final data = await _readPoolBackupBytes(
      bytes,
      recoveryKey,
      c.service,
      platform,
    );
    await _pools._vault._serialize(() async {
      if (await _pools.hasSeed(c, platform)) {
        throw const AddressPoolException('s3_recovery');
      }
      if ((await _profile(c))?.id != profile.id) {
        throw const AddressPoolException('s3_settings');
      }
      _pools.maintenance._cancel();
      await _pools._db<void>('restore', {
        ..._pools._scope(c, platform),
        'seeds': data['seeds'],
        'batches': data['batches'],
        'active': _poolSeed(_pools.newMnemonic()),
      });
      await _pools.maintenance._afterRestore(c, platform);
    });
  }

  Future<Map<String, Object?>?> _catalogMarker(
    _PoolS3Client client,
    String path,
  ) async {
    try {
      return await _readMarker(client, path);
    } on AddressPoolException catch (error) {
      if (error.code != 's3_invalid') rethrow;
      return null;
    }
  }

  static bool _sameMarker(
    Map<String, Object?>? remote,
    Map<String, Object?> expected,
  ) => mapEquals(remote, expected);

  Future<Map<String, Object?>?> _readMarker(
    _PoolS3Client client,
    String path,
  ) async {
    final bytes = await client.get(path, limit: 4096);
    if (bytes == null) return null;
    try {
      final marker = _poolObject(jsonDecode(utf8.decode(bytes)));
      if (marker['version'] != 1 ||
          marker['slot'] is! int ||
          marker['revision'] is! int ||
          (marker['revision'] as int) < 1 ||
          marker['length'] is! int ||
          (marker['length'] as int) < 1 ||
          (marker['length'] as int) > _poolBackupLimit ||
          DateTime.tryParse(marker['time'] as String? ?? '') == null ||
          base64.decode(marker['salt'] as String).length != 16 ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(marker['sha256'] as String) ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(marker['mac'] as String)) {
        throw const AddressPoolException('s3_invalid');
      }
      return marker;
    } catch (_) {
      throw const AddressPoolException('s3_invalid');
    }
  }

  Future<Uint8List> _readSnapshot(
    _PoolS3Client client,
    String path,
    Map<String, Object?> marker,
  ) async {
    final bytes = await client.get(
      '$path.akpool',
      limit: marker['length'] as int,
    );
    if (bytes == null ||
        bytes.length != marker['length'] ||
        _digest(bytes) != marker['sha256']) {
      throw const AddressPoolException('s3_invalid');
    }
    return bytes;
  }

  static String _mac(Uint8List key, String value) =>
      hashes.Hmac(hashes.sha256, key).convert(_poolBytes(value)).toString();

  static String _markerMac(Uint8List key, Map<String, Object?> marker) => _mac(
    key,
    'asterkeel-s3-marker-v1\n${jsonEncode([
      for (final field in ['version', 'scope', 'source', 'slot', 'revision', 'time', 'salt', 'sha256', 'length']) marker[field],
    ])}',
  );

  static bool _validMarker(
    Map<String, Object?> marker,
    String scope,
    String source,
    int slot,
    Uint8List key,
  ) {
    if (marker['scope'] != scope ||
        marker['source'] != source ||
        marker['slot'] != slot ||
        (marker['revision'] as int) % 4 != slot) {
      return false;
    }
    final expected = _markerMac(key, marker);
    final actual = marker['mac'] as String;
    var mismatch = 0;
    for (var i = 0; i < expected.length; i++) {
      mismatch |= expected.codeUnitAt(i) ^ actual.codeUnitAt(i);
    }
    return mismatch == 0;
  }
}
