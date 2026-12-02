import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stone_wallet/main.dart' show WalletTheme;
import 'package:stone_wallet/wallet_core.dart';

import 'network_management_test.dart'
    show openOmniAccounts, RpcFixture, start, tap;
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

Map<String, Object?> _accountSummary() => {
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

MockClient _legacyPoolServer(
  Future<http.Response> Function(http.Request) handler,
) => MockClient(
  (request) async => request.url.path == '/internal/v1/device/capabilities'
      ? http.Response('', 404)
      : handler(request),
);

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

void _mockPoolNative(
  FutureOr<Object?> Function(MethodCall) extra, {
  bool dashboard = false,
}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    _poolChannel,
    (call) async => switch (call.method) {
      'pool.device' || 'pool.sign' => Uint8List.fromList([1, 2, 3]),
      'pool.verify' => true,
      'pool.backupRevision' => 'snapshot',
      'pool.derivationProgress' => {'bsc_next': 0, 'tron_next': 0},
      'pool.defaultBackupDirectory' => '/test/backups',
      'pool.inventoryOverview' when !dashboard => [],
      _ => await extra(call),
    },
  );
  addTearDown(() => messenger.setMockMethodCallHandler(_poolChannel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Finder section(String label) => find.descendant(
    of: find.byKey(const ValueKey('omni-platform-sections')),
    matching: find.text(label),
  );

  void expectConnectionStatus(
    WidgetTester tester,
    OmniPoolConnection connection,
    String label,
    Color color,
  ) {
    final card = find.byKey(ValueKey(('omni-project', connection.service)));
    expect(
      find.descendant(of: card, matching: find.text(label)),
      findsOneWidget,
    );
    final dot = find.descendant(of: card, matching: find.byIcon(Icons.circle));
    expect(tester.widget<Icon>(dot).color, color);
  }

  http.Response deviceReply(Map<String, Object?> data, [int status = 200]) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        status,
        headers: {'x-vault-signature': 'Cg=='},
      );

  test(
    'signed device grants separate business access from address generation and enforce platform scope',
    () async {
      _mockPoolNative((_) => null);
      final c = _connection(), store = MapSecretStore({});
      var grantEnabled = true, crossPlatform = false, unsigned = false;
      final paths = <String>[];
      final pools = OmniAddressPools(
        WalletVault(store: store, useMacWalletDatabase: true),
        clientFactory: () => MockClient((request) async {
          final path = request.url.path;
          paths.add(path);
          expect(request.headers['x-vault-signature'], isNotEmpty);
          expect(request.followRedirects, isFalse);
          expect(request.method, 'GET');
          if (path == '/internal/v1/device/capabilities') {
            if (unsigned) return http.Response('{"platforms":[]}', 403);
            return deviceReply({
              'platforms': [
                {
                  'code': 'pool',
                  'name': 'Pool',
                  'permissions': ['address_pool'],
                },
                if (grantEnabled)
                  {
                    'code': 'ops',
                    'name': 'Operations',
                    'permissions': [
                      'platform.read',
                      'deposits.read',
                      'callbacks.read',
                      'future.read',
                    ],
                  },
              ],
            });
          }
          if (path == '/internal/v1/device/platforms') {
            return deviceReply({
              'platforms': [
                {
                  'code': 'ops',
                  'name': 'Operations',
                  'enabled': true,
                  'business_paused': false,
                  'address_mode': 'legacy_hd',
                },
              ],
            });
          }
          expect(request.url.queryParameters['platform'], 'ops');
          if (!grantEnabled) {
            return deviceReply({'error': 'platform access denied'}, 403);
          }
          if (path == '/internal/v1/device/callback-logs') {
            expect(request.url.queryParameters, {
              'platform': 'ops',
              'page': '1',
              'limit': '20',
              'tx_hash': 'tx+id',
            });
            return deviceReply({
              'page': 1,
              'limit': 20,
              'total': 1,
              'list': [
                {
                  'platform': 'ops',
                  'id': 7,
                  'event_type': 'deposit',
                  'ref_type': 'deposit',
                  'ref_id': 'tx+id',
                  'push_status': 'failed',
                  'http_status': 500,
                  'created_at': '2026-11-25T16:00:00Z',
                  'request_body': 'private',
                },
              ],
            });
          }
          expect(path, '/internal/v1/device/deposits');
          expect(request.url.queryParameters, {
            'platform': 'ops',
            'page': '2',
            'limit': '20',
            'tx_hash': 'tx+id',
            'chain': 'bsc',
            'status': 'confirming',
            'address': 'destination',
          });
          return deviceReply({
            'page': 2,
            'limit': 20,
            'total': 21,
            'list': [
              {
                'platform': crossPlatform ? 'pool' : 'ops',
                'tx_hash': 'tx+id',
                'chain': 'bsc',
                'amount': '20.00',
                'address': 'destination',
                'status': 'confirming',
                'confirmations': 4,
                'callback_status': 'pending',
                'created_at': '2026-11-25T16:00:00Z',
                'unexpected_secret': 'private',
              },
            ],
          });
        }),
      );
      final project = await pools.addProject('Device', c);
      expect(project.platforms.map((p) => p.code), ['pool']);
      final grant = (await pools.projects()).single.businessPlatforms.single;
      expect(grant.code, 'ops');
      expect(grant.has(OmniDevicePermission.retry), false);
      expect(
        (await pools.devicePlatformInfo(c, grant)).addressMode,
        'legacy_hd',
      );
      Future<OmniDevicePage> deposits() => pools.deviceRecords(
        c,
        grant,
        OmniDevicePermission.deposits,
        page: 2,
        txHash: 'tx+id',
        chain: 'bsc',
        status: 'confirming',
        address: 'destination',
      );
      final list = await deposits();
      expect(list.total, 21);
      expect(list.rows.single['amount'], '20.00');
      expect(list.rows.single, isNot(contains('unexpected_secret')));
      expect(
        (await pools.deviceRecords(
          c,
          grant,
          OmniDevicePermission.callbacks,
          txHash: 'tx+id',
        )).rows.single,
        isNot(contains('request_body')),
      );
      crossPlatform = true;
      await expectLater(
        deposits(),
        throwsA(
          isA<AddressPoolException>().having((e) => e.code, 'code', 'response'),
        ),
      );
      final before = paths.length;
      await expectLater(
        pools.retryDeviceCallback(c, grant, 'tx'),
        throwsA(
          isA<AddressPoolException>().having((e) => e.code, 'code', 'access'),
        ),
      );
      expect(paths.length, before);
      grantEnabled = false;
      await expectLater(
        deposits(),
        throwsA(
          isA<AddressPoolException>().having((e) => e.code, 'code', 'access'),
        ),
      );
      unsigned = true;
      final failed = await pools.refreshProject(project);
      expect(failed.status, OmniPoolProjectStatus.unavailable);
      expect(failed.businessPlatforms.single.code, 'ops');
      unsigned = false;
      expect((await pools.refreshProject(project)).businessPlatforms, isEmpty);
      expect(paths, isNot(contains('/internal/v2/vault/platforms')));
    },
  );

  test(
    'callback replay keeps its persisted key across loss, restart and concurrent delivery',
    () async {
      _mockPoolNative((_) => null);
      final c = _connection(), store = MapSecretStore({});
      const grant = OmniDeviceGrant('shop', 'Shop', {
        OmniDevicePermission.retry,
      });
      var response = 'disconnect', sends = 0;
      final keys = <String>{}, requestIds = <String>{};
      OmniAddressPools reopen() => OmniAddressPools(
        WalletVault(store: store, useMacWalletDatabase: true),
        clientFactory: () => MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/internal/v1/device/callback-retries');
          expect(request.followRedirects, isFalse);
          final body = jsonDecode(request.body) as Map;
          expect(
            body.keys,
            unorderedEquals(['platform', 'tx_hash', 'idempotency_key']),
          );
          expect(body['platform'], 'shop');
          expect(body['tx_hash'], 'tx');
          final key = body['idempotency_key'] as String;
          expect(
            store.values.values.any(
              (v) => v.contains(key) && v.contains('"tx_hash":"tx"'),
            ),
            true,
          );
          requestIds.add(request.headers['x-vault-request']!);
          keys.add(key);
          sends++;
          if (response == 'disconnect') {
            throw TimeoutException('after delivery');
          }
          return deviceReply({
            'state': response,
            'idempotency_key': key,
            if (response != 'unknown')
              'http_status': response == 'failed' ? 500 : 200,
          });
        }),
      );
      await expectLater(
        reopen().retryDeviceCallback(c, grant, 'tx'),
        throwsA(isA<AddressPoolException>()),
      );
      expect(sends, 1);
      final restored = reopen();
      final original = (await restored.callbackAttempt(c, 'shop', 'tx'))!;
      expect(original.state, OmniCallbackState.pending);
      response = 'unknown';
      expect(
        (await restored.retryDeviceCallback(
          c,
          grant,
          'tx',
          repeatFailedKey: original.key,
        )).state,
        OmniCallbackState.unknown,
      );
      response = 'failed';
      await Future.wait([
        restored.retryDeviceCallback(c, grant, 'tx'),
        restored.retryDeviceCallback(c, grant, 'tx'),
      ]);
      expect(keys, {original.key});
      expect(requestIds, hasLength(sends));
      final before = sends;
      expect(
        (await restored.retryDeviceCallback(c, grant, 'tx')).state,
        OmniCallbackState.failed,
      );
      expect(sends, before);
      response = 'success';
      final fresh = await restored.retryDeviceCallback(
        c,
        grant,
        'tx',
        repeatFailedKey: original.key,
      );
      expect(fresh.state, OmniCallbackState.success);
      expect(keys, hasLength(2));
      expect((await reopen().callbackAttempt(c, 'shop', 'tx'))!.key, fresh.key);
      expect(await restored.callbackAttempt(c, 'other', 'tx'), isNull);
      expect(
        await restored.callbackAttempt(
          _connection('https://other.example'),
          'shop',
          'tx',
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'business-only platform opens authorized operations and picks up upstream grant changes',
    (tester) async {
      _mockPoolNative(
        (call) => switch (call.method) {
          'needsMigration' => false,
          'summary' => {'groups_count': 0, 'accounts_count': 0},
          'pool.localPlatforms' => [],
          _ => null,
        },
      );
      final c = _connection(), grants = ['deposits.read'];
      final requests = <String>[];
      final vault = WalletVault(
        store: MapSecretStore({}),
        useMacWalletDatabase: true,
      );
      final pools = OmniAddressPools(
        vault,
        clientFactory: () => MockClient((req) async {
          requests.add('${req.method} ${req.url.path}');
          if (req.url.path.endsWith('/capabilities')) {
            return deviceReply({
              'platforms': [
                {'code': 'support', 'name': '客服平台', 'permissions': grants},
              ],
            });
          }
          expect(req.method, 'GET');
          expect(req.url.path, '/internal/v1/device/deposits');
          expect(req.url.queryParameters['platform'], 'support');
          return deviceReply({'page': 1, 'limit': 20, 'total': 0, 'list': []});
        }),
      );
      final p = await pools.addProject('Upstream', c);
      expect(p.status, OmniPoolProjectStatus.connected);
      expect(p.platforms, isEmpty);
      await start(tester, vault, RpcFixture(), omniAddressPools: pools);
      pools.maintenance.stop();
      await tap(tester, find.text('OmniVault 地址库'));
      await tap(tester, find.text('客服平台'));
      expect(find.text('入账记录'), findsOneWidget);
      expect(find.text('没有符合条件的记录'), findsOneWidget);
      expect(find.text('重试回调'), findsNothing);
      grants
        ..clear()
        ..add('callbacks.retry');
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(find.text('重试回调'), findsWidgets);
      expect(find.text('入账记录'), findsNothing);
      expect(find.text('没有符合条件的记录'), findsNothing);
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == '交易哈希',
        ),
        'tx',
      );
      await tap(tester, find.widgetWithText(OutlinedButton, '重试回调'));
      expect(find.byType(AlertDialog), findsOneWidget);
      grants.clear();
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      await tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, '重试回调'),
        ),
      );
      expect(find.text('重试回调'), findsNothing);
      expect(requests.where((r) => r.startsWith('POST')), isEmpty);
      await tap(tester, find.byTooltip('关闭').last);
      expectConnectionStatus(tester, c, '待授权', WalletTheme.light.warning);
    },
  );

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
        clientFactory: () => _legacyPoolServer((r) async {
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
        clientFactory: () => _legacyPoolServer((_) async {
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

  testWidgets('connection dot follows automatic checks and manual retries', (
    tester,
  ) async {
    final connection = _connection();
    final vault = WalletVault(
      store: MapSecretStore({
        'stone_wallet.v1.omni_connection': jsonEncode(connection.toJson()),
      }),
      useMacWalletDatabase: true,
    );
    _mockPoolNative(
      (call) => switch (call.method) {
        'needsMigration' => false,
        'summary' => _accountSummary(),
        'pool.localPlatforms' => [],
        _ => null,
      },
    );
    var reply = Completer<http.Response>();
    final pools = OmniAddressPools(
      vault,
      clientFactory: () => _legacyPoolServer((_) => reply.future),
    );
    await start(tester, vault, RpcFixture(), omniAddressPools: pools);
    await openOmniAccounts(tester);
    const palette = WalletTheme.light;
    expectConnectionStatus(tester, connection, '尚未检查', palette.muted);

    final automatic = pools.maintenance.checkNow(force: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expectConnectionStatus(tester, connection, '连接中', palette.warning);
    reply.complete(_platformReply([], signed: false));
    await automatic;
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expectConnectionStatus(tester, connection, '连接检查失败', palette.danger);

    final retry = find.widgetWithText(TextButton, '刷新平台');
    for (final authorized in [false, true]) {
      reply = Completer<http.Response>();
      await tap(tester, retry);
      expectConnectionStatus(tester, connection, '连接中', palette.warning);
      reply.complete(_platformReply(authorized ? ['shop'] : []));
      await tester.pumpAndSettle();
      expectConnectionStatus(
        tester,
        connection,
        authorized ? '已连接' : '待授权',
        authorized ? palette.success : palette.warning,
      );
    }
    expect(tester.takeException(), isNull);
  });

  for (final width in [1200.0, 640.0]) {
    testWidgets(
      'directory inventory and platform selection stay scoped at width $width',
      (tester) async {
        final east = _connection(), west = _connection('https://west.example');
        final store = MapSecretStore({
          if (width < 760)
            WalletVault.appPreferencesKey: jsonEncode({'appearance': 'dark'}),
        });
        final vault = WalletVault(store: store, useMacWalletDatabase: true);
        final pendingEast = Completer<http.Response>();
        final refreshes = <String>[];
        List<Map<String, Object?>> inventory(int bsc, [int? tron]) => [
          {'chain': 'bsc', 'available': bsc, 'allocated': 10, 'threshold': 90},
          if (tron != null)
            {
              'chain': 'tron',
              'available': tron,
              'allocated': 7,
              'threshold': 90,
            },
        ];
        final cache = {
          for (final (c, bsc) in [(east, 91), (west, 82)])
            c.service: {
              'inventory': jsonEncode(inventory(bsc)),
              'checked_at': '2026-11-18T12:00:00Z',
            },
        };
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
              return _accountSummary();
            case 'pool.localPlatforms':
              return [];
            case 'pool.backupRevision':
              return 'empty';
            case 'pool.hasSeed':
              return false;
            case 'pool.list':
              return [];
            case 'pool.inventoryOverview':
              final scopes = jsonDecode(args['scopes'] as String) as List;
              return [
                for (final scope in scopes.cast<Map>())
                  if (cache[scope['service']] case final entry?)
                    {...scope.cast<String, Object?>(), ...entry},
              ];
            case 'pool.saveInventory':
              expect(args['platform'], 'shop');
              expect(args['service'], east.service);
              cache[east.service] = {
                'inventory': args['inventory'] as String,
                'checked_at': args['checked_at'] as String,
              };
              return null;
            case 'pool.snapshot':
              expect(args['platform'], 'shop');
              return jsonEncode({
                'inventory': inventory(
                  args['service'] == east.service ? 91 : 82,
                ),
                'addresses': [],
                'synced_at': '2026-11-18T12:00:00Z',
              });
            default:
              throw StateError(call.method);
          }
        }, dashboard: true);
        final pools = OmniAddressPools(
          vault,
          clientFactory: () => _legacyPoolServer((r) async {
            requestCount++;
            if (r.url.pathSegments.last == 'inventory') {
              expect(r.method, 'GET');
              expect(r.url.queryParameters['platform'], 'shop');
              refreshes.add(r.url.host);
              if (r.url.host == west.origin.host) {
                return _platformReply([], status: 403);
              }
              return http.Response(
                jsonEncode({'inventory': inventory(111, 99)}),
                200,
                headers: {'x-vault-signature': 'Cg=='},
              );
            }
            expect(r.url.pathSegments.last, 'platforms');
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
        pools.maintenance.stop();
        await openOmniAccounts(tester);
        expect(requestCount, 2);
        await tap(
          tester,
          find.byKey(ValueKey(('omni-connection-manage', east.service))),
        );
        expect(find.text('East · 备份与自动管理'), findsOneWidget);
        expect(find.text('适用于此连接下现有和以后新增的所有平台。'), findsOneWidget);
        expect(find.text('/test/backups'), findsOneWidget);
        expect(find.text('添加 S3 备份（可选）'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('omni-connection-enable')),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(requestCount, 2);
        Finder directoryStock(String chain, String value) => find.descendant(
          of: find.byKey(ValueKey(('omni-directory-stock', chain))),
          matching: find.text(value),
        );
        expect(directoryStock('bsc', '173'), findsOneWidget);
        expect(directoryStock('tron', '—'), findsOneWidget);
        await tap(tester, find.byKey(const ValueKey('omni-refresh-inventory')));
        expect(
          refreshes,
          unorderedEquals([east.origin.host, west.origin.host]),
        );
        expect(directoryStock('bsc', '193'), findsOneWidget);
        expect(directoryStock('tron', '99'), findsOneWidget);
        expect(find.text('刷新失败'), findsOneWidget);
        final palette = width < 760 ? WalletTheme.dark : WalletTheme.light;
        expectConnectionStatus(tester, west, '已连接', palette.success);
        Finder platform(OmniPoolConnection c) =>
            find.byKey(ValueKey(('omni-platform-entry', c.service, 'shop')));
        Finder bscStock(String value) => find.descendant(
          of: find.byKey(const ValueKey(('omni-chain-metric', 'bsc'))),
          matching: find.text(value),
        );
        await tap(tester, platform(east));
        expect(find.text('East / Platform shop'), findsOneWidget);
        expect(bscStock('111'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expectConnectionStatus(tester, east, '连接中', palette.warning);
        expectConnectionStatus(tester, west, '已连接', palette.success);
        await tap(tester, platform(west));
        expect(find.text('West / Platform shop'), findsOneWidget);
        expect(bscStock('82'), findsOneWidget);
        pendingEast.complete(_platformReply([], status: 403));
        await tester.pumpAndSettle();
        expect(find.text('West / Platform shop'), findsOneWidget);
        expect(bscStock('111'), findsNothing);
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
    'platform phrase export requires verification for each selected phrase',
    (tester) async {
      final connection = _connection();
      final vault = WalletVault(
        store: MapSecretStore({}),
        useMacWalletDatabase: true,
      );
      final active = 'a' * 48, historical = 'b' * 48;
      final verificationAttempts = <String>[];
      final copies = <String>[];
      String? authenticationError;
      int summaries = 0, requests = 0;
      _mockPoolNative((call) {
        switch (call.method) {
          case 'needsMigration':
            return false;
          case 'summary':
            return {'groups_count': 0, 'accounts_count': 0};
          case 'initialNetwork' || 'pool.snapshot':
            return null;
          case 'pool.hasSeed':
            return true;
          case 'pool.localPlatforms':
            return ['shop'];
          case 'pool.list':
            return [];
          case 'pool.seedSummaries' || 'pool.exportMnemonic':
            final args = (call.arguments as Map).cast<String, Object?>();
            expect(args['service'], connection.service);
            expect(args['platform'], 'shop');
            if (call.method == 'pool.seedSummaries') {
              summaries++;
              return [
                {'id': active, 'active': 1, 'bsc_next': 0, 'tron_next': 0},
                {
                  'id': historical,
                  'active': 0,
                  'bsc_next': 100,
                  'tron_next': 150,
                },
              ];
            }
            expect(args['authentication_reason'], '显示平台助记词');
            verificationAttempts.add(args['seed_id'] as String);
            if (authenticationError case final code?) {
              throw PlatformException(code: code);
            }
            return _phrase;
          default:
            throw StateError(call.method);
        }
      });
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copies.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final pools = OmniAddressPools(
        vault,
        clientFactory: () => _legacyPoolServer((request) async {
          requests++;
          expect(request.url.pathSegments.last, 'platforms');
          return _platformReply(['shop']);
        }),
      );
      await pools.addProject('Test', connection);
      await start(tester, vault, RpcFixture(), omniAddressPools: pools);
      pools.maintenance.stop();
      await tap(tester, find.text('OmniVault 地址库'));
      await tap(
        tester,
        find.byKey(
          ValueKey(('omni-platform-entry', connection.service, 'shop')),
        ),
      );
      final before = requests;
      final export = find.text('导出平台助记词');
      expect(export, findsNothing);
      await tap(tester, section('操作'));
      expect(summaries, 0);
      await tap(tester, export);
      expect(summaries, 1);
      expect(verificationAttempts, isEmpty);
      await tap(tester, find.text('关闭'));
      expect(verificationAttempts, isEmpty);

      await tap(tester, export);
      await tap(tester, find.textContaining('当前 · '));
      await tap(tester, find.textContaining('历史 · ').last);
      expect(verificationAttempts, isEmpty);
      final verify = find.text('验证身份并显示');
      for (final (code, message) in [
        ('seed_auth_cancelled', null),
        ('seed_auth_failed', '身份验证未通过，请重试。'),
        ('seed_auth_unavailable', '当前无法进行 macOS 身份验证。'),
      ]) {
        authenticationError = code;
        await tap(tester, verify);
        expect(verificationAttempts.last, historical);
        expect(find.textContaining('12. about'), findsNothing);
        expect(find.text('复制助记词'), findsNothing);
        if (message != null) expect(find.text(message), findsOneWidget);
      }
      authenticationError = null;
      await tap(tester, verify);
      expect(verificationAttempts, List.filled(4, historical));
      expect(find.textContaining('12. about'), findsOneWidget);
      expect(copies, isEmpty);
      await tap(tester, find.text('复制助记词'));
      expect(copies, [_phrase]);
      expect(find.text('助记词已复制'), findsOneWidget);
      await tap(tester, find.textContaining('历史 · '));
      await tap(tester, find.textContaining('当前 · ').last);
      expect(find.textContaining('12. about'), findsNothing);
      expect(find.text('复制助记词'), findsNothing);
      await tap(tester, verify);
      expect(verificationAttempts, [...List.filled(4, historical), active]);
      expect(find.textContaining('12. about'), findsOneWidget);
      await tap(tester, find.text('关闭'));
      expect(find.textContaining('12. about'), findsNothing);
      expect(requests, before);
    },
  );

  testWidgets(
    'operations keep backup receipts visible and long paths in details across widths',
    (tester) async {
      _mockPoolNative(
        (call) => switch (call.method) {
          'needsMigration' => false,
          'summary' => _accountSummary(),
          'pool.localPlatforms' => ['uepay'],
          'pool.hasSeed' => true,
          'pool.list' => [],
          _ => null,
        },
      );
      final connection = _connection();
      final store = MapSecretStore({
        WalletVault.appPreferencesKey: jsonEncode({'appearance': 'dark'}),
      });
      final vault = WalletVault(store: store, useMacWalletDatabase: true);
      final pools = OmniAddressPools(
        vault,
        clientFactory: () => MockClient(
          (request) async => deviceReply(
            request.url.path.endsWith('/capabilities')
                ? {
                    'platforms': [
                      {
                        'code': 'uepay',
                        'name': 'UEPAY',
                        'permissions': ['address_pool'],
                      },
                    ],
                  }
                : {'inventory': []},
          ),
        ),
      );
      await pools.addProject('测试环境', connection);
      await start(tester, vault, RpcFixture(), omniAddressPools: pools);
      pools.maintenance.stop();
      String digest(String value) =>
          sha256.convert(utf8.encode(value)).toString();
      final scope = digest('${connection.service}\nuepay');
      final directory =
          '/Users/example/Library/Application Support/OmniVault Backups/$scope';
      final file = 'asterkeel-uepay-$scope-${'a' * 48}.akpool';
      const time = '2026-11-25T08:17:00Z';
      store.values['stone_wallet.v1.omni_refill.$scope'] = jsonEncode({
        'enabled': true,
        'key': 'fixture',
        'salt': 'fixture',
        'directory': directory,
        'preferred_directory': '/Volumes/Example',
        'backup_file': file,
        'backed_up_at': time,
      });
      const s3 = 'stone_wallet.v1.omni_s3';
      store.values['$s3.connection.${digest(connection.service)}'] =
          jsonEncode({
            'endpoint': 'https://storage.example',
            'bucket': 'fixture',
            'prefix': 'wallet',
            'region': 'us-east-1',
            'access': 'fixture',
            'secret': 'fixture',
            'writer': 'test',
            'key': 'fixture',
          });
      final receipt =
          '$s3.${digest('https://storage.example/fixture/wallet\ntest')}.$scope';
      store.values[receipt] = jsonEncode({
        'confirmed': {'time': time},
      });
      await openOmniAccounts(tester);
      final entry = find.byKey(
        ValueKey(('omni-platform-entry', connection.service, 'uepay')),
      );
      await tap(tester, entry);
      await tap(tester, section('操作'));

      final local = find.text('本地加密备份'), cloud = find.text('S3 备份');
      final generate = find.text('手动生成'), sync = find.text('同步与上传');
      final details = find.text('备份详情与恢复说明'),
          path = find.text('$directory/$file');
      expect(find.text('已回读验证'), findsOneWidget);
      expect(find.text('已验证'), findsOneWidget);
      expect(path, findsNothing);
      expect(tester.getTopLeft(cloud).dy, tester.getTopLeft(local).dy);
      expect(tester.getTopLeft(sync).dy, tester.getTopLeft(generate).dy);
      expect(
        tester.getTopLeft(sync).dx,
        greaterThan(tester.getTopLeft(generate).dx),
      );

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(cloud).dy,
        greaterThan(tester.getTopLeft(local).dy),
      );
      expect(
        tester.getTopLeft(sync).dy,
        greaterThan(tester.getTopLeft(generate).dy),
      );
      await tap(tester, details);
      expect(path, findsOneWidget);
      expect(tester.getSize(path).width, lessThan(390));
      expect(tester.takeException(), isNull);
      await tap(tester, details);
      expect(path, findsNothing);
      await tap(tester, find.byType(BackButton).last);
      store.values[receipt] = jsonEncode({
        'confirmed': {'time': time},
        'needs_confirmation': true,
      });
      await tap(tester, entry);
      await tap(tester, section('操作'));
      expect(find.text('待验证'), findsOneWidget);
      expect(find.textContaining('上次验证备份'), findsOneWidget);
      expect(find.text('已回读验证'), findsNothing);
    },
  );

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
        unverified: deriveOmniPoolAddresses(_phrase, 'tron', 4, 1).single,
      };
      Map<String, Object?> publicAddress(String id) => {
        'chain': chains[id],
        'address': addresses[id],
        'wallet_id': walletId,
      };
      var backupVerified = false;
      var hideTronReceipt = true;
      var syncs = 0;
      String? savedSnapshot;
      final attempts = <String>[];
      final accepted = <String, Map<String, Object?>>{};
      final logRuns = <Map<String, Object?>>[];
      final logEvents = <int, List<String>>{};
      _mockPoolNative((call) {
        if (call.method == 'pool.localPlatforms') return ['shop'];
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
          case 'initialNetwork':
            return null;
          case 'pool.snapshot':
            return savedSnapshot;
          case 'pool.saveSnapshot':
            savedSnapshot = args['payload'] as String;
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
            expect(id, isIn([bsc, tron, unverified]));
            expect(uploaded, isNot(contains(id)));
            return {
              'backed_up': id == unverified ? 0 : 1,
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
        clientFactory: () => _legacyPoolServer((request) async {
          final route = request.url.pathSegments.last;
          if (route == 'platforms') return _platformReply(['shop', 'other']);
          if (request.method == 'GET') {
            expect(request.url.queryParameters['platform'], 'shop');
          }
          switch (route) {
            case 'batches':
              if (request.method == 'GET') {
                final id = request.url.queryParameters['id'];
                final stored = id == tron && hideTronReceipt
                    ? null
                    : accepted[id];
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
              if (id == bsc || id == tron) {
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
              final query = request.url.queryParameters;
              final after = query['after'];
              if (query['chain'] == 'tron') {
                expect(after, isNull);
                return reply({
                  'addresses': [
                    {
                      'chain': 'tron',
                      'address': addresses[tron],
                      'state': 'allocated',
                      'kind': 'collection_order',
                      'owner': 'fixture-order',
                      'batch_id': 'fixture-tron-batch',
                      'platform': 'shop',
                    },
                  ],
                  'next': '',
                });
              }
              final first = '0x${'0' * 39}1';
              if (after != null) expect(after, first);
              return reply({
                'addresses': [
                  {
                    'chain': 'bsc',
                    'address': after == null ? first : '0x${'0' * 39}2',
                    'state': 'available',
                  },
                ],
                'next': after == null ? first : '',
              });
            default:
              throw StateError(route);
          }
        }),
      );
      await pools.addProject('Test', connection);
      await start(tester, vault, RpcFixture(), omniAddressPools: pools);
      pools.maintenance.stop();
      await tap(tester, find.text('OmniVault 地址库'));
      await tap(
        tester,
        find.byKey(
          ValueKey(('omni-platform-entry', connection.service, 'shop')),
        ),
      );
      final uploadAll = find.textContaining('上传全部待上传批次');
      expect(find.text('同步日志'), findsOneWidget);
      expect(find.text('本地批次'), findsOneWidget);
      expect(find.text('保存本地加密备份'), findsNothing);
      expect(find.text('立即检查'), findsNothing);
      expect(find.text('同步库存和地址'), findsNothing);
      expect(find.text('前往备份'), findsNothing);
      tester.view.physicalSize = const Size(390, 800);
      await tester.pumpAndSettle();
      await tap(tester, find.text('本地批次'));
      await tap(tester, find.text('前往备份'));
      final backupButton = find.text('保存本地加密备份');
      expect(backupButton.hitTestable(), findsOneWidget);
      await tester.tap(backupButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('备份口令（至少 12 个字符）'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '取消'));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();
      expect(find.text('同步日志'), findsNothing);
      expect(find.text('本地批次'), findsNothing);
      expect(find.text('生成地址'), findsOneWidget);
      expect(find.text('立即检查'), findsOneWidget);
      expect(find.textContaining('上传仅发送公开地址'), findsOneWidget);
      expect(find.text('保存本地加密备份'), findsOneWidget);
      expect(uploadAll, findsNothing);
      backupVerified = true;
      await tap(tester, find.text('同步库存和地址'));
      expect(syncs, 1);
      expect(find.text('库存和地址已同步。'), findsOneWidget);
      expect(find.text('上传全部待上传批次（2）'), findsOneWidget);
      await tap(tester, section('查看'));
      await tap(tester, find.text('地址'));
      expect(uploadAll, findsNothing);
      final tronMetric = find.byKey(
        const ValueKey(('omni-chain-metric', 'tron')),
      );
      await tap(tester, tronMetric);
      final tronRow = find.byKey(
        ValueKey(('omni-address-row', 'TRON', addresses[tron]!)),
      );
      final bscRow = find.byKey(
        ValueKey(('omni-address-row', 'BSC', '0x${'0' * 39}1')),
      );
      expect(tronRow, findsOneWidget);
      expect(bscRow, findsNothing);
      await tap(tester, tronMetric);
      expect(bscRow, findsOneWidget);
      final search = find.byKey(const ValueKey('omni-address-search'));
      await tester.enterText(search, 'fixture-tron-batch');
      await tester.pumpAndSettle();
      await tap(tester, section('操作'));
      expect(search, findsNothing);
      await tap(tester, section('查看'));
      expect(tronRow, findsOneWidget);
      expect(bscRow, findsNothing);
      tester.view.physicalSize = const Size(390, 800);
      await tester.pumpAndSettle();
      await tap(tester, section('操作'));
      expect(find.text('备份与助记词'), findsOneWidget);
      expect(tronRow, findsNothing);
      await tap(tester, section('查看'));
      await tap(tester, tronRow);
      expect(find.text('批次 ID fixture-tron-batch'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('清空搜索'));
      expect(bscRow, findsOneWidget);
      await tap(tester, find.text('本地批次'));
      final bscBatch = find.byKey(ValueKey(('omni-batch-row', bsc)));
      expect(find.text('上传'), findsNothing);
      await tap(tester, find.byTooltip('下一页'));
      await tap(tester, section('操作'));
      await tap(tester, section('查看'));
      expect(find.text('第 21–22 条，共 22 条'), findsOneWidget);
      await tap(tester, find.byTooltip('上一页'));
      await tap(
        tester,
        find.descendant(of: bscBatch, matching: find.text('查看地址')),
      );
      expect(find.text('批次 ID $bsc'), findsOneWidget);
      expect(find.text(addresses[bsc]!), findsOneWidget);
      expect(find.text(_phrase), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tap(tester, section('操作'));
      await tap(tester, find.text('逐个上传批次'));
      final bscUpload = find.byKey(ValueKey(('omni-upload-row', bsc)));
      expect(
        find.descendant(of: bscUpload, matching: find.text('上传')),
        findsOneWidget,
      );
      expect(find.text('查看地址'), findsNothing);
      await tap(tester, uploadAll);
      expect(attempts, [bsc, tron]);
      expect(find.text('已确认上传 1/2 个批次。'), findsOneWidget);
      expect(find.text('失败步骤 · 核对原批次是否已入库'), findsOneWidget);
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

      hideTronReceipt = false;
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
      final post = responses.singleWhere((event) => event['method'] == 'POST');
      expect(post['request_id'], isA<String>());
      expect(post['elapsed_ms'], isA<int>());
      expect(post['timeout_ms'], 90000);
      expect(post['error_code'], 'timeout');
      expect(responses.last['method'], 'GET');
      expect(responses.last['request_id'], isNot(post['request_id']));
      final allLogText = logEvents.values.expand((events) => events).join('\n');
      expect(allLogText, isNot(contains(_phrase)));
      expect(allLogText, isNot(contains('synthetic-private-key-marker')));
      expect(allLogText, isNot(contains(addresses[tron]!)));
      expect(allLogText, isNot(contains('X-Vault-Signature')));

      await tap(tester, section('查看'));
      expect(find.text('本地批次'), findsOneWidget);
      expect(find.byKey(ValueKey(('omni-batch-row', bsc))), findsOneWidget);
      await tap(tester, find.text('同步日志'));
      expect(find.text('同步库存和地址 · 成功'), findsWidgets);
      await tap(tester, find.text('上传 · 失败'));
      expect(find.text('批次 ID $tron'), findsOneWidget);
      expect(find.text('等待 OmniVault 响应超时。'), findsOneWidget);
      expect(find.textContaining('HTTP 404'), findsWidgets);
      expect(find.text('复制日志'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Simulate a restored local queue with one lost receipt and one unsent batch.
      uploaded.removeAll([bsc, tron]);
      accepted.remove(bsc);
      await tap(tester, section('操作'));
      await tap(tester, find.text('检查待续传批次'));
      expect(find.text('已确认入库 1 批 · 可续传 1 批 · 待备份 1 批'), findsOneWidget);
      expect(attempts, [bsc, tron]);
      expect(uploaded, contains(tron));
      expect(uploaded, isNot(contains(bsc)));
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

  test('directory refresh keeps locally removed platforms hidden', () async {
    final connection = _connection();
    final store = MapSecretStore({
      'stone_wallet.v1.omni_projects': jsonEncode({
        'version': 1,
        'projects': [
          OmniPoolProject(
            connection: connection,
            name: 'Test',
            removedPlatforms: const {'shop'},
          ),
        ],
      }),
    });
    _mockPoolNative((_) => null);
    final pools = OmniAddressPools(
      WalletVault(store: store, useMacWalletDatabase: true),
      clientFactory: () =>
          _legacyPoolServer((_) async => _platformReply(['shop', 'retained'])),
    );
    final updated = await pools.refreshProject((await pools.projects()).single);
    expect(updated.platforms.map((entry) => entry.code), ['retained']);
    expect((await pools.projects()).single.removedPlatforms, {'shop'});
  });

  test('signed response binds request, exact path, status and body', () async {
    final connection = _connection();
    const id = 'aabb';
    const time = '500';
    const contents = '{"platforms":[]}';
    final observed = <String>[];
    var valid = true;
    var status = 200;
    var responseBody = contents;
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
          responseBody,
          status,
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
    status = 400;
    responseBody = '{"error":"address already in inventory"}';
    await expectLater(
      client.request('POST', 'batches', payload: {'id': 'fixture'}),
      throwsA(
        isA<AddressPoolException>().having((e) => e.code, 'code', 'signature'),
      ),
    );
    valid = true;
    await expectLater(
      client.request('POST', 'batches', payload: {'id': 'fixture'}),
      throwsA(
        isA<AddressPoolException>().having(
          (e) => e.code,
          'code',
          'address_in_inventory',
        ),
      ),
    );
  });

  test(
    'presence sends only a monitoring heartbeat and checks the reply',
    () async {
      const body = '{"state":"monitoring","error_code":""}';
      var reply = '{"state":"monitoring","server_time":"2026-12-01T00:00:00Z"}';
      var signed = true;
      final client = OmniPoolClient(
        _connection(),
        deviceKey: 'device-key',
        sign: (message) async {
          final fields = utf8.decode(message).split('\n');
          expect(fields[4], 'POST');
          expect(fields[5], '/internal/v2/vault/health?platform=shop+%2B');
          expect(fields[6], sha256.convert(utf8.encode(body)).toString());
          return Uint8List(1);
        },
        verify: (_, _, _) async => signed,
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/internal/v2/vault/health');
          expect(request.url.queryParameters, {'platform': 'shop +'});
          expect(request.body, body);
          return http.Response(
            reply,
            200,
            headers: {'x-vault-signature': 'AA=='},
          );
        }),
      );
      addTearDown(client.close);
      await client.monitorPresence('shop +');
      reply = '{"state":"recorded"}';
      await client.monitorPresence('shop +');
      reply = '{"state":"ready","server_time":"2026-12-01T00:00:00Z"}';
      await expectLater(
        client.monitorPresence('shop +'),
        throwsA(
          isA<AddressPoolException>().having(
            (error) => error.code,
            'code',
            'health_heartbeat',
          ),
        ),
      );
      signed = false;
      await expectLater(
        client.monitorPresence('shop +'),
        throwsA(
          isA<AddressPoolException>().having(
            (error) => error.code,
            'code',
            'signature',
          ),
        ),
      );
    },
  );

  test('temporary read failures retry with a fresh request ID', () async {
    final ids = <String>[];
    final client = OmniPoolClient(
      _connection(),
      deviceKey: 'device-key',
      sign: (_) async => Uint8List(1),
      verify: (_, _, _) async => true,
      client: MockClient((request) async {
        ids.add(request.headers['X-Vault-Request']!);
        return ids.length == 1
            ? http.Response('gateway unavailable', 503)
            : _platformReply(['shop']);
      }),
    );
    addTearDown(client.close);
    final result = await client.read('platforms');
    expect((result['platforms'] as List).single['code'], 'shop');
    expect(ids.toSet(), hasLength(2));
  });

  test(
    'unsigned status aids diagnosis without trusting unsigned outcomes',
    () async {
      int status = 401;
      String? proof;
      var verified = 0;
      final client = OmniPoolClient(
        _connection(),
        deviceKey: 'device-key',
        sign: (_) async => Uint8List(1),
        verify: (_, _, _) async {
          verified++;
          return true;
        },
        client: MockClient((request) async {
          expect(request.followRedirects, false);
          return http.Response(
            '{"error":"BATCH_NOT_FOUND"}',
            status,
            headers: {'X-Vault-Signature': ?proof},
          );
        }),
      );
      addTearDown(client.close);
      for (final (httpStatus, expected) in [
        (401, 'device_auth'),
        (403, 'signature'),
        (404, 'endpoint'),
        (302, 'redirect'),
        (503, 'service_unavailable'),
      ]) {
        status = httpStatus;
        await expectLater(
          client.request('GET', 'batches'),
          throwsA(
            isA<AddressPoolException>()
                .having((error) => error.code, 'code', expected)
                .having((error) => error.httpStatus, 'status', httpStatus),
          ),
        );
      }
      status = 404;
      proof = 'invalid%';
      await expectLater(
        client.request('GET', 'batches'),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'signature',
          ),
        ),
      );
      expect(verified, 0);
      proof = 'Cg==';
      await expectLater(
        client.request('GET', 'batches'),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'batch_missing',
          ),
        ),
      );
      expect(verified, 1);
    },
  );

  test(
    'POST authentication signs the sent body and binds the receipt to the request signature',
    () async {
      final messages = <String>[];
      final id = 'f' * 48;
      final at = DateTime.utc(2026, 11, 21);
      final client = OmniPoolClient(
        _connection(),
        deviceKey: 'device-key',
        clock: () => at,
        requestId: () => id,
        sign: (message) async {
          messages.add(utf8.decode(message));
          return Uint8List.fromList([1, 2, 3]);
        },
        verify: (_, message, _) async {
          messages.add(utf8.decode(message));
          return true;
        },
        client: MockClient((request) async {
          expect(request.headers['X-Vault-Version'], '1');
          expect(request.headers['X-Vault-Signature'], 'AQID');
          expect(request.headers['X-Vault-Time'], '1795219200');
          expect(request.url.path, '/internal/v2/vault/refill');
          expect(request.url.query, 'platform=demo+%2B');
          expect(request.body, '{"chain":"bsc"}');
          return http.Response(
            ' { "job": null }\n',
            200,
            headers: {'X-Vault-Signature': 'Cg=='},
          );
        }),
      );
      addTearDown(client.close);
      await client.request(
        'POST',
        'refill',
        query: {'platform': 'demo +'},
        payload: {'chain': 'bsc'},
      );
      String digest(String value) =>
          sha256.convert(utf8.encode(value)).toString();
      String canonical(String body) => [
        'omnivault-vault-request',
        '1',
        'device',
        'device-key',
        'POST',
        '/internal/v2/vault/refill?platform=demo+%2B',
        digest(body),
        '1795219200',
        id,
      ].join('\n');
      expect(messages, [
        canonical('{"chain":"bsc"}'),
        [
          'omnivault-vault-response',
          '1',
          id,
          digest('${canonical('')}AQID'),
          '200',
          digest(' { "job": null }\n'),
        ].join('\n'),
      ]);
    },
  );

  testWidgets('a valid upload receipt can arrive after 35 seconds', (
    tester,
  ) async {
    final client = OmniPoolClient(
      _connection(),
      deviceKey: 'device-key',
      sign: (_) async => Uint8List(1),
      verify: (_, _, _) async => true,
      client: MockClient((request) async {
        await Future<void>.delayed(const Duration(seconds: 35));
        return http.Response(
          '{"id":"fixture"}',
          200,
          headers: {'x-vault-signature': 'Cg=='},
        );
      }),
    );
    addTearDown(client.close);
    final receipt = client.request(
      'POST',
      'batches',
      payload: {'id': 'fixture'},
    );
    final checked = expectLater(receipt, completion({'id': 'fixture'}));
    await tester.pump();
    await tester.pump(const Duration(seconds: 35));
    await checked;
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
          case 'pool.removalPlan':
            return {
              'revision': 'unchanged',
              'platforms': [
                {'code': 'shop', 'seeds': 1, 'addresses': 2},
              ],
            };
          case 'pool.beginBackupAccess':
            return {'path': directory.path, 'token': 'test-directory'};
          case 'pool.removeScope':
            expect(args, {
              'service': connection.service,
              'platform': 'shop',
              'revision': 'unchanged',
            });
            expect(
              directory
                  .listSync(recursive: true)
                  .whereType<File>()
                  .where((file) => file.path.endsWith('.akpool')),
              hasLength(2),
            );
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
      final pools = OmniAddressPools(
        WalletVault(store: MapSecretStore({}), useMacWalletDatabase: true),
      );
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
      final plan = await pools.prepareRemoval(
        OmniPoolProject(
          connection: connection,
          name: 'Test',
          platforms: const [OmniPoolPlatform('shop', 'Shop')],
        ),
        platform: 'shop',
      );
      expect(plan.addressCount, 2);
      await expectLater(
        pools.remove(
          plan,
          keepAssets: true,
          approval: null,
          backupDirectory: directory,
          passphrase: 'too short',
        ),
        throwsA(isA<AddressPoolException>()),
      );
      expect(calls, isNot(contains('pool.removeScope')));
      final saved = await pools.remove(
        plan,
        keepAssets: true,
        approval: null,
        backupDirectory: directory,
        passphrase: _password,
      );
      final protectedCopy = saved!.listSync().whereType<File>().single;
      expect(
        latin1.decode(await protectedCopy.readAsBytes()),
        isNot(contains(_phrase)),
      );
      await pools.restore(connection, 'shop', protectedCopy, _password);
      expect(restored!['batches'], hasLength(2));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
