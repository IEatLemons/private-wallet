import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stone_wallet/wallet_core.dart';

import 'network_management_test.dart' show RpcFixture, start, tap;
import 'widget_test.dart' show MapSecretStore;

const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
const _uri = 'https://omni.example';
const _password = 'test backup passphrase';

OmniPoolConnection _connection([String url = _uri]) {
  // Synthetic SPKI for request construction. This test stubs signing/verification.
  final der = Uint8List.fromList([
    0x30,
    0x82,
    1,
    0x96,
    0x30,
    0x0d,
    6,
    9,
    0x2a,
    0x86,
    0x48,
    0x86,
    0xf7,
    0x0d,
    1,
    1,
    1,
    5,
    0,
    3,
    0x82,
    1,
    0x83,
    0,
    ...List.filled(381, 0),
    2,
    3,
    1,
    0,
    1,
  ]);
  return OmniPoolConnection(
    url,
    'device',
    '-----BEGIN PUBLIC KEY-----\n${base64.encode(der)}\n-----END PUBLIC KEY-----',
    sha256.convert(der).toString(),
  );
}

const _poolChannel = MethodChannel('asterkeel/wallet_database');

http.Response _platformReply(
  List<String> codes, {
  int status = 200,
  bool signed = true,
}) => http.Response(
  jsonEncode({
    'platforms': [
      for (final code in codes) {'code': code, 'name': 'Platform $code'},
    ],
  }),
  status,
  headers: {if (signed) 'x-vault-signature': 'Cg=='},
);

void _mockPoolNative(FutureOr<Object?> Function(MethodCall) extra) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    _poolChannel,
    (call) async => switch (call.method) {
      'pool.device' || 'pool.sign' => Uint8List.fromList([1, 2, 3]),
      'pool.verify' => true,
      _ => await extra(call),
    },
  );
  addTearDown(() => messenger.setMockMethodCallHandler(_poolChannel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'legacy connection migration, multiple servers and archived duplicates',
    () async {
      final east = _connection();
      final west = _connection('https://west.example');
      final store = MapSecretStore({
        'stone_wallet.v1.omni_connection': jsonEncode(east),
      });
      final vault = WalletVault(store: store, useMacWalletDatabase: true);
      final calls = <Uri>[];
      final nativeScopes = <Object?>[];
      _mockPoolNative((call) {
        nativeScopes.add(call.arguments);
        if (call.method == 'pool.localPlatforms') return ['shop'];
        return null;
      });
      final pools = OmniAddressPools(
        vault,
        clientFactory: () => MockClient((r) async {
          calls.add(r.url);
          return _platformReply([
            'shop',
            if (r.url.host == east.origin.host) 'other',
          ]);
        }),
      );
      final migrated = (await pools.projects()).single;
      expect(calls, isEmpty);
      expect(migrated.name, east.origin.host);
      expect(migrated.connection.service, east.service);
      expect(migrated.platforms.single.code, 'shop');
      expect(nativeScopes.single, {'service': east.service});
      await pools.hasSeed(migrated.connection, 'shop');
      expect(nativeScopes.last, {'service': east.service, 'platform': 'shop'});
      final refreshed = await pools.refreshProject(migrated);
      expect(refreshed.platforms.map((p) => p.code), ['shop', 'other']);
      final second = await pools.addProject('West', west);
      expect(second.platforms.single.code, 'shop');
      await pools.configureProject(east.service, name: 'East', archived: true);
      final duplicate = await pools.addProject('Duplicate', east);
      expect(duplicate.archived, isTrue);
      expect(duplicate.name, 'East');
      expect(calls.map((uri) => uri.host), [
        east.origin.host,
        west.origin.host,
      ]);
      final restarted = OmniAddressPools(
        WalletVault(store: store, useMacWalletDatabase: true),
      );
      expect((await restarted.projects()).map((p) => p.id), [
        east.service,
        west.service,
      ]);
      expect(
        (await restarted.configureProject(
          east.service,
          archived: false,
        )).platforms.length,
        2,
      );
    },
  );

  test(
    'failed verification keeps the cached directory and signed revocation clears it',
    () async {
      _mockPoolNative((_) => null);
      final store = MapSecretStore({});
      final connection = _connection();
      var reply = _platformReply(['shop']);
      var timedOut = false;
      final pools = OmniAddressPools(
        WalletVault(store: store, useMacWalletDatabase: true),
        clientFactory: () => MockClient((_) async {
          if (timedOut) throw TimeoutException('Test timeout');
          return reply;
        }),
      );
      final initial = await pools.addProject('East', connection);
      timedOut = true;
      final offline = await pools.refreshProject(initial);
      expect(offline.failure, 'network');
      expect(offline.platforms.single.code, 'shop');
      expect(offline.verifiedAt, initial.verifiedAt);
      timedOut = false;
      reply = _platformReply([], status: 403, signed: false);
      final failed = await pools.refreshProject(initial);
      expect(failed.status, OmniPoolProjectStatus.unavailable);
      expect(failed.failure, 'signature');
      expect(failed.verifiedAt, initial.verifiedAt);
      expect(failed.platforms.single.code, 'shop');
      await expectLater(
        pools.addProject('Invalid', _connection('https://new.example')),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'signature',
          ),
        ),
      );
      expect((await pools.projects()).length, 1);
      expect(
        () =>
            OmniPoolConnection(_uri, 'device', connection.publicKey, '0' * 64),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'connection',
          ),
        ),
      );
      reply = _platformReply([], status: 403);
      final pending = await pools.refreshProject(initial);
      expect(pending.status, OmniPoolProjectStatus.pending);
      expect(pending.platforms, isEmpty);
      expect((await pools.projects()).single.platforms, isEmpty);
      final waiting = await pools.addProject(
        'Waiting',
        _connection('https://new.example'),
      );
      expect(waiting.status, OmniPoolProjectStatus.pending);
    },
  );

  for (final width in [1200.0, 640.0]) {
    testWidgets(
      'project switch keeps cached inventory scoped at width $width',
      (tester) async {
        final east = _connection(), west = _connection('https://west.example');
        final store = MapSecretStore({});
        final vault = WalletVault(store: store, useMacWalletDatabase: true);
        final pendingEast = Completer<http.Response>();
        var requestCount = 0;
        var delayingEast = false, revokeWest = false;
        _mockPoolNative((call) {
          final args = (call.arguments as Map?) ?? const {};
          switch (call.method) {
            case 'needsMigration':
              return false;
            case 'initialNetwork':
              return null;
            case 'summary':
              return {
                'groups_count': 1,
                'accounts_count': 1,
                'active_id': 'test:0',
                'selected': {
                  'id': 'test:0',
                  'group_id': 'test',
                  'group_name': 'Fixture',
                  'group_count': 1,
                  'kind': 'privateKey',
                  'name': 'Account',
                  'network_id': 56,
                  'account_index': 0,
                  'evm': '0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf',
                  'tron': 'TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC',
                  'secret': '1'.padLeft(64, '0'),
                },
              };
            case 'pool.hasSeed':
              return false;
            case 'pool.list':
              return [];
            case 'pool.snapshot':
              expect(args['platform'], 'shop');
              return jsonEncode({
                'inventory': [
                  {
                    'chain': 'bsc',
                    'available': args['service'] == east.service ? 91 : 82,
                    'allocated': 0,
                    'threshold': 5,
                  },
                ],
                'addresses': [],
                'synced_at': '2026-11-18T12:00:00Z',
              });
            default:
              throw StateError(call.method);
          }
        });
        final pools = OmniAddressPools(
          vault,
          clientFactory: () => MockClient((r) async {
            requestCount++;
            if (delayingEast && r.url.host == east.origin.host) {
              return pendingEast.future;
            }
            if (revokeWest && r.url.host == west.origin.host) {
              return _platformReply([], status: 403);
            }
            return _platformReply(['shop']);
          }),
        );
        await pools.addProject('East', east);
        await pools.addProject('West', west);
        delayingEast = true;
        await start(
          tester,
          vault,
          RpcFixture(),
          size: Size(width, 800),
          omniAddressPools: pools,
        );
        await tap(
          tester,
          find.byKey(
            ValueKey(
              width >= 760 ? 'wallet-nav-addressPool' : 'open-address-pool',
            ),
          ),
        );
        expect(requestCount, 2);
        Finder platform(OmniPoolConnection c) =>
            find.byKey(ValueKey(('omni-platform-entry', c.service, 'shop')));
        await tap(tester, platform(east));
        expect(find.text('East / Platform shop'), findsOneWidget);
        expect(find.textContaining('可用 91'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tap(tester, platform(west));
        expect(find.text('West / Platform shop'), findsOneWidget);
        expect(find.textContaining('可用 82'), findsOneWidget);
        pendingEast.complete(_platformReply([], status: 403));
        await tester.pumpAndSettle();
        expect(find.text('West / Platform shop'), findsOneWidget);
        expect(find.textContaining('可用 91'), findsNothing);
        await tap(tester, find.byType(BackButton));
        expect(platform(east), findsNothing);
        revokeWest = true;
        await tap(tester, platform(west));
        expect(platform(west), findsNothing);
        expect(find.textContaining('待授权'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'upload all sends only public addresses and reconciles a lost receipt',
    (tester) async {
      final connection = _connection();
      final vault = WalletVault(
        store: MapSecretStore({}),
        useMacWalletDatabase: true,
      );
      final bsc = '1' * 48, tron = '2' * 48, unverified = '3' * 48;
      final uploaded = {
        for (var i = 4; i < 23; i++) i.toString().padLeft(48, '0'),
      };
      final chains = {
        bsc: 'bsc',
        for (final id in uploaded) id: 'bsc',
        tron: 'tron',
        unverified: 'tron',
      };
      final walletId = 'a' * 48;
      final addresses = {
        bsc: '0x7e5f4552091a69125d5dfcb7b8c2659029395bdf',
        tron: 'TMVQGm1qAQYVdetCeGRRkTWYYrLXuHK2HC',
      };
      Map<String, Object?> publicAddress(String id) => {
        'chain': chains[id],
        'address': addresses[id],
        'wallet_id': walletId,
      };
      var backupVerified = false;
      var syncs = 0;
      final attempts = <String>[];
      final accepted = <String, Map<String, Object?>>{};
      final logRuns = <Map<String, Object?>>[];
      final logEvents = <int, List<String>>{};
      _mockPoolNative((call) {
        final args = (call.arguments as Map?) ?? const {};
        if (call.method.startsWith('pool.')) {
          expect(args['service'], connection.service);
          expect(args['platform'], 'shop');
        }
        switch (call.method) {
          case 'needsMigration':
            return false;
          case 'summary':
            return {'groups_count': 0, 'accounts_count': 0};
          case 'initialNetwork' || 'pool.snapshot' || 'pool.saveSnapshot':
            return null;
          case 'pool.hasSeed':
            return true;
          case 'pool.logStart':
            final id = logRuns.length + 1;
            logRuns.add({
              'id': id,
              'operation': args['operation'],
              'batch_id': args['batch_id'],
              'started_at': args['started_at'],
              'outcome': 'started',
            });
            logEvents[id] = [];
            return id;
          case 'pool.logEvent':
            logEvents[args['id']]!.add(args['payload'] as String);
            return null;
          case 'pool.logFinish':
            final run = logRuns[(args['id'] as int) - 1];
            run.addAll({
              'outcome': args['outcome'],
              'elapsed_ms': args['elapsed_ms'],
              'error_code': args['error_code'],
            });
            return null;
          case 'pool.logRuns':
            return logRuns.reversed
                .where((run) => (run['id'] as int) < (args['before'] as int))
                .take(21)
                .toList();
          case 'pool.logEvents':
            return logEvents[args['id']];
          case 'pool.list':
            return [
              for (final entry in chains.entries)
                {
                  'id': entry.key,
                  'chain': entry.value,
                  'address_count': 1,
                  'backed_up':
                      uploaded.contains(entry.key) ||
                          backupVerified && entry.key != unverified
                      ? 1
                      : 0,
                  'uploaded': uploaded.contains(entry.key) ? 1 : 0,
                },
            ];
          case 'pool.batch':
            final id = args['id'] as String;
            expect(id, isIn([bsc, tron]));
            expect(uploaded, isNot(contains(id)));
            return {
              'backed_up': 1,
              'chain': chains[id],
              'seed': walletId,
              'payload': jsonEncode({
                'id': id,
                'platform': 'shop',
                'private_key': 'synthetic-private-key-marker',
                'backup': {'mnemonic': _phrase},
                'addresses': [
                  {
                    ...publicAddress(id),
                    'private_key': 'synthetic-nested-private-key-marker',
                    'mnemonic': _phrase,
                  },
                ],
              }),
            };
          case 'pool.markUploaded':
            uploaded.addAll(
              (args['ids'] as List).map((item) => item['id'] as String),
            );
            return null;
          default:
            throw StateError(call.method);
        }
      });
      http.Response reply(Map<String, Object?> body, [int status = 200]) =>
          http.Response(
            jsonEncode(body),
            status,
            headers: {'x-vault-signature': 'Cg=='},
          );
      final pools = OmniAddressPools(
        vault,
        clientFactory: () => MockClient((request) async {
          final route = request.url.pathSegments.last;
          if (route == 'platforms') return _platformReply(['shop', 'other']);
          if (request.method == 'GET') {
            expect(request.url.queryParameters['platform'], 'shop');
          }
          switch (route) {
            case 'batches':
              if (request.method == 'GET') {
                final stored = accepted[request.url.queryParameters['id']];
                return stored == null
                    ? reply({'error': 'BATCH_NOT_FOUND'}, 404)
                    : reply(stored);
              }
              final payload = jsonDecode(request.body) as Map<String, Object?>;
              final id = payload['id'] as String;
              expect(payload, {
                'id': id,
                'platform': 'shop',
                'addresses': [publicAddress(id)],
              });
              accepted[id] = payload;
              attempts.add(id);
              if (id == tron) {
                throw TimeoutException('Synthetic transport exception');
              }
              return reply({'id': id});
            case 'inventory':
              syncs++;
              return reply({
                'inventory': [
                  for (final chain in ['bsc', 'tron'])
                    {
                      'chain': chain,
                      'available': 0,
                      'allocated': 0,
                      'threshold': 5,
                    },
                ],
              });
            case 'addresses':
              return reply({'addresses': [], 'next': ''});
            default:
              throw StateError(route);
          }
        }),
      );
      await pools.addProject('Test', connection);
      await start(tester, vault, RpcFixture(), omniAddressPools: pools);
      await tap(tester, find.text('OmniVault 地址库'));
      await tap(
        tester,
        find.byKey(
          ValueKey(('omni-platform-entry', connection.service, 'shop')),
        ),
      );
      final uploadAll = find.textContaining('上传全部待上传批次');
      expect(find.textContaining('上传仅发送公开地址'), findsOneWidget);
      expect(find.text('保存本地加密备份'), findsOneWidget);
      expect(uploadAll, findsNothing);
      backupVerified = true;
      await tap(tester, find.text('同步库存和地址'));
      expect(syncs, 1);
      expect(find.text('上传全部待上传批次（2）'), findsOneWidget);
      await tap(tester, find.text('本地批次'));
      final bscBatch = find.widgetWithText(
        ListTile,
        'BSC · 1 个地址 · ${bsc.substring(0, 12)}',
      );
      await tap(
        tester,
        find.descendant(of: bscBatch, matching: find.text('查看地址')),
      );
      expect(find.text('批次 ID $bsc'), findsOneWidget);
      expect(find.text(addresses[bsc]!), findsOneWidget);
      expect(find.text(_phrase), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tap(tester, uploadAll);
      expect(attempts, [bsc, tron]);
      expect(find.text('已确认上传 1/2 个批次。'), findsOneWidget);
      expect(find.text('失败步骤 · 发送公开地址并等待入库回执'), findsOneWidget);
      expect(find.text('等待 OmniVault 响应超时。'), findsOneWidget);
      expect(
        find.text('TRON · 1 个地址 · ${tron.substring(0, 12)}'),
        findsOneWidget,
      );
      expect(find.textContaining('请求 ID '), findsOneWidget);
      expect(
        find.textContaining('Synthetic transport exception'),
        findsNothing,
      );
      expect(find.text('上传全部待上传批次（1）'), findsOneWidget);
      expect(syncs, 1);

      await tap(tester, uploadAll);
      expect(attempts, [bsc, tron]);
      expect(uploaded, containsAll([bsc, tron]));
      expect(uploaded, isNot(contains(unverified)));
      expect(find.text('已确认上传 1/1 个批次。'), findsOneWidget);
      expect(uploadAll, findsNothing);
      expect(syncs, 2);

      final failed = logRuns.singleWhere((run) => run['outcome'] == 'failed');
      expect(failed['batch_id'], tron);
      expect(failed['error_code'], 'timeout');
      final failedLog = logEvents[failed['id']]!;
      final responses = failedLog
          .map((event) => jsonDecode(event) as Map)
          .where((event) => event['type'] == 'response')
          .toList();
      expect(responses.first['http_status'], 404);
      expect(responses.first['error_code'], 'batch_missing');
      expect(responses.last['method'], 'POST');
      expect(responses.last['request_id'], isA<String>());
      expect(responses.last['elapsed_ms'], isA<int>());
      expect(responses.last['error_code'], 'timeout');
      final allLogText = logEvents.values.expand((events) => events).join('\n');
      expect(allLogText, isNot(contains(_phrase)));
      expect(allLogText, isNot(contains('synthetic-private-key-marker')));
      expect(allLogText, isNot(contains(addresses[tron]!)));
      expect(allLogText, isNot(contains('X-Vault-Signature')));

      await tap(tester, find.text('同步日志'));
      expect(find.text('同步库存和地址 · 成功'), findsWidgets);
      await tap(tester, find.text('上传 · 失败'));
      expect(find.text('批次 ID $tron'), findsOneWidget);
      expect(find.text('等待 OmniVault 响应超时。'), findsOneWidget);
      expect(find.textContaining('HTTP 404'), findsWidgets);
      expect(find.text('复制日志'), findsOneWidget);
    },
  );

  test(
    'upload rejects a private-key-shaped value in an address field',
    () async {
      final id = '1' * 48, walletId = 'a' * 48;
      _mockPoolNative((call) {
        if (call.method == 'pool.logStart') return null;
        expect(call.method, 'pool.batch');
        return {
          'backed_up': 1,
          'chain': 'bsc',
          'seed': walletId,
          'payload': jsonEncode({
            'id': id,
            'platform': 'shop',
            'addresses': [
              {'chain': 'bsc', 'address': '01' * 32, 'wallet_id': walletId},
            ],
          }),
        };
      });
      final pools = OmniAddressPools(
        WalletVault(store: MapSecretStore({}), useMacWalletDatabase: true),
        clientFactory: () =>
            throw StateError('Malformed batch must stay local'),
      );
      await expectLater(
        pools.upload(_connection(), 'shop', id),
        throwsA(isA<AddressPoolException>()),
      );
    },
  );

  test(
    'pool branches are deterministic and distinct from ordinary accounts',
    () {
      final evm = deriveOmniPoolAddresses(_phrase, 'bsc', 0, 3);
      final tron = deriveOmniPoolAddresses(_phrase, 'tron', 0, 3);
      expect(deriveOmniPoolAddresses(_phrase, 'bsc', 1, 2), evm.skip(1));
      expect(evm.toSet(), hasLength(3));
      expect(tron.toSet(), hasLength(3));
      expect(evm.first, isNot(WalletAccount.fromMnemonic(_phrase).addressHex));
      expect(
        tron.first,
        isNot(WalletAccount.fromMnemonic(_phrase).tronAddress),
      );
      expect(
        () => deriveOmniPoolAddresses(_phrase, 'bsc', 0x7fffffff, 2),
        throwsA(isA<AddressPoolException>()),
      );
    },
  );

  test('signed response binds request, exact path, status and body', () async {
    final connection = _connection();
    const id = 'aabb';
    const time = '500';
    const contents = '{"platforms":[]}';
    final observed = <String>[];
    var valid = true;
    final client = OmniPoolClient(
      connection,
      deviceKey: 'device-key',
      clock: () => DateTime.fromMillisecondsSinceEpoch(500000),
      requestId: () => id,
      sign: (message) async {
        observed.add(utf8.decode(message));
        return Uint8List.fromList([1, 2, 3]);
      },
      verify: (_, message, signature) async {
        observed.add(utf8.decode(message));
        expect(signature, [10]);
        return valid;
      },
      client: MockClient((request) async {
        expect(request.followRedirects, isFalse);
        expect(request.headers['X-Vault-Signature'], 'AQID');
        return http.Response(
          contents,
          200,
          headers: {'x-vault-signature': 'Cg=='},
        );
      }),
    );
    addTearDown(client.close);
    final response = await client.request(
      'GET',
      'platforms',
      query: {'q': 'space +'},
    );
    expect(response['platforms'], []);
    final emptyHash = sha256.convert(const []).toString();
    final requestMessage = [
      'omnivault-vault-request',
      '1',
      'device',
      'device-key',
      'GET',
      '/internal/v2/vault/platforms?q=space+%2B',
      emptyHash,
      time,
      id,
    ].join('\n');
    expect(observed, [
      requestMessage,
      [
        'omnivault-vault-response',
        '1',
        id,
        sha256.convert(utf8.encode('${requestMessage}AQID')).toString(),
        '200',
        sha256.convert(utf8.encode(contents)).toString(),
      ].join('\n'),
    ]);
    valid = false;
    await expectLater(
      client.request('GET', 'platforms'),
      throwsA(
        isA<AddressPoolException>()
            .having((e) => e.code, 'code', 'signature')
            .having((e) => e.httpStatus, 'httpStatus', 200)
            .having((e) => e.requestId, 'requestId', id),
      ),
    );
  });

  test(
    'verified backup restores historical batches and starts a fresh seed',
    () async {
      final connection = _connection();
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() async => directory.delete(recursive: true));
      final file = File('${directory.path}/synthetic.akpool');
      final generated = <Map<String, Object?>>[];
      final seeds = <Map<String, Object?>>[];
      final calls = <String>[];
      Map<Object?, Object?>? restored;
      var failNextBatch = true;
      const channel = MethodChannel('asterkeel/wallet_database');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = (call.arguments as Map).cast<String, Object?>();
        calls.add(call.method);
        switch (call.method) {
          case 'pool.create':
            seeds.add(
              Map.of(args)
                ..remove('service')
                ..remove('platform'),
            );
          case 'pool.active':
            return Map.of(seeds.single);
          case 'pool.generate':
            if (failNextBatch) {
              failNextBatch = false;
              throw PlatformException(code: 'wallet_database');
            }
            generated.add(
              Map.of(args)
                ..remove('service')
                ..remove('platform')
                ..remove('count'),
            );
            final next = '${args['chain']}_next';
            seeds.single[next] =
                (seeds.single[next] as int) + (args['count'] as int);
          case 'pool.backup':
            return {'seeds': seeds, 'batches': generated};
          case 'pool.markBackedUp':
            expect((args['ids'] as List), hasLength(2));
          case 'pool.restore':
            restored = args;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final pools = OmniAddressPools(WalletVault(useMacWalletDatabase: true));
      await pools.initialize(connection, 'shop', _phrase);
      await expectLater(
        pools.generate(connection, 'shop', 'bsc', 1),
        throwsA(isA<WalletInputException>()),
      );
      await Future.wait([
        pools.generate(connection, 'shop', 'bsc', 1),
        pools.generate(connection, 'shop', 'bsc', 1),
      ]);
      expect(generated.map((batch) => batch['first_index']), [0, 1]);
      await pools.backup(connection, 'shop', file, _password);
      expect(latin1.decode(await file.readAsBytes()), isNot(contains(_phrase)));
      await expectLater(
        pools.restore(connection, 'shop', file, 'wrong test passphrase'),
        throwsA(isA<AddressPoolException>()),
      );
      expect(restored, isNull);
      await pools.restore(connection, 'shop', file, _password);
      expect(restored!['batches'], hasLength(2));
      expect((restored!['active'] as Map)['mnemonic'], isNot(_phrase));
      expect(calls.where((call) => call == 'pool.markBackedUp'), hasLength(1));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
