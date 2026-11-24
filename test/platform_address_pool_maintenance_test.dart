import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stone_wallet/wallet_core.dart';

import 'widget_test.dart' show MapSecretStore;

const phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
const password = 'automatic backup password for tests';
const channel = MethodChannel('asterkeel/wallet_database');

OmniPoolConnection connection() {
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
    'https://pool.example',
    'device',
    '-----BEGIN PUBLIC KEY-----\n${base64.encode(der)}\n-----END PUBLIC KEY-----',
    sha256.convert(der).toString(),
  );
}

class Fixture {
  final c = connection();
  final store = MapSecretStore({});
  final batches = <String, Map<String, Object?>>{};
  final remote = <String, Map<String, Object?>>{};
  final heartbeats = <Map<String, Object?>>[];
  final requests = <String>[];
  final seedID = 'a' * 48;
  int next = 0, generated = 0;
  bool dropReceipt = false;
  bool badLease = false;
  late final Directory directory;
  late final OmniAddressPools pools;
  Map<String, Object?>? lease;
  Map<Object?, Object?>? restored;
  String? snapshot;
  int openScopes = 0;
  bool denyBackupAccess = false, missingAfterAccess = false;
  final receivedBookmarks = <Object?>[];

  Future<void> setup() async {
    directory = await Directory.systemTemp.createTemp('asterkeel-refill-');
    addTearDown(() async {
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = (call.arguments as Map?)?.cast<String, Object?>() ?? {};
          switch (call.method) {
            case 'pool.beginBackupAccess':
              receivedBookmarks.add(args['bookmark']);
              if (denyBackupAccess ||
                  !await Directory(args['directory'] as String).exists()) {
                throw PlatformException(code: 'backup_directory');
              }
              openScopes++;
              return {
                'token': 'scope-$openScopes',
                'path': missingAfterAccess
                    ? '${args['directory']}/unmounted'
                    : args['directory'],
                'bookmark': 'renewed-bookmark',
              };
            case 'pool.endBackupAccess':
              openScopes--;
              return null;
            case 'pool.device':
            case 'pool.sign':
              return Uint8List.fromList([1, 2, 3]);
            case 'pool.verify':
              return true;
            case 'pool.snapshot':
              return snapshot;
            case 'pool.saveSnapshot':
              snapshot = args['payload'] as String;
              return null;
            case 'pool.hasSeed':
              return true;
            case 'pool.logStart':
              return 1;
            case 'pool.logEvent':
            case 'pool.logFinish':
              return null;
            case 'pool.active':
              return {
                'id': seedID,
                'mnemonic': phrase,
                'bsc_next': next,
                'tron_next': 0,
              };
            case 'pool.generate':
              expect(args['first_index'], next);
              final id = args['id'] as String;
              expect(batches.containsKey(id), false);
              batches[id] = {...args, 'backed_up': 0, 'uploaded': 0};
              next += args['count'] as int;
              generated++;
              return null;
            case 'pool.list':
              return [
                for (final b in batches.values)
                  {...b, 'address_count': b['count']},
              ];
            case 'pool.batch':
              return batches[args['id']];
            case 'pool.backup':
              return {
                'seeds': [
                  {
                    'id': seedID,
                    'mnemonic': phrase,
                    'identity': sha256.convert(utf8.encode(phrase)).toString(),
                    'bsc_next': next,
                    'tron_next': 0,
                  },
                ],
                'batches': [
                  for (final b in batches.values)
                    {
                      for (final key in [
                        'id',
                        'seed',
                        'chain',
                        'first_index',
                        'payload',
                      ])
                        key: b[key],
                    },
                ],
              };
            case 'pool.markBackedUp':
            case 'pool.markUploaded':
              final key = call.method == 'pool.markBackedUp'
                  ? 'backed_up'
                  : 'uploaded';
              for (final item in (args['ids'] as List).cast<Map>()) {
                batches[item['id']]![key] = 1;
              }
              return null;
            case 'pool.restore':
              restored = args;
              return null;
            default:
              throw StateError('Unexpected native operation: ${call.method}');
          }
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    await store.write(
      'stone_wallet.v1.omni_projects',
      jsonEncode({
        'version': 1,
        'projects': [
          OmniPoolProject(
            connection: c,
            name: 'Pool',
            platforms: const [OmniPoolPlatform('shop', 'Shop')],
          ).toJson(),
        ],
      }),
    );
    pools = OmniAddressPools(
      WalletVault(store: store, useMacWalletDatabase: true),
      clientFactory: () => MockClient(server),
    );
    addTearDown(pools.maintenance.stop);
  }

  http.Response reply(Map<String, Object?> data, [int status = 200]) =>
      http.Response(
        jsonEncode(data),
        status,
        headers: {'x-vault-signature': 'Cg=='},
      );

  Future<http.Response> server(http.Request request) async {
    requests.add('${request.method} ${request.url.path}');
    expect(request.body.contains(phrase), false);
    expect(request.body.contains(password), false);
    final path = request.url.path.split('/').last;
    if (path == 'platforms') {
      return reply({
        'platforms': [
          {'code': 'shop', 'name': 'Shop'},
        ],
      });
    }
    if (path == 'health') {
      if (request.method == 'POST') {
        heartbeats.add(
          (jsonDecode(request.body) as Map).cast<String, Object?>(),
        );
        return reply({'state': 'recorded'});
      }
      return reply({
        'inventory': [
          {
            'chain': 'bsc',
            'available': remote.values.fold<int>(
              0,
              (n, b) => n + (b['addresses'] as List).length,
            ),
            'allocated': 0,
            'threshold': 1,
          },
          {'chain': 'tron', 'available': 0, 'allocated': 0, 'threshold': 1},
        ],
        'policies': [
          {'chain': 'bsc', 'enabled': true, 'check_interval_seconds': 30},
          {'chain': 'tron', 'enabled': false, 'check_interval_seconds': 30},
        ],
      });
    }
    if (path == 'refill') {
      if (heartbeats.last['state'] != 'ready') return reply({'job': null});
      final count = remote.values.fold<int>(
        0,
        (n, b) => n + (b['addresses'] as List).length,
      );
      if (count >= 3) return reply({'job': null});
      lease ??= {
        'id': 'refill-${(remote.isEmpty ? '1' : '2') * 48}',
        'device': badLease ? 'another-device' : 'device',
        'platform': 'shop',
        'chain': 'bsc',
        'quantity': remote.isEmpty ? 2 : 1,
        'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900,
      };
      return reply({'job': lease});
    }
    if (path == 'batches') {
      if (request.method == 'GET') {
        final found = remote[request.url.queryParameters['id']];
        return found == null
            ? reply({'error': 'BATCH_NOT_FOUND'}, 404)
            : reply(found);
      }
      final body = (jsonDecode(request.body) as Map).cast<String, Object?>();
      final id = body['id'] as String;
      expect(
        batches[id]!['backed_up'],
        1,
        reason: 'Unverified backup bypassed',
      );
      expect(directory.listSync().whereType<File>(), isNotEmpty);
      expect(body.keys.toSet(), {'id', 'platform', 'addresses'});
      remote[id] = body;
      lease = null;
      if (dropReceipt) {
        dropReceipt = false;
        return reply({'error': 'service unavailable'}, 503);
      }
      return reply({'id': id});
    }
    if (path == 'fail') {
      lease = null;
      return reply({'state': 'recorded'});
    }
    throw StateError('Unexpected request ${request.method} ${request.url}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'configured wallet monitors without generating when automatic refill is disabled',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.checkNow(force: true);
      expect(f.heartbeats.last['state'], 'monitoring');
      expect(f.generated, 0);
      expect(f.requests.any((x) => x.endsWith('/refill')), false);
    },
  );
  test(
    'automatic refill verifies password-restorable backups and resumes a lost receipt without deriving twice',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        passphrase: password,
      );
      expect(f.store.values.values.any((x) => x.contains(password)), false);
      f.dropReceipt = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 1);
      expect(f.remote.length, 1);
      expect(f.batches.values.first['uploaded'], 0);
      // New controller simulates app restart while retaining durable native/keychain data.
      f.pools.maintenance.stop();
      final next = OmniPoolAutomaticMaintenance(f.pools);
      addTearDown(next.stop);
      await next.checkNow(force: true);
      expect(f.generated, 2);
      expect(f.next, 3);
      expect(f.remote.length, 2);
      expect(f.batches.values.every((b) => b['uploaded'] == 1), true);
      final files = f.directory.listSync().whereType<File>().toList();
      expect(files.length, 2);
      final latest = files.reduce(
        (a, b) => a.lastModifiedSync().isAfter(b.lastModifiedSync()) ? a : b,
      );
      // The automatic format must still restore using the user's original password.
      await f.pools.restore(f.c, 'shop', latest, password);
      expect((f.restored!['batches'] as List).length, 2);
      expect((await next.settings(f.c, 'shop')).enabled, false);
    },
  );
  test(
    'persisted directory authority is reopened after restart and released after verified backup',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        directoryBookmark: 'selected-bookmark',
        passphrase: password,
      );
      f.pools.maintenance.stop();
      final restarted = OmniPoolAutomaticMaintenance(f.pools);
      addTearDown(restarted.stop);
      await restarted.checkNow(force: true);
      expect(f.receivedBookmarks, contains('selected-bookmark'));
      expect(f.openScopes, 0);
      expect(f.remote, isNotEmpty);
      expect(
        f.store.values.values.any((v) => v.contains('renewed-bookmark')),
        true,
      );
    },
  );
  test(
    'reselecting the directory preserves encryption credentials and retries the original batch',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        passphrase: password,
      );
      f.denyBackupAccess = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.remote, isEmpty);
      expect(f.generated, 1);
      final saved = f.store.values.values
          .map((v) {
            try {
              return jsonDecode(v);
            } catch (_) {
              return null;
            }
          })
          .whereType<Map>()
          .firstWhere((v) => v['key'] != null);
      final key = saved['key'], salt = saved['salt'];
      f.denyBackupAccess = false;
      await f.pools.maintenance.changeBackupDirectory(f.c, 'shop', {
        'path': f.directory.path,
        'bookmark': 'reselected-bookmark',
      });
      final updated = f.store.values.values
          .map((v) {
            try {
              return jsonDecode(v);
            } catch (_) {
              return null;
            }
          })
          .whereType<Map>()
          .firstWhere((v) => v['key'] != null);
      expect(updated['key'], key);
      expect(updated['salt'], salt);
      expect(f.openScopes, 0);
      await f.pools.maintenance.checkNow(force: true);
      expect(f.remote, isNotEmpty);
      expect(f.batches.values.first['uploaded'], 1);
      expect(f.openScopes, 0);
    },
  );
  test(
    'backup verification failures release the directory scope and never upload',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        passphrase: password,
      );
      f.missingAfterAccess = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.openScopes, 0);
      expect(f.remote, isEmpty);
      expect(f.pools.maintenance.status(f.c, 'shop').code, 'backup_required');
    },
  );
  test(
    'unavailable backup folder blocks upload and reports backup health',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        passphrase: password,
      );
      await f.directory.delete(recursive: true);
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 1);
      expect(f.remote, isEmpty);
      expect(f.heartbeats.last, {
        'state': 'backup_required',
        'error_code': 'BACKUP_FAILED',
      });
      expect(f.pools.maintenance.status(f.c, 'shop').code, 'backup_required');
    },
  );
  test(
    'wrong-device task is rejected and stopping cancels future checks',
    () async {
      final f = Fixture();
      await f.setup();
      await f.pools.maintenance.configure(
        f.c,
        'shop',
        enabled: true,
        directory: f.directory.path,
        passphrase: password,
      );
      f.badLease = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 0);
      expect(f.remote, isEmpty);
      expect(f.pools.maintenance.status(f.c, 'shop').code, 'error');
      f.pools.maintenance.stop();
      final count = f.requests.length;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.requests.length, count);
    },
  );
}
