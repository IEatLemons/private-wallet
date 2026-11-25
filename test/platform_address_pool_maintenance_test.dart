import 'dart:async';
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
  Fixture([this.code = 'shop']);
  final String code;
  final extra = <String, Fixture>{};
  bool platformListOffline = false;
  final historicalSeeds = <Map<String, Object?>>[];
  Fixture addPlatform(String name) {
    final value = Fixture(name)
      ..directory = directory
      ..mnemonic = null
      ..policyEnabled = false;
    extra[name] = value;
    return value;
  }

  final c = connection();
  final store = MapSecretStore({});
  final batches = <String, Map<String, Object?>>{};
  final remote = <String, Map<String, Object?>>{};
  final heartbeats = <Map<String, Object?>>[];
  final events = <Map<String, Object?>>[];
  final requests = <String>[];
  final leases = <String, Map<String, Object?>>{};
  String seedID = 'a' * 48;
  String? mnemonic = phrase;
  int next = 0, tronNext = 0, generated = 0, created = 0;
  bool dropReceipt = false;
  bool badLease = false;
  bool hideReceipt = false;
  bool rejectUpload = false;
  bool deferClaim = false;
  bool wrongHealthPlatform = false;
  bool? refillSupported;
  bool policyEnabled = true;
  bool manualSupported = false;
  final businessGrants = <String, List<String>>{};
  final requestedChains = <String>[];
  bool tronEnabled = false;
  bool legacyHeartbeat = false;
  bool failAddressSync = false;
  late final Directory directory;
  late final OmniAddressPools pools;
  Map<Object?, Object?>? restored;
  String? snapshot;

  int openScopes = 0;
  bool denyBackupAccess = false, missingAfterAccess = false;
  final deniedDirectories = <String>{};
  final receivedBookmarks = <Object?>[];
  final s3 = FixtureS3();

  OmniAddressPools reopen() {
    final instance = OmniAddressPools(
      WalletVault(store: store, useMacWalletDatabase: true),
      clientFactory: () => MockClient(server),
      backupClientFactory: () =>
          MockClient((request) async => s3.request(request)),
    );
    addTearDown(instance.maintenance.stop);
    return instance;
  }

  Future<void> enableWithLocalBackup({String? directoryBookmark}) async {
    await pools.maintenance.configureBackup(
      c,
      'shop',
      directory: directory.path,
      directoryBookmark: directoryBookmark,
      passphrase: password,
    );
    await pools.maintenance.configure(c, 'shop', enabled: true);
  }

  Future<void> setup() async {
    directory = await Directory.systemTemp.createTemp('asterkeel-refill-');
    addTearDown(() async {
      if (await directory.exists()) await directory.delete(recursive: true);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = (call.arguments as Map?)?.cast<String, Object?>() ?? {};
          if (call.method == 'pool.localPlatforms') {
            return [
              if (mnemonic != null) code,
              for (final f in extra.values)
                if (f.mnemonic != null) f.code,
            ];
          }
          final target = extra[args['platform']] ?? this;
          return target.native(call, args);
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
    pools = reopen();
  }

  Future<Object?> native(MethodCall call, Map<String, Object?> args) async {
    switch (call.method) {
      case 'pool.backupRevision':
        return '${mnemonic != null}/${batches.length}/$next/$tronNext';
      case 'pool.defaultBackupDirectory':
        try {
          return (await Directory('${directory.path}/managed').create()).path;
        } on FileSystemException {
          throw PlatformException(code: 'backup_directory');
        }
      case 'pool.s3StagingDirectory':
        return (await Directory('${directory.path}/staging').create()).path;
      case 'pool.beginBackupAccess':
        receivedBookmarks.add(args['bookmark']);
        if (denyBackupAccess ||
            deniedDirectories.contains(args['directory']) ||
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
      case 'pool.needsAddressSync':
        return snapshot != null &&
            jsonDecode(snapshot!)['address_sync_pending'] == true;
      case 'pool.saveSnapshot':
        snapshot = args['payload'] as String;
        return null;
      case 'pool.hasSeed':
        return mnemonic != null;
      case 'pool.create':
        expect(mnemonic, isNull);
        mnemonic = args['mnemonic'] as String;
        seedID = args['id'] as String;
        created++;
        return null;
      case 'pool.backupBookmark':
        return Uint8List.fromList(utf8.encode(args['path'] as String));
      case 'pool.openBackupDirectory':
        return {
          'path': utf8.decode(args['bookmark'] as Uint8List),
          'token': 'test-access',
        };
      case 'pool.closeBackupDirectory':
        expect(args['token'], 'test-access');
        return null;
      case 'pool.logStart':
        return 1;
      case 'pool.logEvent':
        events.add(
          (jsonDecode(args['payload'] as String) as Map)
              .cast<String, Object?>(),
        );
        return null;
      case 'pool.logFinish':
        return null;
      case 'pool.active':
        if (mnemonic == null) return null;
        return {
          'id': seedID,
          'mnemonic': mnemonic,
          'bsc_next': next,
          'tron_next': tronNext,
        };
      case 'pool.generate':
        final bsc = args['chain'] == 'bsc';
        expect(args['first_index'], bsc ? next : tronNext);
        final id = args['id'] as String;
        expect(batches.containsKey(id), false);
        batches[id] = {...args, 'backed_up': 0, 'uploaded': 0};
        if (bsc) {
          next += args['count'] as int;
        } else {
          tronNext += args['count'] as int;
        }
        generated++;
        return null;
      case 'pool.list':
        return [
          for (final b in batches.values) {...b, 'address_count': b['count']},
        ];
      case 'pool.batch':
        return batches[args['id']];
      case 'pool.backup':
        return {
          'seeds': [
            ...historicalSeeds,
            {
              'id': seedID,
              'mnemonic': mnemonic!,
              'identity': sha256.convert(utf8.encode(mnemonic!)).toString(),
              'bsc_next': next,
              'tron_next': tronNext,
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
        if (args['sync_addresses'] == true) {
          snapshot = jsonEncode({
            ...(jsonDecode(snapshot!) as Map),
            'address_sync_pending': true,
          });
        }
        return null;
      case 'pool.restore':
        restored = args;
        historicalSeeds
          ..clear()
          ..addAll(
            (args['seeds'] as List).map(
              (s) => Map<String, Object?>.from(s as Map),
            ),
          );
        final active = args['active'] as Map;
        seedID = active['id'] as String;
        mnemonic = active['mnemonic'] as String;
        next = tronNext = 0;
        batches.clear();
        for (final row in (args['batches'] as List).cast<Map>()) {
          batches[row['id'] as String] = {
            ...Map<String, Object?>.from(row),
            'backed_up': 1,
            'uploaded': 0,
            'count': (jsonDecode(row['payload'] as String)['addresses'] as List)
                .length,
            'service': args['service'],
            'platform': args['platform'],
          };
        }
        return null;
      default:
        throw StateError('Unexpected native operation: ${call.method}');
    }
  }

  http.Response reply(Map<String, Object?> data, [int status = 200]) =>
      http.Response(
        jsonEncode(data),
        status,
        headers: {'x-vault-signature': 'Cg=='},
      );

  Future<http.Response> server(http.Request request) async {
    final platform =
        request.url.queryParameters['platform'] ??
        (request.body.isEmpty
            ? null
            : (jsonDecode(request.body) as Map)['platform']);
    if (platform != null && businessGrants.containsKey(platform)) {
      throw StateError('Business-only grant used for pool maintenance');
    }
    if (extra[platform] case final fixture?) return fixture.server(request);
    requests.add('${request.method} ${request.url.path}');
    if (mnemonic case final localPhrase?) {
      expect(request.body.contains(localPhrase), false);
    }
    expect(request.body.contains(password), false);
    final path = request.url.path.split('/').last;
    if (path == 'capabilities' || path == 'platforms') {
      if (platformListOffline) return reply({'error': 'offline'}, 503);
      return reply({
        'platforms': [
          for (final name in [code, ...extra.keys])
            {
              'code': name,
              'name': name,
              if (path == 'capabilities') 'permissions': ['address_pool'],
            },
          if (path == 'capabilities')
            for (final entry in businessGrants.entries)
              {
                'code': entry.key,
                'name': entry.key,
                'permissions': entry.value,
              },
        ],
      });
    }
    if (path == 'health') {
      if (request.method == 'POST') {
        heartbeats.add(
          (jsonDecode(request.body) as Map).cast<String, Object?>(),
        );
        if (legacyHeartbeat) return reply({'state': 'recorded'});
        return reply({
          'state': heartbeats.last['state'],
          'server_time': '2026-11-21T04:00:00Z',
        });
      }
      return reply({
        'platform': wrongHealthPlatform ? 'other' : code,
        'automatic_refill_supported': ?refillSupported,
        if (manualSupported) ...{
          'manual_refill_supported': true,
          'requested_chains': requestedChains,
        },
        if (refillSupported != false) 'lease_seconds': 900,
        'inventory': inventory(),
        'policies': [
          for (final chain in ['bsc', 'tron'])
            {
              'chain': chain,
              'enabled':
                  refillSupported != false &&
                  policyEnabled &&
                  (chain == 'bsc' || tronEnabled),
              if (refillSupported != false) ...{
                'threshold': chain == 'bsc' || tronEnabled ? 1 : 4,
                'target': 3,
                'batch_size': 2,
              },
              'check_interval_seconds': 30,
            },
        ],
      });
    }
    if (path == 'inventory') return reply({'inventory': inventory()});
    if (path == 'addresses') {
      if (failAddressSync) return reply({'error': 'service unavailable'}, 503);
      final chain = request.url.queryParameters['chain'];
      final rows =
          [
            for (final batch in remote.values)
              for (final address in (batch['addresses'] as List).cast<Map>())
                if (address['chain'] == chain)
                  {...address, 'batch_id': batch['id'], 'state': 'available'},
          ]..sort(
            (a, b) =>
                (a['address'] as String).compareTo(b['address'] as String),
          );
      return reply({'addresses': rows, 'next': ''});
    }
    if (path == 'refill') {
      final chain = (jsonDecode(request.body) as Map)['chain'] as String;
      if (deferClaim || heartbeats.last['state'] != 'ready') {
        return reply({
          'job': null,
          'reason': 'wallet_not_ready',
          'poll_after_seconds': 30,
        });
      }
      final count = available(chain);
      if (count >= 3) {
        return reply({
          'job': null,
          'reason': 'target_reached',
          'poll_after_seconds': 30,
        });
      }
      final hadLease = leases.containsKey(chain);
      final idDigit = chain == 'bsc'
          ? (count == 0 ? '1' : '2')
          : (count == 0 ? '3' : '4');
      leases[chain] ??= {
        'id': 'refill-${idDigit * 48}',
        'device': badLease ? 'another-device' : 'device',
        'platform': code,
        'chain': chain,
        'state': 'leased',
        'quantity': count == 0 ? 2 : 1,
        'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 900,
      };
      return reply({
        'job': leases[chain],
        'reason': hadLease ? 'resume' : 'refill',
        'poll_after_seconds': 30,
      });
    }
    if (path == 'batches') {
      if (request.method == 'GET') {
        final found = remote[request.url.queryParameters['id']];
        return found == null || hideReceipt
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
      expect(
        directory
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (file) =>
                  file.path.endsWith('.akpool') &&
                  !file.path.contains('/staging/'),
            ),
        isNotEmpty,
      );
      if (s3.objects.isNotEmpty) {
        expect(s3.confirmedSnapshots, isNotEmpty);
      }
      expect(body.keys.toSet(), {'id', 'platform', 'addresses'});
      final addresses = (body['addresses'] as List).cast<Map>();
      expect(
        addresses.every(
          (row) =>
              row.keys.toSet().length == 3 &&
              row.keys.toSet().containsAll({'chain', 'address', 'wallet_id'}),
        ),
        true,
      );
      if (rejectUpload) return reply({'error': 'audit unavailable'}, 503);
      remote[id] = body;
      leases.remove(addresses.first['chain']);
      if (dropReceipt) {
        dropReceipt = false;
        return reply({'error': 'service unavailable'}, 503);
      }
      return reply({'id': id});
    }
    if (path == 'fail') {
      final id = (jsonDecode(request.body) as Map)['id'];
      leases.removeWhere((_, job) => job['id'] == id);
      return reply({'state': 'recorded'});
    }
    throw StateError('Unexpected request ${request.method} ${request.url}');
  }

  int available(String chain) => remote.values.fold<int>(
    0,
    (n, b) =>
        n +
        (b['addresses'] as List).where((row) => row['chain'] == chain).length,
  );

  List<Map<String, Object?>> inventory() => [
    for (final chain in ['bsc', 'tron'])
      {
        'chain': chain,
        'available': available(chain),
        'allocated': 0,
        'threshold': 1,
      },
  ];
}

class FixtureS3 {
  final objects = <String, Uint8List>{};
  final snapshotPuts = <String>[];
  final confirmedSnapshots = <String>{};
  bool deny = false, corruptRead = false, loseMarkerResponse = false;

  OmniPoolS3Target get target => OmniPoolS3Target(
    endpoint: 'http://127.0.0.1:9000',
    bucket: 'wallet-backups',
    prefix: 'test',
    accessKey: 'test-access',
    secretKey: 'mock-secret-for-s3',
  );

  http.Response request(http.Request request) {
    expect(request.url.host, '127.0.0.1');
    expect(
      request.headers['authorization'],
      startsWith('AWS4-HMAC-SHA256 Credential=test-access/'),
    );
    expect(
      request.headers.values.join(' '),
      isNot(contains('mock-secret-for-s3')),
    );
    if (deny) return http.Response('', 403);
    final path = request.url.path;
    if (request.url.queryParameters['list-type'] == '2') {
      final prefix = '/wallet-backups/${request.url.queryParameters['prefix']}';
      return http.Response(
        '<ListBucketResult><IsTruncated>false</IsTruncated>'
        '${objects.keys.where((path) => path.startsWith(prefix)).map((path) => '<Contents><Key>${path.substring('/wallet-backups/'.length)}</Key></Contents>').join()}'
        '</ListBucketResult>',
        200,
      );
    }
    if (request.method == 'PUT') {
      final digest = sha256.convert(request.bodyBytes).toString();
      expect(request.headers['x-amz-content-sha256'], digest);
      expect(latin1.decode(request.bodyBytes), isNot(contains(phrase)));
      if (path.contains('/v1/') && path.endsWith('.akpool')) {
        snapshotPuts.add(digest);
      }
      objects[path] = request.bodyBytes;
      if (path.endsWith('.json') && loseMarkerResponse) {
        loseMarkerResponse = false;
        return http.Response('', 503);
      }
      return http.Response('', 200);
    }
    final data = objects[path];
    if (data == null) return http.Response('', 404);
    if (path.endsWith('.akpool') && corruptRead) {
      final bytes = Uint8List.fromList(data);
      bytes[bytes.length - 1] ^= 1;
      return http.Response.bytes(bytes, 200);
    }
    if (path.endsWith('.json')) {
      confirmedSnapshots.add(jsonDecode(utf8.decode(data))['sha256'] as String);
    }
    return http.Response.bytes(data, 200);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'existing connection discovers an upstream opening and fills only the requested wallet after verified backups',
    () async {
      final f = Fixture()
        ..manualSupported = true
        ..policyEnabled = false;
      await f.setup();
      await f.enableWithLocalBackup();
      await f.pools.s3Backups.connect(
        f.s3.target,
        connection: f.c,
        recoveryKey: f.pools.s3Backups.newRecoveryKey(),
      );
      var now = DateTime.now();
      final m = OmniPoolAutomaticMaintenance(f.pools, clock: () => now);
      addTearDown(m.stop);
      await m.checkNow();
      expect(m.status(f.c, f.code).code, 'awaiting_preparation');
      f.businessGrants['reports'] = ['deposits.read'];
      final opened = f.addPlatform('merchant')..manualSupported = true;
      opened.requestedChains.addAll(['bsc', 'tron']);
      now = now.add(const Duration(seconds: 61));
      await m.checkNow();
      final project = (await f.pools.projects()).single;
      expect(project.businessPlatforms.single.code, 'reports');
      expect(project.platforms.map((p) => p.code), ['shop', 'merchant']);
      expect(f.generated, 0);
      expect(opened.created, 1);
      expect(opened.available('bsc'), 2);
      expect(opened.available('tron'), 2);
      expect(
        opened.batches.values.every(
          (b) => b['backed_up'] == 1 && b['uploaded'] == 1,
        ),
        true,
      );
      expect(
        (await f.pools.s3Backups.status(f.c, opened.code))!.pending,
        false,
      );
      opened.requestedChains.clear();
      now = now.add(const Duration(seconds: 5));
      await m.checkNow();
      expect(opened.generated, 2);
      expect(m.status(f.c, opened.code).code, 'awaiting_preparation');
    },
  );
  test(
    'manual preparation is negotiated and bypasses disabled daily refill policies',
    () async {
      final f = Fixture()
        ..manualSupported = true
        ..policyEnabled = false;
      f.requestedChains.add('bsc');
      await f.setup();
      await f.enableWithLocalBackup();
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 1);
      expect(f.available('bsc'), 2);
      expect(f.heartbeats.last['client_capabilities'], {
        'version': 1,
        'manual_refill': true,
        'generate_backup_upload': true,
        'chains': ['bsc', 'tron'],
      });
      expect(
        f.batches.values.every(
          (b) => b['backed_up'] == 1 && b['uploaded'] == 1,
        ),
        true,
      );
    },
  );
  test('manual requests cannot bypass local backup consent', () async {
    final f = Fixture()
      ..manualSupported = true
      ..policyEnabled = false;
    f.requestedChains.add('bsc');
    await f.setup();
    await f.pools.maintenance.checkNow(force: true);
    expect(f.generated, 0);
    expect(f.heartbeats.last['state'], 'monitoring');
  });
  test(
    'startup adopts enabled legacy refill and fills empty BSC and TRON pools when the old folder is inaccessible',
    () async {
      final f = Fixture()
        ..mnemonic = null
        ..tronEnabled = true
        ..refillSupported = true;
      await f.setup();
      await f.enableWithLocalBackup(directoryBookmark: 'old-grant');
      await f.pools.s3Backups.connect(
        f.s3.target,
        connection: f.c,
        recoveryKey: f.pools.s3Backups.newRecoveryKey(),
      );
      f.deniedDirectories.add(f.directory.path);
      final fresh = f.addPlatform('new-shop')..policyEnabled = true;
      final upgraded = f.reopen();
      final m = upgraded.maintenance;
      final filled = Completer<void>();
      m.addListener(() {
        if (!filled.isCompleted && fresh.available('bsc') > 0) {
          filled.complete();
        }
      });
      m.start();
      await filled.future.timeout(const Duration(seconds: 14));
      await m.checkNow();
      final project = (await upgraded.projects()).single;
      final settings = await m.connectionSettings(project);
      expect(settings.enabled && settings.managed, true);
      expect(settings.preferredDirectory, f.directory.path);
      expect(f.available('bsc'), 2);
      expect(f.available('tron'), 2);
      expect(fresh.created, 1);
      expect(f.created, 1);
      expect(f.s3.confirmedSnapshots, isNotEmpty);
      expect(
        f.events.map((e) => e['type']),
        contains('automatic_backup_fallback'),
      );
      expect(
        Directory(settings.directory).listSync().whereType<File>(),
        hasLength(2),
      );
      expect((await m.connectionReport(project)).verified, 2);
      f.deniedDirectories.clear();
      f.policyEnabled = false;
      fresh.policyEnabled = false;
      await m.checkNow(force: true);
      final resumed = await m.connectionSettings(project);
      expect(resumed.preferredDirectory, isNull);
      expect(resumed.directory, f.directory.path);
      expect(f.directory.listSync().whereType<File>(), hasLength(2));
      expect(f.created, 1);
      expect(f.generated, 2);
      expect(f.openScopes, 0);
    },
  );
  test(
    'an inaccessible known wallet backup never causes a replacement seed, and a saved pause survives upgrade',
    () async {
      final f = Fixture();
      await f.setup();
      await f.enableWithLocalBackup();
      f.deniedDirectories.add(f.directory.path);
      f.mnemonic = null;
      final m = f.reopen().maintenance;
      await m.checkNow();
      expect(m.status(f.c, f.code).errorCode, 'history_directory');
      expect(f.created, 0);
      expect(f.remote, isEmpty);
      final project = (await f.pools.projects()).single;
      await m.configureConnection(project, enabled: false);
      f.deniedDirectories.clear();
      final later = f.reopen();
      await later.maintenance.checkNow(force: true);
      expect(
        (await later.maintenance.connectionSettings(project)).enabled,
        false,
      );
      expect(f.created, 0);
      expect(f.remote, isEmpty);
    },
  );
  test(
    'returning to a folder preserves a divergent verified wallet file',
    () async {
      final f = Fixture()..policyEnabled = false;
      await f.setup();
      final m = f.pools.maintenance;
      final p = (await f.pools.projects()).single;
      await m.configureConnection(
        p,
        enabled: true,
        passphrase: password,
        selection: {'path': f.directory.path, 'bookmark': 'original'},
      );
      await m.checkNow(force: true);
      final file = f.directory.listSync().whereType<File>().single;
      final original = await file.readAsBytes();
      f.deniedDirectories.add(f.directory.path);
      f.mnemonic = f.pools.newMnemonic();
      f.seedID = 'b' * 48;
      await m.checkNow(force: true);
      expect((await m.connectionSettings(p)).managed, true);
      f.deniedDirectories.clear();
      await m.checkNow(force: true);
      expect(await file.readAsBytes(), original);
      expect(m.status(f.c, f.code).errorCode, 'history_conflict');
      expect(f.remote, isEmpty);
      expect(f.openScopes, 0);
    },
  );
  test(
    'an empty selected folder can go offline before the first refill; S3 still gates both chains',
    () async {
      final f = Fixture()
        ..mnemonic = null
        ..tronEnabled = true;
      await f.setup();
      final p = (await f.pools.projects()).single;
      await f.pools.s3Backups.connect(
        f.s3.target,
        connection: f.c,
        recoveryKey: f.pools.s3Backups.newRecoveryKey(),
      );
      final m = f.pools.maintenance;
      await m.configureConnection(
        p,
        enabled: true,
        selection: {'path': f.directory.path, 'bookmark': 'original'},
      );
      f.deniedDirectories.add(f.directory.path);
      f.s3.deny = true;
      await m.checkNow(force: true);
      expect(f.remote, isEmpty);
      expect(f.created, 0);
      f.s3.deny = false;
      await m.checkNow(force: true);
      expect(f.created, 1);
      expect(f.available('bsc'), 2);
      expect(f.available('tron'), 2);
      expect(f.s3.confirmedSnapshots, isNotEmpty);
      expect(
        (await m.connectionSettings(p)).preferredDirectory,
        f.directory.path,
      );
    },
  );
  test(
    'one connection backs up offline history, recovers wallets and initializes its current and future platforms',
    () async {
      final f = Fixture()..policyEnabled = false;
      await f.setup();
      final fresh = f.addPlatform('fresh');
      final remoteOnly = f.addPlatform('remote-only');
      final recover = f.addPlatform('recover')
        ..mnemonic = f.pools.newMnemonic()
        ..seedID = 'b' * 48;
      final c = f.c, m = f.pools.maintenance;
      final project = await f.pools.refreshProject(
        (await f.pools.projects()).single,
      );
      await f.pools.generate(c, f.code, 'bsc', 1);
      await f.pools.generate(c, recover.code, 'tron', 2);
      final oldSeed = recover.mnemonic!;
      final oldBatch = recover.batches.keys.single;
      final source =
          jsonDecode(f.batches.values.single['payload'] as String) as Map;
      remoteOnly.remote['c' * 48] = {
        'id': 'c' * 48,
        'platform': remoteOnly.code,
        'addresses': source['addresses'],
      };
      final key = f.pools.s3Backups.newRecoveryKey();
      await f.pools.s3Backups.connect(f.s3.target, recoveryKey: key);
      f.platformListOffline = true;
      await m.checkNow(force: true);
      expect((await f.pools.s3Backups.status(c, recover.code))!.pending, false);
      expect(fresh.created + remoteOnly.created, 0);
      expect(f.remote, isEmpty);
      recover.mnemonic = null;
      recover.batches.clear();
      recover.tronNext = 0;
      f.platformListOffline = false;
      await m.configureConnection(project, enabled: true);
      await m.checkNow(force: true);
      final report = await m.connectionReport(project);
      expect(report.issues, isEmpty);
      expect(report.verified, 4);
      expect(report.pending, 0);
      expect(f.mnemonic, phrase);
      expect(recover.historicalSeeds.single['mnemonic'], oldSeed);
      expect(recover.batches, contains(oldBatch));
      expect(fresh.created, 1);
      expect(remoteOnly.created, 1);
      expect(fresh.mnemonic, isNot(remoteOnly.mnemonic));
      final cached = await f.pools.snapshot(c, remoteOnly.code);
      expect((cached['addresses'] as List).single['wallet_id'], f.seedID);
      expect(remoteOnly.seedID, isNot(f.seedID));
      final folder = Directory((await m.connectionSettings(project)).directory);
      expect(folder.listSync().whereType<File>(), hasLength(4));
      final savedWallet = fresh.seedID;
      m.stop();
      final next = f.reopen();
      final later = f.addPlatform('later')
        ..refillSupported = true
        ..policyEnabled = true;
      await next.maintenance.checkNow(force: true);
      expect(later.created, 1);
      expect(later.available('bsc'), 2);
      expect((await next.projects()).single.platforms, hasLength(5));
      expect(fresh.seedID, savedWallet);
      expect(folder.listSync().whereType<File>(), hasLength(5));
    },
  );
  test(
    'S3 failures pause an empty wallet before creating a mnemonic; repair resumes without duplicating it',
    () async {
      final f = Fixture()
        ..mnemonic = null
        ..policyEnabled = false;
      await f.setup();
      final m = f.pools.maintenance;
      final p = (await f.pools.projects()).single;
      await f.pools.s3Backups.connect(
        f.s3.target,
        connection: f.c,
        recoveryKey: f.pools.s3Backups.newRecoveryKey(),
      );
      await m.configureConnection(p, enabled: true);
      f.s3.deny = true;
      await m.checkNow(force: true);
      expect(f.mnemonic, isNull);
      expect(m.status(f.c, f.code).errorCode, 's3_access');
      expect(f.remote, isEmpty);
      f.s3.deny = false;
      await m.checkNow(force: true);
      await m.checkNow(force: true);
      expect(f.created, 1);
      expect((await m.connectionReport(p)).verified, 1);
      f.denyBackupAccess = true;
      await f.pools.generate(f.c, f.code, 'bsc', 1);
      f.policyEnabled = true;
      final before = f.s3.snapshotPuts.length;
      await m.checkNow(force: true);
      expect(f.s3.snapshotPuts.length, before + 1);
      expect(f.remote, isEmpty);
      expect((await m.connectionReport(p)).issues[f.code], 'backup_directory');
      await m.configureConnection(p, enabled: false);
      expect((await m.connectionSettings(p)).enabled, false);
      f.denyBackupAccess = false;
      final replacement = await Directory(
        '${f.directory.path}/replacement',
      ).create();
      await m.configureConnection(
        p,
        enabled: true,
        selection: {'path': replacement.path, 'bookmark': 'renewed-bookmark'},
      );
      await m.checkNow(force: true);
      expect(replacement.listSync().whereType<File>(), hasLength(1));
      expect(f.available('bsc'), 2);
      expect(f.created, 1);
    },
  );
  test(
    'local-only connection backs up all wallets and imports an old encrypted file into S3 once',
    () async {
      final f = Fixture()..policyEnabled = false;
      await f.setup();
      final other = f.addPlatform('other');
      final p = await f.pools.refreshProject((await f.pools.projects()).single);
      final m = f.pools.maintenance;
      final oldDir = await Directory('${f.directory.path}/old').create();
      const oldPassword = 'original offline backup password';
      await f.pools.generate(f.c, f.code, 'bsc', 1);
      await f.pools.backup(
        f.c,
        f.code,
        File('${oldDir.path}/history.akpool'),
        oldPassword,
      );
      f.denyBackupAccess = true;
      await expectLater(
        m.configureConnection(p, enabled: true, passphrase: password),
        throwsA(isA<AddressPoolException>()),
      );
      expect((await m.connectionSettings(p)).enabled, false);
      f.denyBackupAccess = false;
      await m.configureConnection(p, enabled: true, passphrase: password);
      await m.checkNow(force: true);
      expect((await m.connectionReport(p)).verified, 2);
      expect(other.created, 1);
      final key = f.pools.s3Backups.newRecoveryKey();
      await f.pools.s3Backups.connect(
        f.s3.target,
        recoveryKey: key,
        connection: f.c,
      );
      final selection = {'path': oldDir.path, 'bookmark': 'scope'};
      await expectLater(
        m.addHistoryDirectory(p, selection),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'history_password',
          ),
        ),
      );
      await m.addHistoryDirectory(p, selection, password: oldPassword);
      await m.checkNow(force: true);
      final paths = f.s3.objects.keys.where(
        (name) => name.contains('/history/'),
      );
      expect(paths, hasLength(1));
      final oldBytes = f.s3.objects[paths.single]!.toList();
      final versions = await f.pools.s3Backups.versions(f.c, f.code, key);
      final archived = versions.singleWhere((v) => v.archived);
      expect(archived.batchCount, 1);
      m.stop();
      final restarted = f.reopen();
      await restarted.maintenance.checkNow(force: true);
      expect(f.s3.objects[paths.single], oldBytes);
      expect((await restarted.maintenance.connectionReport(p)).verified, 2);
      f.mnemonic = null;
      await restarted.s3Backups.restore(f.c, f.code, archived, key);
      expect(f.historicalSeeds.single['mnemonic'], phrase);
    },
  );
  test(
    'local backups are recovered first, unrelated histories wait for a choice, and missing rolling files are rebuilt',
    () async {
      final f = Fixture()..policyEnabled = false;
      await f.setup();
      final p = (await f.pools.projects()).single;
      final m = f.pools.maintenance;
      final folder = Directory(await m.defaultDirectory(f.c));
      final original = File('${folder.path}/old.akpool');
      await f.pools.backup(f.c, f.code, original, password);
      f.seedID = 'b' * 48;
      f.mnemonic = f.pools.newMnemonic();
      final other = File('${folder.path}/independent.akpool');
      await f.pools.backup(f.c, f.code, other, password);
      f.mnemonic = null;
      await m.configureConnection(p, enabled: true, passphrase: password);
      await m.checkNow(force: true);
      expect(f.created, 0);
      expect(f.mnemonic, isNull);
      expect(m.status(f.c, f.code).errorCode, 'history_conflict');
      await other.delete();
      await m.checkNow(force: true);
      expect(f.historicalSeeds.single['mnemonic'], phrase);
      final settings = await m.settings(f.c, f.code);
      final rolling = File('${folder.path}/${settings.backupFile}');
      await rolling.delete();
      await m.checkNow(force: true);
      expect(await rolling.exists(), true);
      expect((await m.connectionReport(p)).verified, 1);
      final unrelated = OmniPoolProject(
        name: 'Separate connection',
        connection: OmniPoolConnection(
          'https://isolated.example',
          f.c.device,
          f.c.publicKey,
          f.c.fingerprint,
        ),
      );
      expect((await m.connectionSettings(unrelated)).configured, false);
      expect(await f.pools.s3Backups.settings(unrelated.connection), isNull);
    },
  );
  test(
    'a legacy S3 destination is adopted once by existing connections, and connecting S3 schedules backfill automatically',
    () async {
      final f = Fixture()..policyEnabled = false;
      await f.setup();
      final pools = f.pools;
      final project = (await pools.projects()).single;
      await pools.generate(f.c, f.code, 'bsc', 1);
      final m = pools.maintenance;
      m.start();
      final completed = Completer<void>();
      m.addListener(() {
        if (!completed.isCompleted && f.s3.confirmedSnapshots.isNotEmpty) {
          completed.complete();
        }
      });
      await pools.s3Backups.connect(
        f.s3.target,
        connection: f.c,
        recoveryKey: pools.s3Backups.newRecoveryKey(),
      );
      await completed.future.timeout(const Duration(seconds: 15));
      await m.checkNow();
      m.stop();
      final scopedKey = f.store.values.keys.singleWhere(
        (key) => key.startsWith('stone_wallet.v1.omni_s3.connection.'),
      );
      final legacy = f.store.values.remove(scopedKey)!;
      await f.store.write('stone_wallet.v1.omni_s3', legacy);
      final upgraded = f.reopen();
      expect((await upgraded.projects()).single.id, project.id);
      expect(
        (await upgraded.s3Backups.settings(f.c))!.bucket,
        f.s3.target.bucket,
      );
      final unrelated = await upgraded.addProject(
        'Second',
        OmniPoolConnection(
          'https://isolated.example',
          f.c.device,
          f.c.publicKey,
          f.c.fingerprint,
        ),
      );
      expect(await upgraded.s3Backups.settings(unrelated.connection), isNull);
    },
  );
  test('S3 refuses non-loopback plaintext and an embedded account', () {
    OmniPoolS3Target target(String endpoint) => OmniPoolS3Target(
      endpoint: endpoint,
      bucket: 'wallet-backups',
      prefix: 'test',
      accessKey: 'key',
      secretKey: 'secret',
    );
    expect(target('http://[::1]:9000').isLocal, true);
    expect(target('https://storage.example.test').isLocal, false);
    for (final url in [
      'http://localhost:9000',
      'http://192.168.1.10:9000',
      'https://user@storage.example.test',
      'https://storage.example.test/prefix',
    ]) {
      expect(() => target(url), throwsA(isA<AddressPoolException>()));
    }
  });

  test(
    'S3 verifies both chains, resumes an interrupted write and restores the latest three versions',
    () async {
      final f = Fixture()
        ..mnemonic = null
        ..refillSupported = true
        ..tronEnabled = true;
      await f.setup();
      final recovery = f.pools.s3Backups.newRecoveryKey();
      await f.pools.s3Backups.connect(f.s3.target, recoveryKey: recovery);
      expect(
        f.store.values.values.any((value) => value.contains(recovery)),
        false,
      );
      final maintenance = f.pools.maintenance;
      await expectLater(
        maintenance.configure(f.c, 'shop', enabled: true),
        throwsA(
          isA<AddressPoolException>().having(
            (error) => error.code,
            'code',
            'local_backup_setup',
          ),
        ),
      );
      final scope = sha256.convert(utf8.encode('${f.c.service}\nshop'));
      await f.store.write(
        'stone_wallet.v1.omni_refill.$scope',
        '{"enabled":true}',
      );
      await maintenance.checkNow(force: true);
      expect((await maintenance.settings(f.c, 'shop')).needsBackupSetup, true);
      expect(maintenance.status(f.c, 'shop').errorCode, 'local_backup_setup');
      expect(
        f.requests.where((request) => request.endsWith('/refill')),
        isEmpty,
      );
      expect(f.generated, 0);
      await maintenance.configureBackup(
        f.c,
        'shop',
        directory: f.directory.path,
        passphrase: password,
      );
      expect((await maintenance.settings(f.c, 'shop')).enabled, false);
      await maintenance.configure(f.c, 'shop', enabled: true);

      f.s3.deny = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.pools.maintenance.status(f.c, 'shop').errorCode, 's3_access');
      expect(f.generated, 1);
      expect(f.created, 1);
      expect(f.remote, isEmpty);
      expect(
        f.directory.listSync().whereType<File>().where(
          (file) => file.uri.pathSegments.last.startsWith('asterkeel-shop-'),
        ),
        hasLength(1),
      );

      f.s3.deny = false;
      f.s3.corruptRead = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.pools.maintenance.status(f.c, 'shop').errorCode, 's3_invalid');
      expect(f.remote, isEmpty);
      expect(f.s3.snapshotPuts, hasLength(1));
      final initialDigest = f.s3.snapshotPuts.single;

      f.s3.corruptRead = false;
      f.s3.loseMarkerResponse = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.s3.snapshotPuts, [initialDigest, initialDigest]);
      expect(f.generated, 1);
      expect(f.remote, isEmpty);
      expect((await f.pools.s3Backups.status(f.c, 'shop'))!.pending, true);

      f.pools.maintenance.stop();
      final reopened = f.reopen();
      await reopened.maintenance.checkNow(force: true);
      expect(
        f.s3.snapshotPuts.where((hash) => hash == initialDigest),
        hasLength(2),
      );
      expect(f.available('bsc'), 3);
      expect(f.available('tron'), 2);
      await reopened.maintenance.checkNow(force: true);
      expect(f.available('tron'), 3);
      expect(f.generated, 4);
      expect(f.created, 1);
      expect((await reopened.s3Backups.status(f.c, 'shop'))!.pending, false);
      expect(
        f.events.where((event) => event['type'] == 's3_backup_verified'),
        hasLength(5), // Includes the independent history pass after reopening.
      );

      await reopened.generate(f.c, 'shop', 'bsc', 1);
      await reopened.maintenance.updateBackup(f.c, 'shop');
      expect(
        f.s3.objects.keys.where(
          (path) => path.contains('/v1/') && path.endsWith('.akpool'),
        ),
        hasLength(4),
      );
      final versions = (await reopened.s3Backups.versions(
        f.c,
        'shop',
        recovery,
      )).where((v) => !v.archived).toList();
      expect(versions.map((version) => version.revision), [5, 4, 3]);
      await expectLater(
        reopened.s3Backups.versions(
          f.c,
          'shop',
          reopened.s3Backups.newRecoveryKey(),
        ),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            's3_recovery',
          ),
        ),
      );
      expect(
        await reopened.s3Backups.versions(f.c, 'other-shop', recovery),
        isEmpty,
      );
      await expectLater(
        reopened.s3Backups.restore(f.c, 'shop', versions.first, recovery),
        throwsA(isA<AddressPoolException>()),
      );
      expect(f.restored, isNull);

      f.mnemonic = null;
      f.s3.corruptRead = true;
      await expectLater(
        reopened.s3Backups.restore(f.c, 'shop', versions.first, recovery),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            's3_invalid',
          ),
        ),
      );
      expect(f.restored, isNull);
      f.s3.corruptRead = false;
      await reopened.s3Backups.restore(f.c, 'shop', versions.first, recovery);
      expect(f.restored!['batches'], hasLength(5));
      expect((await reopened.maintenance.settings(f.c, 'shop')).enabled, false);
    },
  );

  test(
    'local file is verified before enabling and an inaccessible directory keeps automation disabled',
    () async {
      final f = Fixture();
      await f.setup();
      final maintenance = f.pools.maintenance;
      await f.pools.generate(f.c, 'shop', 'bsc', 1);
      f.denyBackupAccess = true;
      await expectLater(
        maintenance.configureBackup(
          f.c,
          'shop',
          directory: f.directory.path,
          passphrase: password,
        ),
        throwsA(isA<AddressPoolException>()),
      );
      expect((await maintenance.settings(f.c, 'shop')).backupConfigured, false);
      f.denyBackupAccess = false;
      await maintenance.configureBackup(
        f.c,
        'shop',
        directory: f.directory.path,
        passphrase: password,
      );
      var settings = await maintenance.settings(f.c, 'shop');
      expect(settings.backupConfigured, true);
      expect(settings.enabled, false);
      expect(f.batches.values.single['backed_up'], 1);
      final file = File('${f.directory.path}/${settings.backupFile}');
      expect(await file.exists(), true);
      await maintenance.checkNow(force: true);
      expect(
        f.requests.where((request) => request.endsWith('/refill')),
        isEmpty,
      );

      f.denyBackupAccess = true;
      await expectLater(
        maintenance.configure(f.c, 'shop', enabled: true),
        throwsA(isA<AddressPoolException>()),
      );
      expect((await maintenance.settings(f.c, 'shop')).enabled, false);
      f.denyBackupAccess = false;
      await maintenance.configure(f.c, 'shop', enabled: true);
      await maintenance.configure(f.c, 'shop', enabled: false);
      settings = await maintenance.settings(f.c, 'shop');
      expect(settings.enabled, false);
      expect(settings.backupConfigured, true);
      expect(await file.exists(), true);
      expect(f.openScopes, 0);
    },
  );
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
    'enabling a fresh platform provisions one seed and refills both chains automatically',
    () async {
      final f = Fixture()
        ..mnemonic = null
        ..refillSupported = true
        ..tronEnabled = true
        ..failAddressSync = true;
      await f.setup();
      final maintenance = f.pools.maintenance;
      maintenance.start();
      await maintenance.checkNow();
      final complete = Completer<void>();
      maintenance.addListener(() {
        if (!complete.isCompleted && f.remote.length == 2) {
          complete.complete();
        }
      });
      await f.enableWithLocalBackup();
      await complete.future.timeout(const Duration(seconds: 15));
      expect(f.created, 1);
      expect(f.generated, 2);
      expect(f.available('bsc'), 2);
      expect(f.available('tron'), 2);
      expect(f.batches.values.every((b) => b['uploaded'] == 1), true);
      expect(
        f.events.where((event) => event['type'] == 'automatic_seed'),
        hasLength(1),
      );
      expect(
        f.events.where((event) => event['type'] == 'automatic_backup'),
        hasLength(2),
      );
      expect(
        f.directory.listSync().every((file) => file.path.endsWith('.akpool')),
        true,
      );
      expect(
        (await f.pools.snapshot(f.c, 'shop'))['address_sync_pending'],
        true,
      );
      maintenance.stop();
      f.failAddressSync = false;
      f.policyEnabled = false;
      final restarted = OmniPoolAutomaticMaintenance(f.pools);
      addTearDown(restarted.stop);
      await restarted.checkNow(force: true);
      final synced = await f.pools.snapshot(f.c, 'shop');
      expect(synced['addresses'], hasLength(4));
      expect(synced.containsKey('address_sync_pending'), false);
      expect(f.created, 1);
      expect(f.generated, 2);
    },
  );
  test(
    'automatic backup covers existing local batches when the server only monitors',
    () async {
      final f = Fixture()
        ..refillSupported = false
        ..legacyHeartbeat = true;
      await f.setup();
      await f.pools.generate(f.c, 'shop', 'bsc', 2);
      final maintenance = f.pools.maintenance;
      await f.enableWithLocalBackup();
      await maintenance.checkNow(force: true);
      expect(maintenance.status(f.c, 'shop').code, 'monitoring_only');
      expect(f.batches.values.single['backed_up'], 1);
      expect(f.batches.values.single['uploaded'], 0);
      expect(f.directory.listSync(), hasLength(1));
      expect(f.remote, isEmpty);
    },
  );
  test(
    'monitoring-only server updates low inventory and records why neither chain can refill',
    () async {
      final f = Fixture()
        ..refillSupported = false
        ..legacyHeartbeat = true;
      await f.setup();
      final maintenance = f.pools.maintenance;
      await f.enableWithLocalBackup();
      await maintenance.checkNow(force: true);

      expect((await maintenance.settings(f.c, 'shop')).enabled, true);
      expect(maintenance.status(f.c, 'shop').code, 'monitoring_only');
      expect(maintenance.status(f.c, 'shop').errorCode, isNull);
      expect(f.heartbeats.single, {'state': 'monitoring', 'error_code': ''});
      final snapshot = await f.pools.snapshot(f.c, 'shop');
      expect(snapshot['inventory'], [
        {'chain': 'bsc', 'available': 0, 'allocated': 0, 'threshold': 1},
        {'chain': 'tron', 'available': 0, 'allocated': 0, 'threshold': 1},
      ]);
      expect(
        f.events.singleWhere((event) => event['type'] == 'maintenance_status'),
        containsPair('status', 'monitoring_only'),
      );
      expect(f.requests.any((request) => request.endsWith('/refill')), false);
      expect(f.generated, 0);
    },
  );
  test(
    'refill-capable server with both policies off reports the server setting',
    () async {
      final f = Fixture()
        ..refillSupported = true
        ..policyEnabled = false;
      await f.setup();
      final maintenance = f.pools.maintenance;
      await f.enableWithLocalBackup();
      await maintenance.checkNow(force: true);
      expect(maintenance.status(f.c, 'shop').code, 'policy_disabled');
      expect(f.requests.any((request) => request.endsWith('/refill')), false);
      expect(f.generated, 0);

      f.policyEnabled = true;
      f.legacyHeartbeat = true;
      await maintenance.checkNow(force: true);
      expect(maintenance.status(f.c, 'shop').errorCode, 'health_heartbeat');
      expect(f.requests.any((request) => request.endsWith('/refill')), false);
      expect(f.generated, 0);
    },
  );
  test(
    'automatic refill verifies password-restorable backups and resumes a lost receipt without deriving twice',
    () async {
      final f = Fixture()..refillSupported = true;
      await f.setup();
      await f.enableWithLocalBackup();
      expect(f.store.values.values.any((x) => x.contains(password)), false);
      f.dropReceipt = true;
      f.hideReceipt = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 1);
      expect(f.remote.length, 1);
      expect(f.batches.values.first['uploaded'], 0);
      final firstBackup = f.directory.listSync().whereType<File>().single;
      f.hideReceipt = false;
      // New controller simulates app restart while retaining durable native/keychain data.
      f.pools.maintenance.stop();
      final next = OmniPoolAutomaticMaintenance(f.pools);
      addTearDown(next.stop);
      await next.checkNow(force: true);
      expect(f.generated, 2);
      expect(f.next, 3);
      expect(f.remote.length, 2);
      expect(f.batches.values.every((b) => b['uploaded'] == 1), true);
      final latest = f.directory.listSync().whereType<File>().single;
      expect(latest.path, firstBackup.path);
      expect(
        await next.settings(f.c, 'shop'),
        isA<OmniPoolAutomaticSettings>()
            .having(
              (settings) => settings.backupFile,
              'backup file',
              latest.uri.pathSegments.last,
            )
            .having(
              (settings) => settings.backedUpAt,
              'backup time',
              isNotNull,
            ),
      );
      // The automatic format must still restore using the user's original password.
      await f.pools.restore(f.c, 'shop', latest, password);
      expect((f.restored!['batches'] as List).length, 2);
      expect((await next.settings(f.c, 'shop')).enabled, false);
    },
  );
  test(
    'a failed update keeps the last verified file and a retry reuses it without a password',
    () async {
      final f = Fixture();
      await f.setup();
      final automatic = f.pools.maintenance;
      await f.enableWithLocalBackup();
      await f.pools.generate(f.c, 'shop', 'bsc', 1);
      await automatic.updateBackup(f.c, 'shop');
      final backup = f.directory.listSync().whereType<File>().single;
      final verified = await backup.readAsBytes();
      final oldExport = File('${f.directory.path}/automatic-legacy.akpool');
      await backup.copy(oldExport.path);
      await f.pools.generate(f.c, 'shop', 'tron', 1);
      f.missingAfterAccess = true;
      await expectLater(
        automatic.updateBackup(f.c, 'shop'),
        throwsA(isA<AddressPoolException>()),
      );
      expect(await backup.readAsBytes(), verified);
      expect(f.openScopes, 0);
      expect(f.batches.values.last['backed_up'], 0);

      f.missingAfterAccess = false;
      await automatic.updateBackup(f.c, 'shop');
      expect(await backup.readAsBytes(), isNot(verified));
      expect(await oldExport.readAsBytes(), verified);
      expect(f.directory.listSync(), hasLength(2));
      expect(f.batches.values.every((batch) => batch['backed_up'] == 1), true);
      await f.pools.restore(f.c, 'shop', backup, password);
      expect(f.restored!['batches'], hasLength(2));
    },
  );
  test(
    'a deferred refill keeps the original batch for the next lease check',
    () async {
      final f = Fixture();
      await f.setup();
      await f.enableWithLocalBackup();
      f.rejectUpload = true;
      await f.pools.maintenance.checkNow(force: true);
      final id = f.batches.keys.single;
      expect(f.generated, 1);
      expect(f.remote, isEmpty);
      await expectLater(
        f.pools.upload(f.c, 'shop', id),
        throwsA(
          isA<AddressPoolException>().having(
            (e) => e.code,
            'code',
            'refill_managed',
          ),
        ),
      );
      f.rejectUpload = false;
      f.deferClaim = true;
      await f.pools.maintenance.checkNow(force: true);
      final pending = (await f.pools.batches(f.c, 'shop')).single;
      expect(pending['automatic_refill'], true);
      expect(pending['automatic_abandoned'], false);
      expect(f.generated, 1);
      expect(f.remote, isEmpty);
      f.deferClaim = false;
      f.dropReceipt = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(f.remote, contains(id));
      expect(f.batches[id]!['uploaded'], 1);
      expect(f.batches[id]!['first_index'], 0);
    },
  );

  test(
    'health from a different platform never changes inventory or claims refill',
    () async {
      final f = Fixture();
      await f.setup();
      f.wrongHealthPlatform = true;
      await f.pools.maintenance.checkNow(force: true);
      expect(await f.pools.snapshot(f.c, 'shop'), isEmpty);
      expect(f.requests.any((request) => request.endsWith('/refill')), false);
      expect(f.pools.maintenance.status(f.c, 'shop').errorCode, 'health_scope');
    },
  );
  test(
    'persisted directory authority is reopened after restart and released after verified backup',
    () async {
      final f = Fixture();
      await f.setup();
      await f.enableWithLocalBackup(directoryBookmark: 'selected-bookmark');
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
      await f.enableWithLocalBackup();
      f.rejectUpload = true;
      await f.pools.maintenance.checkNow(force: true);
      final id = f.batches.keys.single;
      f.rejectUpload = false;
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
      expect(f.batches[id]!['uploaded'], 1);
      expect(f.openScopes, 0);
    },
  );
  test(
    'backup verification failures release the directory scope and never upload',
    () async {
      final f = Fixture();
      await f.setup();
      await f.enableWithLocalBackup();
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
      await f.enableWithLocalBackup();
      await f.directory.delete(recursive: true);
      await f.pools.maintenance.checkNow(force: true);
      expect(f.generated, 0);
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
      await f.enableWithLocalBackup();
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
