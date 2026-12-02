part of 'wallet_core.dart';

const _poolChains = ['bsc', 'tron'];
const _poolServiceKey = 'stone_wallet.v1.omni_connection';
const _poolProjectsKey = 'stone_wallet.v1.omni_projects';
const _poolBackupLimit = 64 * 1024 * 1024;
const _poolWireLimit = 4 * 1024 * 1024;
const _poolBackupHeader = 'asterkeel-omni-pool-backup-v1';
const _poolReadTimeout = Duration(seconds: 30);
const _poolUploadTimeout = Duration(seconds: 90);
final _poolRecordId = RegExp(r'^[0-9a-f]{48}$');

class AddressPoolException implements Exception {
  const AddressPoolException(
    this.code, {
    this.httpStatus,
    this.requestId,
    this.timedOut = false,
  });
  final String code;
  final int? httpStatus;
  final String? requestId;
  final bool timedOut;

  bool get canRetryRead =>
      code == 'network' ||
      code == 'replay' ||
      const {502, 503, 504}.contains(httpStatus);

  bool get uploadReceiptUncertain =>
      canRetryRead ||
      const {
        'signature',
        'response',
        'device_auth',
        'endpoint',
        'redirect',
        'service_unavailable',
      }.contains(code);
}

typedef OmniPoolUploadCheck = ({int confirmed, int ready, int needsBackup});

enum OmniPoolUploadStage {
  localBatch,
  remoteCheck,
  send,
  confirmAfterDisconnect,
  saveReceipt,
  inventory,
}

typedef OmniPoolSeedSummary = ({
  String id,
  bool active,
  int bscCount,
  int tronCount,
});

class OmniPoolConnection {
  OmniPoolConnection(
    String url,
    this.device,
    String publicKey,
    String fingerprint,
  ) : origin = Uri.tryParse(url.trim()) ?? Uri(),
      publicKey = publicKey.trim(),
      fingerprint = fingerprint.replaceAll(':', '').trim().toLowerCase() {
    if (origin.scheme != 'https' ||
        origin.host.isEmpty ||
        origin.authority.contains('@') ||
        origin.hasQuery ||
        origin.hasFragment ||
        (origin.path.isNotEmpty && origin.path != '/') ||
        !RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(device) ||
        _digest(_poolPem(this.publicKey)) != this.fingerprint) {
      throw const AddressPoolException('connection');
    }
    _poolUnwrapKey(_poolPem(this.publicKey));
  }

  final Uri origin;
  final String device, publicKey, fingerprint;

  // Include the independently verified server key in the local namespace.
  String get service => '${origin.origin}#$fingerprint';

  Map<String, Object> toJson() => {
    'url': origin.origin,
    'device': device,
    'public_key': publicKey,
    'fingerprint': fingerprint,
  };

  factory OmniPoolConnection.fromJson(Map<String, Object?> data) =>
      OmniPoolConnection(
        data['url'] as String,
        data['device'] as String,
        data['public_key'] as String,
        data['fingerprint'] as String,
      );
}

enum OmniPoolProjectStatus { unchecked, connected, pending, unavailable }

class OmniPoolPlatform {
  const OmniPoolPlatform(this.code, this.name);

  factory OmniPoolPlatform.fromJson(Map<String, Object?> data) {
    final code = data['code'], name = data['name'];
    if (code is! String ||
        code.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const AddressPoolException('response');
    }
    return OmniPoolPlatform(code, name);
  }

  final String code, name;
  Map<String, Object> toJson() => {'code': code, 'name': name};
}

class OmniPoolProject {
  const OmniPoolProject({
    required this.connection,
    required this.name,
    this.archived = false,
    this.platforms = const [],
    this.removedPlatforms = const {},
    this.businessPlatforms = const [],
    this.supportsDeviceManagement,
    this.status = OmniPoolProjectStatus.unchecked,
    this.checkedAt,
    this.verifiedAt,
    this.failure,
  });

  factory OmniPoolProject.fromJson(Map<String, Object?> data) =>
      OmniPoolProject(
        connection: OmniPoolConnection.fromJson(
          _poolObject(data['connection']),
        ),
        name: data['name'] as String,
        archived: data['archived'] as bool,
        platforms: List.unmodifiable(
          _poolRows(data['platforms']).map(OmniPoolPlatform.fromJson),
        ),
        removedPlatforms: Set.unmodifiable(
          (data['removed_platforms'] as List? ?? const []).cast<String>(),
        ),
        businessPlatforms: List.unmodifiable(
          _poolRows(
            data['business_platforms'] ?? const [],
          ).map(OmniDeviceGrant.fromJson),
        ),
        supportsDeviceManagement: data['device_management'] as bool?,
        status: OmniPoolProjectStatus.values.byName(data['status'] as String),
        checkedAt: _date(data['checked_at']),
        verifiedAt: _date(data['verified_at']),
        failure: data['failure'] as String?,
      );

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  final OmniPoolConnection connection;
  final String name;
  final bool archived;
  final List<OmniPoolPlatform> platforms;
  final Set<String> removedPlatforms;
  final List<OmniDeviceGrant> businessPlatforms;
  final bool? supportsDeviceManagement;
  final OmniPoolProjectStatus status;
  final DateTime? checkedAt, verifiedAt;
  final String? failure;

  String get id => connection.service;

  OmniPoolProject withSettings({
    String? name,
    bool? archived,
    Set<String>? removedPlatforms,
  }) => OmniPoolProject(
    connection: connection,
    name: name ?? this.name,
    archived: archived ?? this.archived,
    platforms: List.unmodifiable(
      platforms.where(
        (platform) => !(removedPlatforms ?? this.removedPlatforms).contains(
          platform.code,
        ),
      ),
    ),
    removedPlatforms: removedPlatforms ?? this.removedPlatforms,
    businessPlatforms: List.unmodifiable(
      businessPlatforms.where(
        (platform) => !(removedPlatforms ?? this.removedPlatforms).contains(
          platform.code,
        ),
      ),
    ),
    supportsDeviceManagement: supportsDeviceManagement,
    status: status,
    checkedAt: checkedAt,
    verifiedAt: verifiedAt,
    failure: failure,
  );

  Map<String, Object?> toJson() => {
    'connection': connection.toJson(),
    'name': name,
    'archived': archived,
    'platforms': platforms.map((p) => p.toJson()).toList(),
    if (removedPlatforms.isNotEmpty)
      'removed_platforms': removedPlatforms.toList()..sort(),
    'business_platforms': businessPlatforms.map((p) => p.toJson()).toList(),
    'device_management': ?supportsDeviceManagement,
    'status': status.name,
    'checked_at': checkedAt?.toIso8601String(),
    'verified_at': verifiedAt?.toIso8601String(),
    'failure': failure,
  };
}

class OmniRemovalPlan {
  OmniRemovalPlan._(this.service, this.platform, Map<String, Object?> result)
    : revision = result['revision'] as String,
      _platforms = _poolRows(result['platforms']);

  final String service;
  final String? platform;
  final String revision;
  final List<Map<String, Object?>> _platforms;

  int get platformCount => _platforms.length;
  int get seedCount =>
      _platforms.fold(0, (sum, row) => sum + (row['seeds'] as int));
  int get addressCount =>
      _platforms.fold(0, (sum, row) => sum + (row['addresses'] as int));

  String approvalIntent({required bool keepAssets}) =>
      jsonEncode([service, platform, revision, keepAssets]);
}

class OmniPoolDevice {
  const OmniPoolDevice(this.id, this.publicKey, this.fingerprint);
  final String id, publicKey, fingerprint;
}

typedef OmniPoolChainInventory = ({
  int available,
  int allocated,
  int threshold,
});

class OmniPoolInventorySummary {
  const OmniPoolInventorySummary(this.chains, this.checkedAt);

  final Map<String, OmniPoolChainInventory> chains;
  final DateTime? checkedAt;

  static OmniPoolInventorySummary fromRows(Object? inventory, Object? time) {
    final chains = <String, OmniPoolChainInventory>{};
    if (inventory is List) {
      for (final row in inventory.whereType<Map>()) {
        final chain = row['chain'];
        final available = row['available'];
        final allocated = row['allocated'];
        final threshold = row['threshold'];
        if (_poolChains.contains(chain) &&
            available is int &&
            available >= 0 &&
            allocated is int &&
            allocated >= 0 &&
            threshold is int &&
            threshold >= 0) {
          chains[chain as String] = (
            available: available,
            allocated: allocated,
            threshold: threshold,
          );
        }
      }
    }
    return OmniPoolInventorySummary(
      chains,
      time is String ? DateTime.tryParse(time) : null,
    );
  }
}

String _digest(List<int> bytes) => hashes.sha256.convert(bytes).toString();

Uint8List _poolRandom(int count) {
  final random = Random.secure();
  return Uint8List.fromList(List.generate(count, (_) => random.nextInt(256)));
}

String _poolID() => bytesToHex(_poolRandom(24));

Uint8List _poolBytes(String value) => Uint8List.fromList(utf8.encode(value));

const _rsaSPKIAlgorithm = <int>[
  0x30,
  0x0d,
  0x06,
  0x09,
  0x2a,
  0x86,
  0x48,
  0x86,
  0xf7,
  0x0d,
  1,
  1,
  1,
  0x05,
  0x00,
];

Uint8List _poolDER(int tag, List<int> value) {
  final length = value.length;
  return Uint8List.fromList([
    tag,
    if (length < 128)
      length
    else if (length < 256) ...[
      0x81,
      length,
    ] else ...[
      0x82,
      length >> 8,
      length & 255,
    ],
    ...value,
  ]);
}

Uint8List _poolSPKI(Uint8List rsa) => _poolDER(0x30, [
  ..._rsaSPKIAlgorithm,
  ..._poolDER(3, [0, ...rsa]),
]);

Uint8List _poolReadDER(int tag, Uint8List bytes, int offset) {
  if (offset + 2 > bytes.length || bytes[offset] != tag) {
    throw const AddressPoolException('connection');
  }
  var size = bytes[offset + 1];
  var start = offset + 2;
  if (size >= 128) {
    final count = size & 127;
    if (count < 1 || count > 2 || start + count > bytes.length) {
      throw const AddressPoolException('connection');
    }
    size = 0;
    for (var i = 0; i < count; i++) {
      size = (size << 8) + bytes[start++];
    }
  }
  if (start + size != bytes.length) {
    throw const AddressPoolException('connection');
  }
  return Uint8List.sublistView(bytes, start);
}

Uint8List _poolUnwrapKey(Uint8List data) {
  final contents = _poolReadDER(0x30, data, 0);
  if (contents.length < _rsaSPKIAlgorithm.length ||
      !listEquals(
        contents.sublist(0, _rsaSPKIAlgorithm.length),
        _rsaSPKIAlgorithm,
      )) {
    throw const AddressPoolException('connection');
  }
  final bits = _poolReadDER(0x03, contents, _rsaSPKIAlgorithm.length);
  if (bits.length < 385 ||
      bits.first != 0 ||
      !listEquals(bits.sublist(bits.length - 5), [2, 3, 1, 0, 1])) {
    throw const AddressPoolException('connection');
  }
  return Uint8List.sublistView(bits, 1);
}

Uint8List _poolPem(String text) {
  final match = RegExp(
    r'^-----BEGIN PUBLIC KEY-----\s+([A-Za-z0-9+/=\s]+?)\s+-----END PUBLIC KEY-----$',
  ).firstMatch(text);
  if (text.length > 8192 || match == null) {
    throw const AddressPoolException('connection');
  }
  return base64.decode(match[1]!.replaceAll(RegExp(r'\s'), ''));
}

class OmniPoolClient {
  OmniPoolClient(
    this.connection, {
    required this.deviceKey,
    required this.sign,
    required this.verify,
    http.Client? client,
    DateTime Function()? clock,
    String Function()? requestId,
    this.onRequestLog,
  }) : _client = client ?? http.Client(),
       _clock = clock ?? DateTime.now,
       _requestId = requestId ?? _poolID;

  final OmniPoolConnection connection;
  final String deviceKey;
  final Future<Uint8List> Function(Uint8List) sign;
  final Future<bool> Function(Uint8List, Uint8List, Uint8List) verify;
  final http.Client _client;
  final DateTime Function() _clock;
  final String Function() _requestId;
  final Future<void> Function(Map<String, Object?>)? onRequestLog;

  void close() => _client.close();

  Future<Map<String, Object?>> read(
    String route, {
    Map<String, String>? query,
  }) => _read('/internal/v2/vault/$route', query: query);

  Future<Map<String, Object?>> _read(
    String path, {
    Map<String, String>? query,
  }) async {
    try {
      return await _send('GET', path, query: query);
    } on AddressPoolException catch (error) {
      if (!error.canRetryRead) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return _send('GET', path, query: query);
    }
  }

  Future<Map<String, Object?>> request(
    String method,
    String route, {
    Map<String, String>? query,
    Map<String, Object?>? payload,
  }) => _send(
    method,
    '/internal/v2/vault/$route',
    query: query,
    payload: payload,
  );

  Future<void> monitorPresence(String platform) async {
    final response = await request(
      'POST',
      'health',
      query: {'platform': platform},
      payload: const {'state': 'monitoring', 'error_code': ''},
    );
    _validateHealthHeartbeat(response, 'monitoring', monitoringOnly: true);
  }

  Future<Map<String, Object?>> _send(
    String method,
    String endpoint, {
    Map<String, String>? query,
    Map<String, Object?>? payload,
  }) async {
    final uri = connection.origin.replace(
      path: endpoint,
      queryParameters: query,
    );
    final body = _poolBytes(payload == null ? '' : jsonEncode(payload));
    final timeout = method == 'POST' && endpoint == '/internal/v2/vault/batches'
        ? _poolUploadTimeout
        : _poolReadTimeout;
    final time = (_clock().millisecondsSinceEpoch ~/ 1000).toString();
    final id = _requestId();
    final path = uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
    String message(List<int> data) => [
      'omnivault-vault-request',
      '1',
      connection.device,
      deviceKey,
      method,
      path,
      _digest(data),
      time,
      id,
    ].join('\n');
    final requestInfo = {
      'method': method,
      'endpoint': uri.path,
      'device_id': connection.device,
      'request_id': id,
      'request_bytes': body.length,
      'timeout_ms': timeout.inMilliseconds,
      if (_poolChains.contains(query?['chain'])) 'chain': query!['chain'],
    };
    await onRequestLog?.call({'type': 'request', ...requestInfo});
    final elapsed = Stopwatch()..start();
    final abort = Completer<void>();
    int? status;
    int? responseBytes;
    String? errorCode;
    AddressPoolException failure(String code, {bool timedOut = false}) {
      errorCode = timedOut ? 'timeout' : code;
      return AddressPoolException(
        code,
        httpStatus: status,
        requestId: id,
        timedOut: timedOut,
      );
    }

    try {
      final signature = base64.encode(await sign(_poolBytes(message(body))));
      final request =
          http.AbortableRequest(method, uri, abortTrigger: abort.future)
            ..followRedirects = false
            ..bodyBytes = body
            ..headers.addAll({
              if (method == 'POST') 'Content-Type': 'application/json',
              'X-Vault-Version': '1',
              'X-Vault-Device': connection.device,
              'X-Vault-Key': deviceKey,
              'X-Vault-Time': time,
              'X-Vault-Request': id,
              'X-Vault-Signature': signature,
            });
      final (response, received) = await (() async {
        final response = await _client.send(request);
        status = response.statusCode;
        final raw = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          if (raw.length + chunk.length > _poolWireLimit) {
            throw failure('response');
          }
          raw.add(chunk);
        }
        return (response, raw.takeBytes());
      })().timeout(timeout);
      responseBytes = received.length;
      final proof = response.headers.entries
          .where((header) => header.key.toLowerCase() == 'x-vault-signature')
          .map((header) => header.value)
          .firstOrNull;
      if (proof == null || proof.isEmpty) {
        // Intermediaries and pre-authentication errors can return unsigned
        // statuses. Do not read their bodies or use them to change permissions.
        throw failure(switch (response.statusCode) {
          401 => 'device_auth',
          404 => 'endpoint',
          >= 300 && < 400 => 'redirect',
          500 || 502 || 503 || 504 => 'service_unavailable',
          _ => 'signature',
        });
      }
      final responseMessage = _poolBytes(
        [
          'omnivault-vault-response',
          '1',
          id,
          _digest(_poolBytes('${message(const [])}$signature')),
          response.statusCode.toString(),
          _digest(received),
        ].join('\n'),
      );
      final Uint8List decodedProof;
      try {
        decodedProof = base64.decode(proof);
      } on FormatException {
        throw failure('signature');
      }
      if (!await verify(
        _poolUnwrapKey(_poolPem(connection.publicKey)),
        responseMessage,
        decodedProof,
      )) {
        throw failure('signature');
      }
      final data = jsonDecode(utf8.decode(received));
      if (data is! Map<String, Object?>) {
        throw failure('response');
      }
      if (response.statusCode == 404 && data['error'] == 'BATCH_NOT_FOUND') {
        throw failure(
          endpoint == _deviceRetryPath ? 'deposit_missing' : 'batch_missing',
        );
      }
      if (response.statusCode == 403) {
        throw failure('access');
      }
      if (response.statusCode != 200) {
        throw failure(_omniSignedError(response.statusCode, data['error']));
      }
      return data;
    } on FormatException {
      throw failure('response');
    } on TimeoutException {
      abort.complete();
      throw failure('network', timedOut: true);
    } on IOException {
      throw failure('network');
    } on http.ClientException {
      throw failure('network');
    } on AddressPoolException catch (error) {
      errorCode ??= error.timedOut ? 'timeout' : error.code;
      rethrow;
    } catch (_) {
      errorCode = 'unknown';
      rethrow;
    } finally {
      await onRequestLog?.call({
        'type': 'response',
        ...requestInfo,
        'elapsed_ms': elapsed.elapsedMilliseconds,
        'http_status': ?status,
        'response_bytes': ?responseBytes,
        'error_code': ?errorCode,
      });
    }
  }
}

String _omniSignedError(int status, Object? error) {
  if (status == 409) {
    return switch (error) {
      'IDEMPOTENCY_KEY_CONFLICT' => 'callback_conflict',
      'REFILL_LEASE_EXPIRED' => 'refill_expired',
      'REFILL_NO_LONGER_NEEDED' => 'refill_changed',
      'replayed request or unavailable replay store' => 'replay',
      _ => 'rejected',
    };
  }
  if (status == 404 && error == 'not found') return 'endpoint';
  if (status == 503) return 'service_unavailable';
  if (status != 400) return 'rejected';
  return switch (error) {
    'batch id conflict' => 'batch_conflict',
    'address already reserved' => 'address_reserved',
    'address already issued' => 'address_issued',
    'address already in inventory' => 'address_in_inventory',
    'REFILL_JOB_NOT_FOUND' => 'refill_missing',
    'REFILL_BATCH_MISMATCH' => 'refill_mismatch',
    'invalid batch size or id' ||
    'batch must contain one chain' ||
    'duplicate batch address' ||
    'wallet_id required' => 'invalid_batch',
    _ => 'rejected',
  };
}

String omniPoolAddressPath(String chain, int index) {
  if (!_poolChains.contains(chain) || index < 0 || index >= 0x80000000) {
    throw const AddressPoolException('range');
  }
  return "m/44'/${chain == 'bsc' ? 60 : 195}'/2'/0/$index";
}

List<String> deriveOmniPoolAddresses(
  String mnemonic,
  String chain,
  int first,
  int count,
) {
  if (count < 1 || count > 1000 || !bip39.validateMnemonic(mnemonic)) {
    throw const AddressPoolException('input');
  }
  final path = omniPoolAddressPath(chain, first);
  omniPoolAddressPath(chain, first + count - 1);
  final seed = bip39.mnemonicToSeed(mnemonic);
  try {
    final node = BIP32
        .fromSeed(seed)
        .derivePath(path.substring(0, path.lastIndexOf('/')));
    return List.generate(count, (i) {
      final key = node.derive(first + i).privateKey!;
      try {
        final address = EthPrivateKey(key).address;
        return chain == 'bsc'
            ? address.hex
            : base58.encode(
                Uint8List.fromList([0x41, ...address.addressBytes]),
              );
      } finally {
        key.fillRange(0, key.length, 0);
      }
    });
  } finally {
    seed.fillRange(0, seed.length, 0);
  }
}

Map<String, Object?> _poolSeed(String mnemonic) {
  final normalized = WalletVault._normalizeMnemonic(mnemonic);
  if (!bip39.validateMnemonic(normalized)) {
    throw const AddressPoolException('input');
  }
  return {
    'id': _poolID(),
    'mnemonic': normalized,
    'identity': _digest(_poolBytes(normalized)),
    'bsc_next': 0,
    'tron_next': 0,
  };
}

List<Map<String, Object?>> _poolRows(Object? value) =>
    (value as List).map((row) => (row as Map).cast<String, Object?>()).toList();

Map<String, Object?> _poolObject(Object? value) =>
    (value as Map).cast<String, Object?>();

String _poolCanonical(String chain, Object? address) {
  if (address is! String) throw const AddressPoolException('response');
  if (chain == 'bsc' && RegExp(r'^0x[0-9a-f]{40}$').hasMatch(address)) {
    return address;
  }
  if (chain == 'tron') {
    final bytes = base58.decode(address);
    if (bytes.length == 21 &&
        bytes.first == 65 &&
        base58.encode(bytes) == address) {
      return address;
    }
  }
  throw const AddressPoolException('response');
}

class _OmniPoolLog {
  _OmniPoolLog(this.pool, this.scope);

  final OmniAddressPools pool;
  final Map<String, Object?> scope;
  final elapsed = Stopwatch()..start();
  int? id;

  Future<void> start(String operation, String? batchId) async {
    try {
      id = await pool._db<int>('logStart', {
        ...scope,
        'operation': operation,
        'batch_id': batchId,
        'started_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {
      // A log write failure must not prevent a wallet operation.
    }
  }

  Future<void> event(Map<String, Object?> fields) => _write('logEvent', {
    'payload': jsonEncode({
      'at': DateTime.now().toUtc().toIso8601String(),
      ...fields,
    }),
  });

  Future<void> finish(String? errorCode) => _write('logFinish', {
    'outcome': errorCode == null ? 'succeeded' : 'failed',
    'elapsed_ms': elapsed.elapsedMilliseconds,
    'error_code': errorCode,
  });

  Future<void> _write(String method, Map<String, Object?> fields) async {
    if (id == null) return;
    try {
      await pool._db<void>(method, {...scope, 'id': id, ...fields});
    } catch (_) {
      // Preserve the upload or sync result even if the log could not be saved.
    }
  }
}

class OmniAddressPools extends ChangeNotifier {
  OmniAddressPools(
    this._vault, {
    http.Client Function()? clientFactory,
    http.Client Function()? backupClientFactory,
  }) : _clientFactory = clientFactory,
       _backupClientFactory = backupClientFactory;
  final WalletVault _vault;
  WalletProtection? get walletProtection => _vault.protection;
  WalletVault get backgroundVault => _vault;
  OmniBackground get nativeBackground => _vault.background;
  final http.Client Function()? _clientFactory;
  final http.Client Function()? _backupClientFactory;
  late final s3Backups = OmniPoolS3Backups._(this, _backupClientFactory);
  final _refreshes = <String, Future<OmniPoolProject>>{};

  bool isCheckingProject(String id) => _refreshes.containsKey(id);

  Map<String, Object?> _scope(OmniPoolConnection connection, String platform) =>
      {'service': connection.service, 'platform': platform};

  Future<T?> _db<T>(String name, [Map<String, Object?>? args]) {
    if (!_vault.supportsOmniManagement) {
      throw const AddressPoolException('access');
    }
    return _vault._omniCall<T>('pool.$name', args);
  }

  Future<void> _withSyncLog(
    OmniPoolConnection c,
    String platform,
    String operation,
    Future<void> Function(_OmniPoolLog) run, {
    String? batchId,
    bool serialized = true,
  }) {
    Future<void> record() async {
      final log = _OmniPoolLog(this, _scope(c, platform));
      await log.start(operation, batchId);
      String? errorCode;
      try {
        await run(log);
      } on AddressPoolException catch (error) {
        errorCode = error.timedOut ? 'timeout' : error.code;
        rethrow;
      } catch (_) {
        errorCode = 'unknown';
        rethrow;
      } finally {
        await log.finish(errorCode);
      }
    }

    return serialized ? _vault._serialize(record) : record();
  }

  Future<List<Map<String, Object?>>> syncLogRuns(
    OmniPoolConnection c,
    String platform, {
    int before = 0x7fffffffffffffff,
  }) async => _poolRows(
    await _db<List<Object?>>('logRuns', {
      ..._scope(c, platform),
      'before': before,
    }),
  );

  Future<List<Map<String, Object?>>> syncLogEvents(
    OmniPoolConnection c,
    String platform,
    int id,
  ) async {
    final rows = await _db<List<Object?>>('logEvents', {
      ..._scope(c, platform),
      'id': id,
    });
    return [
      for (final row in rows ?? const [])
        _poolObject(jsonDecode(row as String)),
    ];
  }

  Future<OmniPoolDevice> device() async {
    final rsa = (await _db<Uint8List>('device'))!;
    final encoded = _poolSPKI(rsa);
    final fingerprint = _digest(encoded);
    final pem = base64
        .encode(encoded)
        .replaceAllMapped(RegExp('.{64}'), (m) => '${m[0]}\n')
        .trimRight();
    return OmniPoolDevice(
      fingerprint.substring(0, 32),
      '-----BEGIN PUBLIC KEY-----\n$pem\n-----END PUBLIC KEY-----',
      fingerprint,
    );
  }

  Future<List<OmniPoolProject>> projects() => _vault._serialize(() async {
    final projects = await _loadProjects();
    await s3Backups._adoptLegacy(projects);
    for (final project in projects) {
      await maintenance._adoptEnabledPlatform(project);
    }
    return projects;
  });

  Future<List<OmniPoolProject>> _loadProjects() async {
    final saved = await _vault._omniStore.read(_poolProjectsKey);
    if (saved != null) {
      final data = _poolObject(jsonDecode(saved));
      if (data['version'] != 1) throw const AddressPoolException('storage');
      return _poolRows(data['projects']).map(OmniPoolProject.fromJson).toList();
    }
    final raw = await _vault._omniStore.read(_poolServiceKey);
    if (raw == null) return [];
    final connection = OmniPoolConnection.fromJson(
      _poolObject(jsonDecode(raw)),
    );
    final localCodes =
        await _db<List<Object?>>('localPlatforms', {
          'service': connection.service,
        }) ??
        const [];
    final migrated = [
      OmniPoolProject(
        connection: connection,
        name: connection.origin.host,
        platforms: List.unmodifiable(
          localCodes.cast<String>().map((code) => OmniPoolPlatform(code, code)),
        ),
      ),
    ];
    await _saveProjects(migrated);
    return migrated;
  }

  Future<void> _saveProjects(List<OmniPoolProject> projects) =>
      _vault._omniStore.write(
        _poolProjectsKey,
        jsonEncode({'version': 1, 'projects': projects}),
      );

  String _projectName(String name) {
    final value = name.trim();
    if (value.isEmpty ||
        value.length > 64 ||
        value.runes.any((c) => c < 32 || c >= 127 && c <= 159)) {
      throw const AddressPoolException('project_name');
    }
    return value;
  }

  /// A duplicate returns the existing record, including its archived state.
  Future<OmniPoolProject> addProject(
    String name,
    OmniPoolConnection connection,
  ) async {
    final clean = _projectName(name);
    final duplicate = (await projects())
        .where((p) => p.id == connection.service)
        .firstOrNull;
    if (duplicate != null) return duplicate;
    final checked = await _checkProject(
      OmniPoolProject(connection: connection, name: clean),
    );
    if (checked.status == OmniPoolProjectStatus.unavailable) {
      throw AddressPoolException(checked.failure ?? 'network');
    }
    return _vault._serialize(() async {
      final current = await _loadProjects();
      final existing = current.where((p) => p.id == checked.id).firstOrNull;
      if (existing != null) return existing;
      final updated = [...current, checked];
      await _saveProjects(updated);
      await s3Backups._adoptLegacy(updated);
      return checked;
    });
  }

  Future<OmniPoolProject> _updateProject(
    String id,
    OmniPoolProject Function(OmniPoolProject) change,
  ) => _vault._serialize(() async {
    final current = await _loadProjects();
    final index = current.indexWhere((p) => p.id == id);
    if (index < 0) throw const AddressPoolException('storage');
    current[index] = change(current[index]);
    await _saveProjects(current);
    return current[index];
  });

  Future<OmniPoolProject> configureProject(
    String id, {
    String? name,
    bool? archived,
  }) => _updateProject(
    id,
    (current) => current.withSettings(
      name: name == null ? null : _projectName(name),
      archived: archived,
    ),
  );

  Future<OmniPoolProject> refreshProject(OmniPoolProject project) {
    final pending = _refreshes[project.id];
    if (pending != null) return pending;
    final refresh = _checkAndSaveProject(project).whenComplete(() {
      _refreshes.remove(project.id);
      notifyListeners();
    });
    _refreshes[project.id] = refresh;
    // Opening device management can start a check while its route is building.
    scheduleMicrotask(notifyListeners);
    return refresh;
  }

  Future<OmniPoolProject> _checkAndSaveProject(OmniPoolProject project) async {
    final result = await _checkProject(project);
    final grant = _vault._androidOmni == null ? null : _vault._workerGrant;
    final checked = grant == null
        ? result
        : result.withSettings(
            removedPlatforms: {
              ...result.removedPlatforms,
              for (final platform in [
                ...result.platforms,
                ...result.businessPlatforms,
              ])
                if (platform.code != grant.platform) platform.code,
            },
          );
    return _updateProject(project.id, (current) {
      if (checked.status == OmniPoolProjectStatus.unavailable) {
        return OmniPoolProject(
          connection: current.connection,
          name: current.name,
          archived: current.archived,
          platforms: current.platforms,
          removedPlatforms: current.removedPlatforms,
          businessPlatforms: current.businessPlatforms,
          supportsDeviceManagement: current.supportsDeviceManagement,
          status: checked.status,
          checkedAt: checked.checkedAt,
          verifiedAt: current.verifiedAt,
          failure: checked.failure,
        );
      }
      return checked.withSettings(
        name: current.name,
        archived: current.archived,
        removedPlatforms: current.removedPlatforms,
      );
    });
  }

  Future<OmniPoolProject> _checkProject(OmniPoolProject project) async {
    final connection = project.connection;
    var status = OmniPoolProjectStatus.pending;
    var directory = const <OmniPoolPlatform>[];
    var business = const <OmniDeviceGrant>[];
    bool? supportsBusiness;
    String? failure;
    try {
      final discovered = await _deviceDirectory(connection);
      final entries = discovered.grants;
      supportsBusiness = discovered.supported;
      if (entries.map((p) => p.code).toSet().length != entries.length) {
        throw const AddressPoolException('response');
      }
      directory = List.unmodifiable(
        entries
            .where((p) => p.has(OmniDevicePermission.addressPool))
            .map((p) => OmniPoolPlatform(p.code, p.name)),
      );
      business = List.unmodifiable(entries.where((p) => p.business.isNotEmpty));
      if (directory.isNotEmpty || business.isNotEmpty) {
        status = OmniPoolProjectStatus.connected;
      }
    } on AddressPoolException catch (error) {
      failure = error.code;
      if (error.code != 'access') {
        status = OmniPoolProjectStatus.unavailable;
        directory = project.platforms;
        business = project.businessPlatforms;
        supportsBusiness = project.supportsDeviceManagement;
      }
    }
    final now = DateTime.now().toUtc();
    return OmniPoolProject(
      connection: connection,
      name: project.name,
      archived: project.archived,
      platforms: directory,
      businessPlatforms: business,
      supportsDeviceManagement: supportsBusiness,
      status: status,
      checkedAt: now,
      verifiedAt: status == OmniPoolProjectStatus.unavailable
          ? project.verifiedAt
          : now,
      failure: failure,
    );
  }

  Future<OmniPoolClient> _openClient(
    OmniPoolConnection c, {
    _OmniPoolLog? log,
    void Function()? checkActive,
  }) async {
    final rsa = (await _db<Uint8List>('device'))!;
    checkActive?.call();
    return OmniPoolClient(
      c,
      client: _clientFactory?.call(),
      onRequestLog: log?.event,
      deviceKey: _digest(_poolSPKI(rsa)),
      sign: (message) async {
        checkActive?.call();
        return (await _db<Uint8List>('sign', {
          'message': message,
          'public_key': rsa,
        }))!;
      },
      verify: (key, message, signature) async =>
          await _db<bool>('verify', {
            'key': key,
            'message': message,
            'signature': signature,
          }) ==
          true,
    );
  }

  Future<T> _remote<T>(
    OmniPoolConnection c,
    Future<T> Function(OmniPoolClient) run, {
    _OmniPoolLog? log,
  }) async {
    final client = await _openClient(c, log: log);
    try {
      return await run(client);
    } finally {
      client.close();
    }
  }

  Future<List<Map<String, Object?>>> platforms(OmniPoolConnection c) =>
      _remote(c, (client) async {
        final rows = (await client.read('platforms'))['platforms'];
        if (rows is! List || rows.any((row) => row is! Map)) {
          throw const AddressPoolException('response');
        }
        return _poolRows(rows);
      });

  Future<bool> hasSeed(OmniPoolConnection c, String platform) async =>
      await _db<bool>('hasSeed', _scope(c, platform)) == true;

  Future<({int bsc, int tron})?> derivationProgress(
    OmniPoolConnection c,
    String platform,
  ) async {
    final row = await _db<Map<Object?, Object?>>(
      'derivationProgress',
      _scope(c, platform),
    );
    return row == null
        ? null
        : (bsc: row['bsc_next'] as int, tron: row['tron_next'] as int);
  }

  Future<List<OmniPoolSeedSummary>> seedSummaries(
    OmniPoolConnection c,
    String platform,
  ) async {
    final rows = await _db<List<Object?>>('seedSummaries', _scope(c, platform));
    return [
      for (final row in _poolRows(rows ?? const []))
        (
          id: row['id'] as String,
          active: row['active'] == 1,
          bscCount: row['bsc_next'] as int,
          tronCount: row['tron_next'] as int,
        ),
    ];
  }

  Future<String> exportMnemonic(
    OmniPoolConnection c,
    String platform,
    String seedId, {
    required String authenticationReason,
    WalletApproval? authorization,
  }) async {
    final protection = _vault.protection;
    final intent = jsonEncode([c.service, platform, seedId]);
    protection?.consume(authorization, WalletApprovalPurpose.export, intent);
    final mnemonic = await _db<String>('exportMnemonic', {
      ..._scope(c, platform),
      'seed_id': seedId,
      'authentication_reason': authenticationReason,
    });
    protection?.checkSession(authorization);
    if (mnemonic == null || !bip39.validateMnemonic(mnemonic)) {
      throw const AddressPoolException('seed_export');
    }
    return mnemonic;
  }

  String newMnemonic() => bip39.generateMnemonic(strength: 256);

  Future<void> initialize(
    OmniPoolConnection c,
    String platform,
    String mnemonic,
  ) => _vault._serialize(
    () => _db<void>('create', {..._scope(c, platform), ..._poolSeed(mnemonic)}),
  );

  Future<void> generate(
    OmniPoolConnection c,
    String platform,
    String chain,
    int count,
  ) => _vault._serialize(() async {
    if (!_poolChains.contains(chain) || count < 1 || count > 1000) {
      throw const AddressPoolException('range');
    }
    final scope = _scope(c, platform);
    final seed = await _db<Map<Object?, Object?>>('active', scope);
    if (seed == null) throw const AddressPoolException('input');
    final first = seed['${chain}_next'] as int;
    final mnemonic = seed['mnemonic'] as String;
    final addresses = await _derivePoolInBackground(
      mnemonic,
      chain,
      first,
      count,
    );
    final id = _poolID();
    final wallet = seed['id'] as String;
    final payload = {
      'id': id,
      'platform': platform,
      'addresses': [
        for (final address in addresses)
          {'chain': chain, 'address': address, 'wallet_id': wallet},
      ],
    };
    await _db<void>('generate', {
      ...scope,
      'id': id,
      'chain': chain,
      'seed': wallet,
      'first_index': first,
      'count': count,
      'payload': jsonEncode(payload),
    });
  });

  Future<List<Map<String, Object?>>> batches(
    OmniPoolConnection c,
    String platform,
  ) async {
    final rows = _poolRows(
      await _db<List<Object?>>('list', _scope(c, platform)),
    );
    if (!rows.any((row) => _poolRefillJobId.hasMatch(row['id'] as String))) {
      return rows;
    }
    final config = await maintenance._config(c, platform);
    final abandoned = (config['abandoned'] as List? ?? [])
        .cast<String>()
        .toSet();
    return [
      for (final row in rows)
        {
          ...row,
          'automatic_refill': _poolRefillJobId.hasMatch(row['id'] as String),
          'automatic_abandoned': abandoned.contains(row['id']),
        },
    ];
  }

  Future<Map<Object?, Object?>?> _loadBatch(
    OmniPoolConnection c,
    String platform,
    String id,
  ) => _db<Map<Object?, Object?>>('batch', {..._scope(c, platform), 'id': id});

  Future<List<String>> batchAddresses(
    OmniPoolConnection c,
    String platform,
    String id,
  ) async {
    final batch = await _loadBatch(c, platform, id);
    if (batch == null) throw const AddressPoolException('binding');
    final payload = _publicUploadPayload(batch, platform, id);
    return _poolRows(
      payload['addresses'],
    ).map((row) => row['address'] as String).toList();
  }

  Future<void> upload(
    OmniPoolConnection c,
    String platform,
    String id, {
    void Function(OmniPoolUploadStage)? onStage,
  }) => _withSyncLog(c, platform, 'upload', batchId: id, (log) async {
    if (_poolRefillJobId.hasMatch(id)) {
      throw const AddressPoolException('refill_managed');
    }
    Future<void> advance(OmniPoolUploadStage stage) async {
      onStage?.call(stage);
      await log.event({'type': 'stage', 'stage': stage.name});
    }

    await advance(OmniPoolUploadStage.localBatch);
    final scope = _scope(c, platform);
    final batch = await _loadBatch(c, platform, id);
    final auto = maintenance;
    final epoch = auto._epoch;
    final automatic = (await auto.settings(c, platform)).enabled;
    if (batch == null || (!automatic && batch['backed_up'] != 1)) {
      throw const AddressPoolException('backup_required');
    }
    final payload = _publicUploadPayload(batch, platform, id);
    await log.event({
      'type': 'batch',
      'chain': batch['chain'],
      'count': (payload['addresses'] as List).length,
    });
    await advance(OmniPoolUploadStage.remoteCheck);
    await _remote(c, (client) async {
      if (await _hasBatchReceipt(client, platform, id, payload)) return;
      String? target;
      if (automatic) {
        await auto._saveLocalBackup(c, platform, epoch, log: log);
        target = await auto._backupToS3(
          c,
          platform,
          epoch,
          batchId: id,
          log: log,
        );
      }
      await advance(OmniPoolUploadStage.send);
      if (automatic) {
        await s3Backups._assertTarget(c, target);
        auto._check(epoch);
      }
      try {
        final receipt = await client.request(
          'POST',
          'batches',
          payload: payload,
        );
        if (receipt['id'] != id) {
          throw const AddressPoolException('response');
        }
      } on AddressPoolException catch (error, stack) {
        if (!error.uploadReceiptUncertain) rethrow;
        await advance(OmniPoolUploadStage.confirmAfterDisconnect);
        bool confirmed;
        try {
          confirmed = await _hasBatchReceipt(client, platform, id, payload);
        } on AddressPoolException catch (check) {
          if (check.code == 'binding') rethrow;
          Error.throwWithStackTrace(error, stack);
        }
        if (!confirmed) rethrow;
      }
    }, log: log);
    await advance(OmniPoolUploadStage.saveReceipt);
    await _db<void>('markUploaded', {
      ...scope,
      'ids': [
        {'id': id},
      ],
    });
  });

  /// Checks the server without uploading or generating any addresses.
  /// Confirmed receipts are persisted so the queue can resume after a restart.
  Future<OmniPoolUploadCheck> checkPendingUploads(
    OmniPoolConnection c,
    String platform,
  ) => _vault._serialize(() async {
    final pending = (await batches(c, platform))
        .where(
          (row) =>
              row['uploaded'] != 1 &&
              !_poolRefillJobId.hasMatch(row['id'] as String),
        )
        .toList();
    var confirmed = 0;
    var ready = 0;
    var needsBackup = 0;
    if (pending.isNotEmpty) {
      final automatic = (await maintenance.settings(c, platform)).enabled;
      await _withSyncLog(c, platform, 'upload', (log) async {
        await _remote(c, (client) async {
          for (final row in pending) {
            final id = row['id'] as String;
            final batch = await _loadBatch(c, platform, id);
            if (batch == null) throw const AddressPoolException('binding');
            final payload = _publicUploadPayload(batch, platform, id);
            if (await _hasBatchReceipt(client, platform, id, payload)) {
              await _db<void>('markUploaded', {
                ..._scope(c, platform),
                'sync_addresses': true,
                'ids': [
                  {'id': id},
                ],
              });
              confirmed++;
            } else if (automatic || batch['backed_up'] == 1) {
              ready++;
            } else {
              needsBackup++;
            }
          }
        }, log: log);
      }, serialized: false);
    }
    return (confirmed: confirmed, ready: ready, needsBackup: needsBackup);
  });

  Future<bool> _hasBatchReceipt(
    OmniPoolClient client,
    String platform,
    String id,
    Map<String, Object?> payload,
  ) async {
    try {
      final receipt = await client.read(
        'batches',
        query: {'platform': platform, 'id': id},
      );
      if (!_sameBatch(receipt, payload)) {
        throw const AddressPoolException('binding');
      }
      return true;
    } on AddressPoolException catch (error) {
      if (error.code != 'batch_missing') rethrow;
      return false;
    }
  }

  Map<String, Object?> _publicUploadPayload(
    Map<Object?, Object?> batch,
    String platform,
    String id,
  ) {
    const invalid = AddressPoolException('binding');
    final stored = _poolObject(jsonDecode(batch['payload'] as String));
    final chain = batch['chain'];
    final walletId = batch['seed'];
    final addresses = _poolRows(stored['addresses']);
    if (!_poolBatchRecordId.hasMatch(id) ||
        stored['id'] != id ||
        stored['platform'] != platform ||
        chain is! String ||
        !_poolChains.contains(chain) ||
        walletId is! String ||
        !_poolRecordId.hasMatch(walletId) ||
        addresses.isEmpty ||
        addresses.length > 1000) {
      throw invalid;
    }

    // Restored batches can contain extra local fields. Build the wire payload
    // from the public address protocol instead of forwarding the stored JSON.
    return {
      'id': id,
      'platform': platform,
      'addresses': addresses.map((entry) {
        if (entry['chain'] != chain || entry['wallet_id'] != walletId) {
          throw invalid;
        }
        return {
          'chain': chain,
          'address': _poolCanonical(chain, entry['address']),
          'wallet_id': walletId,
        };
      }).toList(),
    };
  }

  bool _sameBatch(Map<String, Object?> a, Map<String, Object?> b) {
    if (a['id'] != b['id'] || a['platform'] != b['platform']) return false;
    final aa = _poolRows(a['addresses']), bb = _poolRows(b['addresses']);
    if (aa.length != bb.length) return false;
    for (var i = 0; i < aa.length; i++) {
      for (final field in ['chain', 'address', 'wallet_id']) {
        if (aa[i][field] != bb[i][field]) return false;
      }
    }
    return true;
  }

  Future<Map<String, Object?>> snapshot(
    OmniPoolConnection c,
    String platform,
  ) async {
    final raw = await _db<String>('snapshot', _scope(c, platform));
    return raw == null ? {} : _poolObject(jsonDecode(raw));
  }

  Future<Map<(String, String), OmniPoolInventorySummary>> inventoryOverview(
    List<OmniPoolProject> projects,
  ) async {
    final scopes = [
      for (final project in projects)
        if (!project.archived)
          for (final platform in project.platforms)
            _scope(project.connection, platform.code),
    ];
    if (scopes.isEmpty) return {};
    final rows = await _db<List<Object?>>('inventoryOverview', {
      'scopes': jsonEncode(scopes),
    });
    return {
      for (final row in _poolRows(rows ?? []))
        if (row['inventory'] case final String inventory)
          (
            row['service'] as String,
            row['platform'] as String,
          ): OmniPoolInventorySummary.fromRows(
            jsonDecode(inventory),
            row['checked_at'],
          ),
    };
  }

  Future<void> refreshInventory(OmniPoolConnection c, String platform) =>
      _withSyncLog(c, platform, 'inventory_overview', (log) async {
        final inventory = await _remote(
          c,
          (client) => _readInventory(client, platform),
          log: log,
        );
        await _db<void>('saveInventory', {
          ..._scope(c, platform),
          'inventory': jsonEncode(inventory),
          'checked_at': DateTime.now().toUtc().toIso8601String(),
        });
        for (final row in inventory) {
          await log.event({'type': 'inventory', ...row});
        }
      }, serialized: false);

  Future<List<Map<String, Object?>>> _readInventory(
    OmniPoolClient client,
    String platform,
  ) async {
    final raw = (await client.read(
      'inventory',
      query: {'platform': platform},
    ))['inventory'];
    final summary = OmniPoolInventorySummary.fromRows(raw, null);
    if (raw is! List || raw.length != 2 || summary.chains.length != 2) {
      throw const AddressPoolException('response');
    }
    return [
      for (final entry in summary.chains.entries)
        {
          'chain': entry.key,
          'available': entry.value.available,
          'allocated': entry.value.allocated,
          'threshold': entry.value.threshold,
        },
    ];
  }

  Future<void> _saveSnapshot(
    OmniPoolConnection c,
    String platform,
    Map<String, Object?> data,
    String checkedAt,
  ) => _db<void>('saveSnapshot', {
    ..._scope(c, platform),
    'payload': jsonEncode(data),
    'inventory': jsonEncode(data['inventory']),
    'checked_at': checkedAt,
  });

  Future<void> sync(OmniPoolConnection c, String platform) =>
      _withSyncLog(c, platform, 'inventory', (log) async {
        await _vault.background._activity(OmniBackgroundPhase.syncingAddresses);
        final previous = await snapshot(c, platform);
        final fresh = await _remote(c, (client) async {
          final query = {'platform': platform};
          final inventory = await _readInventory(client, platform);
          final inventoryCheckedAt = DateTime.now().toUtc().toIso8601String();
          for (final row in inventory) {
            await log.event({
              'type': 'inventory',
              'chain': row['chain'],
              'available': row['available'],
              'allocated': row['allocated'],
              'threshold': row['threshold'],
            });
          }
          final all = <Map<String, Object?>>[];
          final old = {
            for (final item in _poolRows(previous['addresses'] ?? []))
              if (item['state'] == 'allocated')
                '${item['chain']}:${item['address']}': item,
          };
          for (final chain in _poolChains) {
            var after = '';
            var pageNumber = 0;
            do {
              final data = await client.read(
                'addresses',
                query: {
                  ...query,
                  'chain': chain,
                  if (after.isNotEmpty) 'after': after,
                },
              );
              final page = _poolRows(data['addresses']);
              final next = data['next'];
              if (next is! String ||
                  page.length > 500 ||
                  all.length + page.length > 1000000 ||
                  (next.isNotEmpty &&
                      (page.isEmpty || page.last['address'] != next))) {
                throw const AddressPoolException('response');
              }
              var last = after;
              for (final row in page) {
                final address = _poolCanonical(chain, row['address']);
                final state = row['state'];
                if (address.compareTo(last) <= 0 ||
                    row['chain'] != chain ||
                    !['available', 'allocated', 'disabled'].contains(state) ||
                    (state == 'allocated' &&
                        (row['platform'] != platform ||
                            ![
                              'address',
                              'collection_order',
                            ].contains(row['kind']) ||
                            row['owner'] is! String ||
                            (row['owner'] as String).isEmpty))) {
                  throw const AddressPoolException('binding');
                }
                final known = old.remove('$chain:$address');
                if (known != null &&
                    [
                      'state',
                      'platform',
                      'kind',
                      'owner',
                      'wallet_id',
                      'batch_id',
                    ].any((field) => known[field] != row[field])) {
                  throw const AddressPoolException('binding');
                }
                last = address;
                all.add(row);
              }
              await log.event({
                'type': 'page',
                'chain': chain,
                'page': ++pageNumber,
                'count': page.length,
              });
              after = next;
            } while (after.isNotEmpty);
          }
          if (old.isNotEmpty) throw const AddressPoolException('binding');
          return {
            'inventory': inventory,
            'addresses': all,
            'inventory_checked_at': inventoryCheckedAt,
            'synced_at': DateTime.now().toUtc().toIso8601String(),
          };
        }, log: log);
        await _saveSnapshot(
          c,
          platform,
          fresh,
          fresh['inventory_checked_at'] as String,
        );
        await log.event({
          'type': 'snapshot',
          'count': (fresh['addresses'] as List).length,
        });
      });

  Future<OmniRemovalPlan> prepareRemoval(
    OmniPoolProject project, {
    String? platform,
  }) async {
    final data = await _db<Map<Object?, Object?>>('removalPlan', {
      'service': project.id,
      'platform': ?platform,
    });
    return OmniRemovalPlan._(project.id, platform, _poolObject(data));
  }

  Future<Directory?> remove(
    OmniRemovalPlan plan, {
    required bool keepAssets,
    required WalletApproval? approval,
    Directory? backupDirectory,
    String? passphrase,
  }) async {
    final protection = _vault.protection;
    protection?.consume(
      approval,
      WalletApprovalPurpose.configure,
      plan.approvalIntent(keepAssets: keepAssets),
    );
    final resumeMaintenance = maintenance._timer != null;
    final maintenanceWasActive = maintenance._active;
    maintenance.stop();
    try {
      await maintenance._running?.catchError((Object _) {});
      return await _vault._serialize(() async {
        final scope = {'service': plan.service, 'platform': ?plan.platform};
        final current = _poolObject(
          await _db<Map<Object?, Object?>>('removalPlan', scope),
        );
        if (current['revision'] != plan.revision) {
          throw const AddressPoolException('removal_changed');
        }
        Directory? saved;
        final seeded = _poolRows(
          current['platforms'],
        ).where((row) => (row['seeds'] as int) > 0);
        if (keepAssets && seeded.isNotEmpty) {
          if (backupDirectory == null || passphrase == null) {
            throw const AddressPoolException('backup');
          }
          final access = _poolObject(
            await _db<Map<Object?, Object?>>('beginBackupAccess', {
              'directory': backupDirectory.path,
            }),
          );
          try {
            saved = await Directory(
              access['path'] as String,
            ).createTemp('asterkeel-omni-backup-');
            for (final row in seeded) {
              protection?.checkSession(approval);
              final platform = row['code'] as String;
              final fileName = platform.replaceAll(
                RegExp(r'[^A-Za-z0-9_-]'),
                '_',
              );
              final file = File(
                '${saved.path}/${fileName.substring(0, min(48, fileName.length))}'
                '-${_poolID().substring(0, 12)}.akpool',
              );
              final data = _poolObject(
                await _db<Map<Object?, Object?>>('backup', {
                  'service': plan.service,
                  'platform': platform,
                }),
              );
              await _writeVerifiedPoolBackup(
                plan.service,
                platform,
                file,
                passphrase,
                data,
              );
            }
          } on FileSystemException {
            throw const AddressPoolException('backup');
          } finally {
            await _db<void>('endBackupAccess', {'token': access['token']});
          }
        }
        protection?.checkSession(approval);
        await _db<void>('removeScope', {...scope, 'revision': plan.revision});
        return saved;
      });
    } finally {
      if (protection?.unlocked ?? true) {
        if (resumeMaintenance) {
          maintenance.start();
        } else {
          maintenance._active = maintenanceWasActive;
        }
      }
    }
  }

  Future<OmniPoolProject> recoverRemovedPlatform(
    OmniPoolProject project,
    String platform, {
    File? file,
    String? passphrase,
  }) async {
    if (!project.removedPlatforms.contains(platform)) {
      throw const AddressPoolException('removal_changed');
    }
    if (file != null) {
      if (passphrase == null) throw const AddressPoolException('passphrase');
      await restore(project.connection, platform, file, passphrase);
    }
    final updated = await _updateProject(
      project.id,
      (current) => current.withSettings(
        removedPlatforms: {...current.removedPlatforms}..remove(platform),
      ),
    );
    return refreshProject(updated);
  }

  Future<void> backup(
    OmniPoolConnection c,
    String platform,
    File file,
    String passphrase,
  ) => _vault._serialize(() async {
    final scope = _scope(c, platform);
    final data = _poolObject(await _db<Map<Object?, Object?>>('backup', scope));
    final reopened = await _writeVerifiedPoolBackup(
      c.service,
      platform,
      file,
      passphrase,
      data,
    );
    await _db<void>('markBackedUp', {
      ...scope,
      'ids': [
        for (final batch in _poolRows(reopened['batches'])) {'id': batch['id']},
      ],
    });
  });

  Future<bool> exportAndroidBackup(
    OmniPoolConnection c,
    String platform,
    String passphrase,
    Future<bool> Function(Uint8List contents) save,
  ) => _vault._serialize(() async {
    if (_vault._androidOmni == null) {
      throw const AddressPoolException('backup');
    }
    final scope = _scope(c, platform);
    final data = _poolObject(await _db<Map<Object?, Object?>>('backup', scope));
    final dir = Directory((await _db<String>('s3StagingDirectory'))!);
    final temporary = await dir.createTemp('export-');
    final file = File('${temporary.path}/backup.akpool');
    try {
      final reopened = await _writeVerifiedPoolBackup(
        c.service,
        platform,
        file,
        passphrase,
        data,
      );
      if (!await save(await file.readAsBytes())) return false;
      await _db<void>('markBackedUp', {
        ...scope,
        'ids': [
          for (final batch in _poolRows(reopened['batches']))
            {'id': batch['id']},
        ],
      });
      return true;
    } finally {
      await temporary.delete(recursive: true);
    }
  });

  Future<void> restore(
    OmniPoolConnection c,
    String platform,
    File file,
    String passphrase,
  ) => _vault._serialize(() async {
    final data = await _readPoolBackup(file, passphrase, c.service, platform);
    maintenance._cancel();
    await _db<void>('restore', {
      ..._scope(c, platform),
      'seeds': data['seeds'],
      'batches': data['batches'],
      'active': _poolSeed(newMnemonic()),
    });
    await maintenance._afterRestore(c, platform);
  });
}

Future<Map<String, Object?>> _writeVerifiedPoolBackup(
  String service,
  String platform,
  File file,
  String passphrase,
  Map<String, Object?> data,
) async {
  if (_poolRows(data['seeds']).isEmpty) {
    throw const AddressPoolException('input');
  }
  final content = {'service': service, 'platform': platform, ...data};
  final encrypted = await _encryptPoolInBackground(content, passphrase);
  await file.create(exclusive: true);
  try {
    await file.writeAsBytes(encrypted, flush: true);
    final reopened = await _readPoolBackup(file, passphrase, service, platform);
    if (jsonEncode(reopened) != jsonEncode(content)) {
      throw const AddressPoolException('backup');
    }
    return reopened;
  } catch (_) {
    try {
      await file.delete();
    } on FileSystemException {
      // A failed export must never make the removal proceed.
    }
    rethrow;
  }
}

Future<List<String>> _derivePoolInBackground(
  String mnemonic,
  String chain,
  int first,
  int count,
) => Isolate.run(() => deriveOmniPoolAddresses(mnemonic, chain, first, count));

Future<Uint8List> _encryptPoolInBackground(
  Map<String, Object?> data,
  String passphrase,
) => Isolate.run(() => _poolEncrypt(data, passphrase));

Uint8List _poolCipher(
  bool encrypt,
  Uint8List input,
  String passphrase,
  Uint8List salt,
  Uint8List nonce,
) {
  if (passphrase.runes.length < 12) {
    throw const AddressPoolException('passphrase');
  }
  final password = _poolBytes(passphrase);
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
  final key = Uint8List(32);
  try {
    argon.deriveKey(password, 0, key, 0);
    return (GCMBlockCipher(AESEngine())..init(
          encrypt,
          AEADParameters(
            KeyParameter(key),
            128,
            nonce,
            _poolBytes(_poolBackupHeader),
          ),
        ))
        .process(input);
  } finally {
    key.fillRange(0, key.length, 0);
    password.fillRange(0, password.length, 0);
  }
}

Uint8List _poolEncrypt(Map<String, Object?> data, String passphrase) {
  final raw = _poolBytes(jsonEncode(data));
  if (raw.length > _poolBackupLimit - 64) {
    throw const AddressPoolException('backup');
  }
  final salt = _poolRandom(16);
  final nonce = _poolRandom(12);
  try {
    return Uint8List.fromList([
      ..._poolBytes(_poolBackupHeader),
      ...salt,
      ...nonce,
      ..._poolCipher(true, raw, passphrase, salt, nonce),
    ]);
  } finally {
    raw.fillRange(0, raw.length, 0);
  }
}

Future<Map<String, Object?>> _readPoolBackup(
  File file,
  String password,
  String service,
  String platform,
) async {
  final raw = BytesBuilder(copy: false);
  await for (final data in file.openRead()) {
    if (raw.length + data.length > _poolBackupLimit) {
      throw const AddressPoolException('backup');
    }
    raw.add(data);
  }
  final bytes = raw.takeBytes();
  return _readPoolBackupBytes(bytes, password, service, platform);
}

Future<Map<String, Object?>> _readPoolBackupBytes(
  Uint8List bytes,
  String password,
  String service,
  String platform,
) {
  return Isolate.run(() {
    try {
      final offset = _poolBackupHeader.length;
      if (bytes.length > _poolBackupLimit ||
          bytes.length < offset + 44 ||
          utf8.decode(bytes.sublist(0, offset)) != _poolBackupHeader) {
        throw const AddressPoolException('backup');
      }
      final plain = _poolCipher(
        false,
        Uint8List.sublistView(bytes, offset + 28),
        password,
        Uint8List.sublistView(bytes, offset, offset + 16),
        Uint8List.sublistView(bytes, offset + 16, offset + 28),
      );
      try {
        final decoded = _poolObject(jsonDecode(utf8.decode(plain)));
        _verifyPoolBackup(decoded, service, platform);
        return decoded;
      } finally {
        plain.fillRange(0, plain.length, 0);
      }
    } catch (_) {
      throw const AddressPoolException('backup');
    }
  });
}

void _verifyPoolBackup(
  Map<String, Object?> data,
  String service,
  String platform,
) {
  const invalid = AddressPoolException('backup');
  if (data['service'] != service || data['platform'] != platform) throw invalid;
  final seeds = <String, Map<String, Object?>>{};
  final indices = <(String, String), int>{};
  final identities = <String>{};
  for (final seed in _poolRows(data['seeds'])) {
    final mnemonic = seed['mnemonic'] as String;
    final id = seed['id'] as String;
    final identity = _digest(_poolBytes(mnemonic));
    if (!_poolRecordId.hasMatch(id) ||
        seeds.containsKey(id) ||
        !bip39.validateMnemonic(mnemonic) ||
        seed['identity'] != identity ||
        !identities.add(identity)) {
      throw invalid;
    }
    seeds[id] = seed;
    for (final chain in _poolChains) {
      indices[(id, chain)] = 0;
    }
  }
  if (seeds.isEmpty) throw invalid;
  final batches = _poolRows(data['batches']);
  final ids = <String>{};
  for (final batch in batches) {
    final chain = batch['chain'] as String;
    final seed = batch['seed'] as String;
    final first = batch['first_index'];
    final id = batch['id'] as String;
    final key = (seed, chain);
    if (!_poolBatchRecordId.hasMatch(id) ||
        !ids.add(id) ||
        !indices.containsKey(key) ||
        first is! int ||
        first != indices[key]) {
      throw invalid;
    }
    final payload = _poolObject(jsonDecode(batch['payload'] as String));
    final addresses = _poolRows(payload['addresses']);
    if (payload['id'] != id || payload['platform'] != platform) throw invalid;
    final derived = deriveOmniPoolAddresses(
      seeds[seed]!['mnemonic'] as String,
      chain,
      first,
      addresses.length,
    );
    for (var i = 0; i < derived.length; i++) {
      final addr = addresses[i];
      if (addr['chain'] != chain ||
          addr['address'] != derived[i] ||
          addr['wallet_id'] != seed) {
        throw invalid;
      }
    }
    indices[key] = first + addresses.length;
  }
  for (final entry in indices.entries) {
    final (seed, chain) = entry.key;
    if (seeds[seed]!['${chain}_next'] != entry.value) throw invalid;
  }
}
