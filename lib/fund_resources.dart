part of 'wallet_core.dart';

class ResourceQuote {
  ResourceQuote({
    required this.provider,
    required this.id,
    required this.receiver,
    required this.resource,
    required this.units,
    required this.price,
    required this.expiresAt,
    required this.duration,
    this.paymentAddress = '',
    this.paymentMode = 'prepaid',
    this.configDigest = '',
  });
  final String provider,
      id,
      receiver,
      resource,
      paymentAddress,
      paymentMode,
      configDigest;
  final BigInt units, price;
  final int expiresAt, duration;
  Map<String, Object?> toJson() => {
    'provider': provider,
    'id': id,
    'receiver': receiver,
    'resource': resource,
    'units': units.toString(),
    'price': price.toString(),
    'expiresAt': expiresAt,
    'duration': duration,
    'paymentAddress': paymentAddress,
    'paymentMode': paymentMode,
    'configDigest': configDigest,
  };
  factory ResourceQuote.fromJson(Map<String, Object?> j) => ResourceQuote(
    provider: _fs(j['provider']),
    id: _fs(j['id']),
    receiver: _fs(j['receiver']),
    resource: _fs(j['resource']),
    units: _fb(j['units']),
    price: _fb(j['price']),
    expiresAt: j['expiresAt'] as int,
    duration: j['duration'] as int,
    paymentAddress: _fs(j['paymentAddress']),
    paymentMode: _fs(j['paymentMode']),
    configDigest: _fs(j['configDigest']),
  );
}

/// Declarative mappings; no JavaScript, shell, or provider-supplied transaction bytes.
class RentalProviderConfig {
  RentalProviderConfig({
    required this.id,
    required this.name,
    required this.config,
  });
  final String id, name;
  final Map<String, Object?> config;
  bool get enabled => config['enabled'] == true;
  bool get recoverable => config['queryByClientRequestId'] == true;
  bool get canReconcileAutomaticOrder =>
      recoverable &&
      jsonEncode(
        _fm(config['create'])['request'],
      ).contains(r'${clientRequestId}');
  void validate() {
    try {
      _validate();
    } on FundsException {
      rethrow;
    } catch (_) {
      throw const FundsException('invalid_provider');
    }
  }

  void _validate() {
    if (id.isEmpty || name.trim().isEmpty) {
      throw const FundsException('invalid_provider');
    }
    for (final operation in ['quote', 'create', 'query']) {
      final spec = _fm(config[operation]);
      final url = Uri.parse(spec['url'] as String);
      if (url.scheme != 'https' ||
          url.host.isEmpty ||
          url.userInfo.isNotEmpty ||
          url.hasFragment ||
          !['GET', 'POST'].contains(spec['method'])) {
        throw const FundsException('invalid_provider');
      }
      final fields = _fm(spec['fields']);
      final requiredFields = operation == 'quote'
          ? ['id', 'units', 'price', 'expiresAt']
          : operation == 'create'
          ? ['orderId']
          : ['orderId', 'status'];
      if (fields.values.any((p) => p is! String || p.isEmpty) ||
          requiredFields.any((f) => _fs(fields[f]).isEmpty)) {
        throw const FundsException('invalid_provider');
      }
      _fm(spec['request'] ?? {});
    }
    final statuses = _fm(config['statusMap']);
    for (final key in ['ready', 'pending', 'failed']) {
      if (statuses[key] is! List || (statuses[key] as List).isEmpty) {
        throw const FundsException('invalid_provider');
      }
    }
    if (statuses.keys.any((s) => !['ready', 'pending', 'failed'].contains(s))) {
      throw const FundsException('invalid_provider');
    }
    final allStatuses = statuses.values
        .expand((s) => (s as List).map((v) => v.toString()))
        .toList();
    if (allStatuses.toSet().length != allStatuses.length) {
      throw const FundsException('invalid_provider');
    }
    _fm(config['headers'] ?? {});
    if (recoverable &&
        !jsonEncode(
          _fm(config['query'])['request'],
        ).contains(r'${clientRequestId}')) {
      throw const FundsException('invalid_provider');
    }
    if ((config['resources'] as List).isEmpty) {
      throw const FundsException('invalid_provider');
    }
    if (!['prepaid', 'onchain'].contains(config['paymentMode']) ||
        (config['resources'] as List).any(
          (v) => !['ENERGY', 'BANDWIDTH'].contains(v),
        )) {
      throw const FundsException('invalid_provider');
    }
    if (config['paymentMode'] == 'onchain' &&
        (config['paymentAddresses'] as List? ?? []).isEmpty) {
      throw const FundsException('invalid_provider');
    }
    for (final a in config['paymentAddresses'] as List? ?? []) {
      decodeTronAddress(a as String);
    }
    if (jsonEncode(config).contains(r'${apiKey}') &&
        jsonEncode([
          config['quote'],
          config['create'],
          config['query'],
        ]).contains(r'${apiKey}')) {
      throw const FundsException('key_header_only');
    }
  }

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'config': config};
  factory RentalProviderConfig.fromJson(Map<String, Object?> j) =>
      RentalProviderConfig(
        id: _fs(j['id']),
        name: _fs(j['name']),
        config: _fm(j['config']),
      );
}

abstract class ResourceProvider {
  Future<ResourceQuote> quote(
    String receiver,
    String resource,
    BigInt units,
    int duration,
  );
  Future<Map<String, Object?>> create(
    ResourceQuote quote,
    String clientRequestId,
  );
  Future<Map<String, Object?>> query(
    ResourceQuote quote,
    String clientRequestId,
    String orderId,
  );
}

class HttpResourceProvider implements ResourceProvider {
  HttpResourceProvider(
    this.definition, {
    required this.apiKey,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _owns = client == null;
  final RentalProviderConfig definition;
  final String apiKey;
  final http.Client _client;
  final bool _owns;
  void close() {
    if (_owns) _client.close();
  }

  static Object? readPath(Object? object, String path) {
    if (path.isEmpty) return null;
    for (final part in path.split('.')) {
      if (object is Map) {
        object = object[part];
      } else if (object is List &&
          int.tryParse(part) != null &&
          int.parse(part) < object.length) {
        object = object[int.parse(part)];
      } else {
        return null;
      }
    }
    return object;
  }

  Object? _expand(Object? value, Map<String, String> vars) {
    if (value is String) {
      return value.replaceAllMapped(RegExp(r'\$\{([A-Za-z]+)\}'), (m) {
        if (!vars.containsKey(m[1])) {
          throw const FundsException('provider_template');
        }
        return vars[m[1]]!;
      });
    }
    if (value is Map) return value.map((k, v) => MapEntry(k, _expand(v, vars)));
    if (value is List) return value.map((v) => _expand(v, vars)).toList();
    return value;
  }

  Future<Map<String, Object?>> _request(
    String operation,
    Map<String, String> vars,
  ) async {
    definition.validate();
    final spec = _fm(definition.config[operation]);
    var uri = Uri.parse(spec['url'] as String);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final secretVars = {...vars, 'apiKey': apiKey};
    for (final e in _fm(definition.config['headers'] ?? {}).entries) {
      headers[e.key] = _expand(e.value, secretVars).toString();
    }
    final body = _expand(spec['request'] ?? {}, vars);
    final request = http.Request(spec['method'] as String, uri)
      ..followRedirects = false;
    request.headers.addAll(headers);
    if (spec['method'] == 'GET') {
      uri = uri.replace(
        queryParameters: {
          ...uri.queryParameters,
          for (final e in (body as Map).entries)
            e.key.toString(): e.value.toString(),
        },
      );
    } else {
      request.body = jsonEncode(body);
    }
    final actual = http.Request(request.method, uri)
      ..followRedirects = false
      ..headers.addAll(request.headers)
      ..body = request.body;
    try {
      final response = await _client
          .send(actual)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.stream.drain<void>();
        throw const FundsException('provider_response');
      }
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 20),
      )) {
        bytes.addAll(chunk);
        if (bytes.length > 1024 * 1024) {
          throw const FundsException('provider_response');
        }
      }
      final raw = jsonDecode(utf8.decode(bytes));
      final fields = _fm(spec['fields']);
      final result = <String, Object?>{
        for (final e in fields.entries) e.key: readPath(raw, e.value as String),
      };
      if (spec['successPath'] case final String path) {
        if (readPath(raw, path).toString() != spec['successValue'].toString()) {
          throw const FundsException('provider_response');
        }
      }
      return result;
    } on FundsException {
      rethrow;
    } catch (_) {
      throw const FundsException('provider_unavailable');
    }
  }

  Map<String, String> _vars(ResourceQuote q, String client, String order) => {
    'receiver': q.receiver,
    'resource': q.resource,
    'units': q.units.toString(),
    'duration': q.duration.toString(),
    'quoteId': q.id,
    'clientRequestId': client,
    'orderId': order,
  };
  BigInt _integer(Object? raw) {
    if (raw == null || !RegExp(r'^\d+$').hasMatch(raw.toString())) {
      throw const FundsException('provider_response');
    }
    return BigInt.parse(raw.toString());
  }

  @override
  Future<ResourceQuote> quote(
    String receiver,
    String resource,
    BigInt units,
    int duration,
  ) async {
    if (!definition.enabled ||
        !(definition.config['resources'] as List).contains(resource)) {
      throw const FundsException('provider_unconfigured');
    }
    final r = await _request('quote', {
      'receiver': receiver,
      'resource': resource,
      'units': units.toString(),
      'duration': '$duration',
      'quoteId': '',
      'clientRequestId': '',
      'orderId': '',
    });
    final payment = _fs(r['paymentAddress']);
    final mode = definition.config['paymentMode'] as String;
    final quotedUnits = _integer(r['units']);
    final price = _integer(r['price']);
    final expiry = _integer(r['expiresAt']).toInt();
    if (quotedUnits < units ||
        price <= BigInt.zero ||
        expiry <= DateTime.now().millisecondsSinceEpoch ||
        _fs(r['id']).isEmpty ||
        (mode == 'onchain' &&
            !(definition.config['paymentAddresses'] as List).contains(
              payment,
            ))) {
      throw const FundsException('provider_quote');
    }
    return ResourceQuote(
      provider: definition.id,
      id: r['id'] as String,
      receiver: receiver,
      resource: resource,
      units: quotedUnits,
      price: price,
      expiresAt: expiry,
      duration: duration,
      paymentAddress: payment,
      paymentMode: mode,
      configDigest: _digest(_poolBytes(jsonEncode(definition.toJson()))),
    );
  }

  @override
  Future<Map<String, Object?>> create(
    ResourceQuote quote,
    String clientRequestId,
  ) => _request('create', _vars(quote, clientRequestId, ''));
  @override
  Future<Map<String, Object?>> query(
    ResourceQuote quote,
    String clientRequestId,
    String orderId,
  ) => _request('query', _vars(quote, clientRequestId, orderId));
  String status(Object? raw) {
    final map = _fm(definition.config['statusMap']);
    for (final e in map.entries) {
      if ((e.value as List).map((v) => v.toString()).contains(raw.toString())) {
        return e.key;
      }
    }
    return 'unknown';
  }
}

class ChainReceipt {
  const ChainReceipt(this.state, {this.fee, this.raw = const {}});
  final String state;
  final BigInt? fee;
  final Map<String, Object?> raw;
}

class TronResources {
  TronResources(this.raw, this.activated);
  final Map<String, dynamic> raw;
  final bool activated;
  BigInt remaining(String type) => type == 'ENERGY'
      ? _positive(
          _tronResource(raw['EnergyLimit']) - _tronResource(raw['EnergyUsed']),
        )
      : _positive(
          _tronResource(raw['NetLimit']) - _tronResource(raw['NetUsed']),
        );
  BigInt get freeBandwidth => _positive(
    _tronResource(raw['freeNetLimit']) - _tronResource(raw['freeNetUsed']),
  );
}

extension FundChainOperations on EvmNetworkService {
  Future<TronResources> fundResources(String address) async {
    final rpc = this as TronNetworkService;
    return rpc._withTronFailover((i) async {
      final account = await rpc._post(i, 'wallet/getaccount', {
        'address': address,
        'visible': true,
      });
      final resources = await rpc._post(i, 'wallet/getaccountresource', {
        'address': address,
        'visible': true,
      });
      return TronResources(resources, account.isNotEmpty);
    });
  }

  Future<BigInt> fundDelegated(
    String owner,
    String receiver,
    String resource,
  ) async {
    final rpc = this as TronNetworkService;
    return rpc._withTronFailover((i) async {
      final r = await rpc._post(i, 'wallet/getdelegatedresourcev2', {
        'fromAddress': owner,
        'toAddress': receiver,
        'visible': true,
      });
      final rows = r['delegatedResource'] as List? ?? [];
      return rows.fold<BigInt>(
        BigInt.zero,
        (sum, row) =>
            sum +
            _tronResource(
              (row as Map)[resource == 'ENERGY'
                  ? 'frozen_balance_for_energy'
                  : 'frozen_balance_for_bandwidth'],
            ),
      );
    });
  }

  Future<BigInt> fundDelegationAmount(
    String owner,
    String resource,
    BigInt units,
  ) async {
    final rpc = this as TronNetworkService;
    return rpc._withTronFailover((i) async {
      final r = await rpc._post(i, 'wallet/getaccountresource', {
        'address': owner,
        'visible': true,
      });
      final weight = _tronResource(
        r[resource == 'ENERGY' ? 'TotalEnergyWeight' : 'TotalNetWeight'],
      );
      final limit = _tronResource(
        r[resource == 'ENERGY' ? 'TotalEnergyLimit' : 'TotalNetLimit'],
      );
      if (weight <= BigInt.zero || limit <= BigInt.zero) {
        throw const FundsException('resource_unavailable');
      }
      final amount =
          (units * weight * BigInt.from(1000000) + limit - BigInt.one) ~/ limit;
      final required = amount < BigInt.from(1000000)
          ? BigInt.from(1000000)
          : amount;
      final max = await rpc._post(i, 'wallet/getcandelegatedmaxsize', {
        'owner_address': owner,
        'type': resource == 'ENERGY' ? 1 : 0,
        'visible': true,
      });
      if (required > _tronResource(max['max_size'])) {
        throw const FundsException('resource_insufficient');
      }
      return required;
    });
  }

  Future<PreparedWalletTransfer> prepareResource({
    required WalletAccount account,
    required String receiver,
    required String resource,
    required BigInt balance,
    bool reclaim = false,
    bool requireActivated = true,
    bool conservativeFee = false,
  }) async {
    if (!['ENERGY', 'BANDWIDTH'].contains(resource) ||
        balance < BigInt.from(1000000) ||
        balance > _int64Max) {
      throw const FundsException('invalid_resource');
    }
    final rpc = this as TronNetworkService;
    final owner = decodeTronAddress(account.tronAddress),
        to = decodeTronAddress(receiver);
    if (account.tronAddress == receiver) {
      throw const FundsException('self_transfer');
    }
    BigInt maximumFee = BigInt.zero;
    final fee = await rpc._withTronFailover((i) async {
      final receiverAccount = await rpc._post(i, 'wallet/getaccount', {
        'address': receiver,
        'visible': true,
      });
      if ((receiverAccount.isEmpty && requireActivated) ||
          receiverAccount['type'] == 'Contract') {
        throw const FundsException('activation_required');
      }
      final r = await rpc._post(i, 'wallet/getaccountresource', {
        'address': account.tronAddress,
        'visible': true,
      });
      final params = await rpc._tronFeeParameters(i);
      final net = _positive(
        _tronResource(r['NetLimit']) - _tronResource(r['NetUsed']),
      );
      final free = _positive(
        _tronResource(r['freeNetLimit']) - _tronResource(r['freeNetUsed']),
      );
      maximumFee =
          BigInt.from(350) * _tronParameter(params, 'getTransactionFee');
      return !conservativeFee &&
              (net >= BigInt.from(350) || free >= BigInt.from(350))
          ? BigInt.zero
          : BigInt.from(350) * _tronParameter(params, 'getTransactionFee');
    });
    final name = reclaim
        ? 'UnDelegateResourceContract'
        : 'DelegateResourceContract';
    final type = resource == 'ENERGY' ? 1 : 0;
    final contract = _TronContract(
      reclaim ? 58 : 57,
      name,
      [
        ..._protoBytes(1, owner),
        ..._protoInt(2, BigInt.from(type)),
        ..._protoInt(3, balance),
        ..._protoBytes(4, to),
      ],
      {
        'owner_address': bytesToHex(owner),
        'receiver_address': bytesToHex(to),
        'resource': resource,
        'balance': balance.toInt(),
      },
    );
    return PreparedWalletTransfer._(
      fee: fee,
      maximumFee: maximumFee,
      network: network,
      sender: account.tronAddress,
      recipient: receiver,
      amount: balance,
      broadcast: rpc.broadcastSigned,
      sign: () async {
        if (reclaim) {
          if (await fundDelegated(account.tronAddress, receiver, resource) <
              balance) {
            throw const FundsException('delegation_changed');
          }
        } else {
          final r = await rpc._withTronFailover(
            (i) => rpc._post(i, 'wallet/getcandelegatedmaxsize', {
              'owner_address': account.tronAddress,
              'type': resource == 'ENERGY' ? 1 : 0,
              'visible': true,
            }),
          );
          if (_tronResource(r['max_size']) < balance) {
            throw const FundsException('resource_insufficient');
          }
        }
        if (!(await fundResources(receiver)).activated) {
          throw const FundsException('activation_required');
        }
        return rpc._signTron(account, contract, reviewedCost: fee);
      },
    );
  }

  Future<ChainReceipt> fundReceipt(
    SignedChainTransaction signed, {
    String? recipient,
    BigInt? amount,
    TokenDefinition? token,
  }) async {
    if (network.isTron) {
      final rpc = this as TronNetworkService;
      return rpc._withTronFailover((i) async {
        final tx = await rpc._post(i, 'walletsolidity/gettransactionbyid', {
          'value': signed.hash,
        });
        if (tx.isEmpty) {
          if (signed.expiration != null &&
              DateTime.now().millisecondsSinceEpoch > signed.expiration!) {
            final block = await rpc._post(i, 'walletsolidity/getnowblock', {});
            final timestamp =
                ((block['block_header'] as Map?)?['raw_data']
                    as Map?)?['timestamp'];
            if (timestamp is int && timestamp > signed.expiration!) {
              return ChainReceipt(
                'failed',
                fee: BigInt.zero,
                raw: {'reason': 'expired'},
              );
            }
          }
          return const ChainReceipt('pending');
        }
        if (tx['txID'] != signed.hash) {
          throw const FundsException('receipt_mismatch');
        }
        final info = await rpc._post(
          i,
          'walletsolidity/gettransactioninfobyid',
          {'value': signed.hash},
        );
        if (info.isEmpty ||
            info['id'] != signed.hash ||
            info['blockNumber'] is! int) {
          return const ChainReceipt('pending');
        }
        final ret = tx['ret'] as List?;
        if (ret == null || ret.isEmpty) return const ChainReceipt('pending');
        if ((ret.first as Map)['contractRet'] != 'SUCCESS') {
          return ChainReceipt('failed', fee: _fb(info['fee']));
        }
        if (token != null &&
            recipient != null &&
            amount != null &&
            !_fundTransferLogs(
              info['log'] as List? ?? [],
              token,
              signed.sender,
              recipient,
              amount,
              tron: true,
            )) {
          return ChainReceipt('mismatch', fee: _fb(info['fee']));
        }
        return ChainReceipt('confirmed', fee: _fb(info['fee']));
      });
    }
    return _withFailover((client) async {
      final raw = await client.makeRPCCall<dynamic>(
        'eth_getTransactionReceipt',
        [signed.hash],
      );
      if (raw == null) {
        if (signed.nonce != null) {
          final count = await client.makeRPCCall<String>(
            'eth_getTransactionCount',
            [signed.sender, 'finalized'],
          );
          if (BigInt.parse(count) > BigInt.from(signed.nonce!)) {
            return ChainReceipt(
              'failed',
              fee: BigInt.zero,
              raw: {'reason': 'replaced'},
            );
          }
        }
        return const ChainReceipt('pending');
      }
      final r = _fm(raw);
      if (_fs(r['transactionHash']).toLowerCase() !=
          signed.hash.toLowerCase()) {
        throw const FundsException('receipt_mismatch');
      }
      final number = BigInt.parse(r['blockNumber'] as String);
      final finalBlock = _fm(
        await client.makeRPCCall<dynamic>('eth_getBlockByNumber', [
          'finalized',
          false,
        ]),
      );
      if (BigInt.parse(finalBlock['number'] as String) < number) {
        return const ChainReceipt('pending');
      }
      final canonical = _fm(
        await client.makeRPCCall<dynamic>('eth_getBlockByNumber', [
          r['blockNumber'],
          false,
        ]),
      );
      if (canonical['hash'] != r['blockHash']) {
        return const ChainReceipt('pending');
      }
      final fee =
          BigInt.parse(r['gasUsed'] as String) *
          BigInt.parse(r['effectiveGasPrice'] as String);
      if (BigInt.parse(r['status'] as String) != BigInt.one) {
        return ChainReceipt('failed', fee: fee);
      }
      if (token != null &&
          recipient != null &&
          amount != null &&
          !_fundTransferLogs(
            r['logs'] as List? ?? [],
            token,
            signed.sender,
            recipient,
            amount,
          )) {
        return ChainReceipt('mismatch', fee: fee);
      }
      return ChainReceipt('confirmed', fee: fee);
    });
  }
}

bool _fundTransferLogs(
  List<dynamic> logs,
  TokenDefinition token,
  String sender,
  String recipient,
  BigInt amount, {
  bool tron = false,
}) {
  const topic =
      'ddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef';
  String hex(String address) => tron
      ? bytesToHex(decodeTronAddress(address).sublist(1))
      : address.replaceFirst('0x', '').toLowerCase();
  final from = hex(sender).padLeft(64, '0'),
      to = hex(recipient).padLeft(64, '0'),
      contract = hex(token.contract);
  var moved = BigInt.zero;
  for (final raw in logs) {
    final l = _fm(raw);
    final topics = (l['topics'] as List? ?? [])
        .map((t) => t.toString().replaceFirst('0x', '').toLowerCase())
        .toList();
    if (_fs(l['address']).replaceFirst('0x', '').toLowerCase() == contract &&
        topics.length == 3 &&
        topics[0] == topic &&
        topics[1] == from &&
        topics[2] == to) {
      final data = _fs(l['data']).replaceFirst('0x', '');
      if (RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(data)) {
        moved += BigInt.parse(data, radix: 16);
      }
    }
  }
  return moved == amount;
}
