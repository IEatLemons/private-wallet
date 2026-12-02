part of 'wallet_core.dart';

const _devicePath = '/internal/v1/device/';
const _deviceRetryPath = '${_devicePath}callback-retries';

enum OmniDevicePermission {
  addressPool('address_pool'),
  platform('platform.read'),
  deposits('deposits.read'),
  callbacks('callbacks.read'),
  retry('callbacks.retry');

  const OmniDevicePermission(this.wire);
  final String wire;
}

class OmniDeviceGrant extends OmniPoolPlatform {
  const OmniDeviceGrant(super.code, super.name, this.permissions);
  final Set<OmniDevicePermission> permissions;
  bool has(OmniDevicePermission permission) => permissions.contains(permission);
  Iterable<OmniDevicePermission> get business =>
      permissions.where((p) => p != OmniDevicePermission.addressPool);

  factory OmniDeviceGrant.fromJson(Map<String, Object?> row) {
    final p = OmniPoolPlatform.fromJson(row);
    final raw = row['permissions'];
    if (raw is! List || raw.any((v) => v is! String)) {
      throw const AddressPoolException('response');
    }
    return OmniDeviceGrant(
      p.code,
      p.name,
      Set.unmodifiable(
        OmniDevicePermission.values.where(
          (permission) => raw.contains(permission.wire),
        ),
      ),
    );
  }

  @override
  Map<String, Object> toJson() => {
    ...super.toJson(),
    'permissions': permissions.map((p) => p.wire).toList(),
  };
}

typedef OmniDevicePlatformInfo = ({
  bool enabled,
  bool paused,
  String addressMode,
});
typedef OmniDevicePage = ({List<Map<String, Object?>> rows, int total});
const omniDevicePageSize = 20;

enum OmniCallbackState { pending, unknown, success, failed }

class OmniCallbackAttempt {
  const OmniCallbackAttempt(
    this.platform,
    this.txHash,
    this.key,
    this.state,
    this.httpStatus,
  );
  final String platform, txHash, key;
  final OmniCallbackState state;
  final int? httpStatus;
  bool get finished =>
      state == OmniCallbackState.success || state == OmniCallbackState.failed;

  Map<String, Object?> toJson() => {
    'platform': platform,
    'tx_hash': txHash,
    'idempotency_key': key,
    'state': state.name,
    'http_status': httpStatus,
  };
}

List<Map<String, Object?>> _deviceRows(Map<String, Object?> data, String key) {
  final rows = data[key];
  if (rows is! List || rows.any((row) => row is! Map<String, Object?>)) {
    throw const AddressPoolException('response');
  }
  return rows.cast<Map<String, Object?>>();
}

extension OmniDeviceManagement on OmniAddressPools {
  Future<({List<OmniDeviceGrant> grants, bool supported})> _deviceDirectory(
    OmniPoolConnection c,
  ) => _remote(c, (client) async {
    try {
      final data = await client._read('${_devicePath}capabilities');
      return (
        grants: _deviceRows(
          data,
          'platforms',
        ).map(OmniDeviceGrant.fromJson).toList(),
        supported: true,
      );
    } on AddressPoolException catch (error) {
      if (error.code != 'endpoint') rethrow;
      // Legacy servers have only the independently signed address-pool directory.
      final data = await client.read('platforms');
      final legacy = _deviceRows(data, 'platforms').map((row) {
        final p = OmniPoolPlatform.fromJson(row);
        return OmniDeviceGrant(p.code, p.name, const {
          OmniDevicePermission.addressPool,
        });
      }).toList();
      return (grants: legacy, supported: false);
    }
  });

  Future<OmniDevicePlatformInfo> devicePlatformInfo(
    OmniPoolConnection c,
    OmniDeviceGrant grant,
  ) async {
    if (!grant.has(OmniDevicePermission.platform)) {
      throw const AddressPoolException('access');
    }
    final data = await _remote(
      c,
      (client) => client._read('${_devicePath}platforms'),
    );
    final rows = _deviceRows(
      data,
      'platforms',
    ).where((row) => row['code'] == grant.code);
    if (rows.isEmpty) throw const AddressPoolException('access');
    if (rows.length != 1) throw const AddressPoolException('response');
    if (rows.single case {
      'enabled': bool enabled,
      'business_paused': bool paused,
      'address_mode': String mode,
    }) {
      return (enabled: enabled, paused: paused, addressMode: mode);
    }
    throw const AddressPoolException('response');
  }

  Future<OmniDevicePage> deviceRecords(
    OmniPoolConnection c,
    OmniDeviceGrant grant,
    OmniDevicePermission permission, {
    int page = 1,
    String txHash = '',
    String chain = '',
    String address = '',
    String status = '',
  }) async {
    final deposits = permission == OmniDevicePermission.deposits;
    if ((!deposits && permission != OmniDevicePermission.callbacks) ||
        !grant.has(permission)) {
      throw const AddressPoolException('access');
    }
    if (page < 1 ||
        !{'', 'detected', 'confirming', 'success'}.contains(status) ||
        !{'', ..._poolChains}.contains(chain) ||
        txHash.length > 255 ||
        address.length > 255 ||
        (!deposits &&
            (chain.isNotEmpty || address.isNotEmpty || status.isNotEmpty))) {
      throw const AddressPoolException('input');
    }
    final route = deposits ? 'deposits' : 'callback-logs';
    final data = await _remote(
      c,
      (client) => client._read(
        '$_devicePath$route',
        query: {
          'platform': grant.code,
          'page': '$page',
          'limit': '$omniDevicePageSize',
          if (txHash.trim().isNotEmpty) 'tx_hash': txHash.trim(),
          if (chain.isNotEmpty) 'chain': chain,
          if (address.trim().isNotEmpty) 'address': address.trim(),
          if (status.isNotEmpty) 'status': status,
        },
      ),
    );
    final rows = _deviceRows(data, 'list'), total = data['total'];
    if (data['page'] != page ||
        data['limit'] != omniDevicePageSize ||
        total is! int ||
        total < 0 ||
        rows.length > omniDevicePageSize) {
      throw const AddressPoolException('response');
    }
    final textFields = deposits
        ? const [
            'tx_hash',
            'chain',
            'address',
            'amount',
            'status',
            'callback_status',
            'created_at',
          ]
        : const [
            'event_type',
            'ref_type',
            'ref_id',
            'push_status',
            'created_at',
          ];
    final numeric = deposits ? 'confirmations' : 'http_status';
    return (
      total: total,
      rows: [
        for (final row in rows)
          if (row['platform'] == grant.code &&
              textFields.every((k) => row[k] is String) &&
              row[numeric] is int)
            {
              for (final key in [...textFields, numeric]) key: row[key],
            }
          else
            throw const AddressPoolException('response'),
      ],
    );
  }

  String _callbackRecord(OmniPoolConnection c, String platform, String txHash) {
    final scope = _digest(
      _poolBytes(jsonEncode([c.service, c.device, platform, txHash])),
    );
    return 'stone_wallet.v1.omni_callback.$scope';
  }

  Future<OmniCallbackAttempt?> callbackAttempt(
    OmniPoolConnection c,
    String platform,
    String txHash,
  ) async {
    final raw = await _vault._omniStore.read(
      _callbackRecord(c, platform, txHash),
    );
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data case {
      'platform': String p,
      'tx_hash': String tx,
      'idempotency_key': String key,
      'state': String state,
      'http_status': int? status,
    } when p == platform && tx == txHash && _poolRecordId.hasMatch(key)) {
      final parsed = OmniCallbackState.values
          .where((v) => v.name == state)
          .firstOrNull;
      if (parsed != null) {
        return OmniCallbackAttempt(p, tx, key, parsed, status);
      }
    }
    throw const AddressPoolException('storage');
  }

  /// A new key is issued only for an explicitly confirmed repeat of a known failure.
  Future<OmniCallbackAttempt> retryDeviceCallback(
    OmniPoolConnection c,
    OmniDeviceGrant grant,
    String txHash, {
    String? repeatFailedKey,
  }) async {
    if (!grant.has(OmniDevicePermission.retry)) {
      throw const AddressPoolException('access');
    }
    final tx = txHash.trim();
    if (tx.isEmpty || tx.length > 255 || tx.contains(RegExp(r'\s'))) {
      throw const AddressPoolException('input');
    }
    final record = _callbackRecord(c, grant.code, tx);
    final attempt = await _vault._serialize(() async {
      final previous = await callbackAttempt(c, grant.code, tx);
      if (previous != null &&
          !(previous.state == OmniCallbackState.failed &&
              previous.key == repeatFailedKey)) {
        return previous;
      }
      final pending = OmniCallbackAttempt(
        grant.code,
        tx,
        _poolID(),
        OmniCallbackState.pending,
        null,
      );
      await _vault._omniStore.write(record, jsonEncode(pending));
      return pending;
    });
    if (attempt.finished) return attempt;
    final data = await _remote(
      c,
      (client) => client._send(
        'POST',
        _deviceRetryPath,
        payload: {
          'platform': grant.code,
          'tx_hash': tx,
          'idempotency_key': attempt.key,
        },
      ),
    );
    final state = switch (data['state']) {
      'unknown' => OmniCallbackState.unknown,
      'success' => OmniCallbackState.success,
      'failed' => OmniCallbackState.failed,
      _ => throw const AddressPoolException('response'),
    };
    final httpStatus = data['http_status'];
    if (data['idempotency_key'] != attempt.key ||
        (httpStatus != null && httpStatus is! int) ||
        (state != OmniCallbackState.unknown &&
            (httpStatus is! int || httpStatus < 100 || httpStatus > 599))) {
      throw const AddressPoolException('response');
    }
    final result = OmniCallbackAttempt(
      grant.code,
      tx,
      attempt.key,
      state,
      httpStatus as int?,
    );
    return _vault._serialize(() async {
      final current = await callbackAttempt(c, grant.code, tx);
      if (current == null) throw const AddressPoolException('storage');
      if (current.key != attempt.key || current.finished) return current;
      await _vault._omniStore.write(record, jsonEncode(result));
      return result;
    });
  }
}
