import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../lib/engine.dart';

int temporaryCounter = 0;
void regularFile(File file) {
  final type = FileSystemEntity.typeSync(file.path, followLinks: false);
  if (type != FileSystemEntityType.notFound &&
      type != FileSystemEntityType.file) {
    throw const RecoveryError('工作文件必须是普通文件，不能是符号链接。');
  }
}

Future<void> mode(String path, String value) async {
  if ((await Process.run('chmod', [value, path])).exitCode != 0) {
    throw const RecoveryError('无法设置文件访问权限。');
  }
}

Future<void> atomicJson(File file, Map<String, Object?> value) async {
  regularFile(file);
  final temp = File('${file.path}.tmp-$pid-${temporaryCounter++}');
  try {
    await temp.create(exclusive: true);
    await mode(temp.path, '600');
    await temp.writeAsString(jsonEncode(value), flush: true);
    await temp.rename(file.path);
  } finally {
    if (temp.existsSync()) await temp.delete();
  }
}

Map<String, dynamic>? readJson(File file, {int maxBytes = 8 * 1024 * 1024}) {
  regularFile(file);
  if (!file.existsSync()) return null;
  if (file.lengthSync() > maxBytes) throw const RecoveryError('工作文件过大。');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

// Birth time and executable prevent using a stale PID to stop another process.
Future<String?> identity(int processId) async {
  try {
    if (Platform.isLinux) {
      final stat = File('/proc/$processId/stat').readAsStringSync();
      final fields = stat.substring(stat.lastIndexOf(')') + 2).split(' ');
      if (fields.first == 'Z') return null;
      final exe = File('/proc/$processId/exe').resolveSymbolicLinksSync();
      return '${fields[19]}:$exe';
    }
    final result = await Process.run('ps', [
      '-p',
      '$processId',
      '-o',
      'lstart=',
      '-o',
      'comm=',
    ]);
    final value = (result.stdout as String).trim();
    return result.exitCode == 0 && value.isNotEmpty ? value : null;
  } catch (_) {
    return null;
  }
}

class Store {
  Store(String path) : directory = Directory(path).absolute;
  final Directory directory;
  RandomAccessFile? lock;
  bool ownsLock = false;
  File file(String name) => File('${directory.path}/$name');
  Future<void> open() async {
    final type = FileSystemEntity.typeSync(directory.path, followLinks: false);
    if (type != FileSystemEntityType.notFound &&
        type != FileSystemEntityType.directory) {
      throw const RecoveryError('进度目录必须是普通目录。');
    }
    await directory.create(recursive: true);
    await mode(directory.path, '700');
    final lockFile = file('run.lock');
    regularFile(lockFile);
    lock = await lockFile.open(mode: FileMode.append);
    await mode(lockFile.path, '600');
    try {
      await lock!.lock(FileLock.exclusive);
      ownsLock = true;
    } catch (_) {
      await lock!.close();
      lock = null;
      throw const RecoveryError('这个进度目录已有运行中的实例。');
    }
  }

  Future<void> close() async {
    try {
      if (ownsLock && file('runtime.json').existsSync())
        await file('runtime.json').delete();
    } finally {
      await lock?.close();
      ownsLock = false;
    }
  }

  Future<void> log(String message, {bool console = true}) async {
    if (console) stdout.writeln(message);
    final log = file('progress.log');
    regularFile(log);
    if (log.existsSync() && log.lengthSync() >= 512 * 1024) {
      final previous = file('progress.log.1');
      regularFile(previous);
      if (previous.existsSync()) await previous.delete();
      await log.rename(previous.path);
    }
    if (!log.existsSync()) await log.create(exclusive: true);
    await mode(log.path, '600');
    await log.writeAsString(
      '${DateTime.now().toUtc().toIso8601String()} $message\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  String matchName(Candidate match, int cursor) =>
      'match-${match.public['target_id']}-$cursor-${match.public['match']}.private.json';
  Map<String, Object?> result(
    Candidate match,
    int cursor,
    String fingerprint,
  ) => {
    'version': 1,
    'fingerprint': fingerprint,
    'cursor': cursor,
    ...match.public,
    'derived_private_key': match.privateKey,
  };
  void verify(Map<String, dynamic> actual, Map<String, Object?> expected) {
    if (actual.length != expected.length ||
        expected.entries.any((e) => actual[e.key] != e.value)) {
      throw const RecoveryError('已有私钥结果未通过重新核验，原文件未覆盖。');
    }
  }

  Future<bool> saveMatch(
    Candidate match,
    int cursor,
    String fingerprint,
  ) async {
    final destination = file(matchName(match, cursor));
    final expected = result(match, cursor, fingerprint);
    final existing = readJson(destination, maxBytes: 65536);
    if (existing != null) {
      verify(existing, expected);
      await mode(destination.path, '600');
      return false;
    }
    await atomicJson(destination, expected);
    return true;
  }
}

Future<int> run(Options options) async {
  final store = Store(options.stateDir);
  final subscriptions = <StreamSubscription<ProcessSignal>>[];
  bool stopping = false;
  Map<String, Object?> Function()? snapshot;
  final launchId = options.launchId;
  try {
    await store.open();
    for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
      subscriptions.add(signal.watch().listen((_) => stopping = true));
    }
    final birth = await identity(pid);
    if (birth == null) throw const RecoveryError('无法核验当前进程身份。');
    Future<void> runtime(bool ready) => atomicJson(store.file('runtime.json'), {
      'pid': pid,
      'identity': birth,
      'launch_id': launchId,
      'ready': ready,
    });
    await runtime(false);
    if (ProcessInfo.currentRss > options.maxRssMb * 1048576) {
      throw const RecoveryError('内存已超过上限，尚未加载助记词。');
    }
    // Restrict inputs before reading them; never execute configuration contents.
    for (final path in options.configs) {
      final file = File(path);
      regularFile(file);
      if (!file.existsSync()) throw const RecoveryError('配置文件不存在。');
      await mode(file.path, '600');
    }
    final engine = Engine(
      options,
      loadMaterials(options),
      loadTargets(options),
    );
    final fingerprint = engine.fingerprint;
    final old = readJson(store.file('checkpoint.json'));
    if (old != null &&
        (old['version'] != 1 || old['fingerprint'] != fingerprint)) {
      throw const RecoveryError('配置、目标、链或派生路径变化，请使用新的 --state-dir。');
    }
    if (old != null &&
        (old['account_max'] is! int ||
            options.endAccount < (old['account_max'] as int))) {
      throw const RecoveryError('续跑只允许保持或扩大搜索终点。');
    }
    var cursor = old?['next_cursor'] as int? ?? engine.initialCursor;
    var checked = old?['candidates_checked'] as int? ?? 0;
    final startCursor = old?['start_cursor'] as int? ?? engine.initialCursor;
    if (startCursor < 0 ||
        cursor < startCursor ||
        cursor > engine.endCursor ||
        checked != cursor - startCursor) {
      throw const RecoveryError('进度游标无效，原文件未覆盖。');
    }
    final completed = <String>{};
    var legacyCount = 0;
    // Result files are durable before checkpoints. Reconcile even files newer
    // than the checkpoint after a crash, without moving the search cursor ahead.
    await for (final entity in store.directory.list(followLinks: false)) {
      if (!entity.path.endsWith('.private.json')) continue;
      final value = readJson(File(entity.path), maxBytes: 65536)!;
      final savedCursor = value['cursor'];
      if (savedCursor is! int ||
          savedCursor < startCursor ||
          savedCursor >= engine.endCursor ||
          value['fingerprint'] != fingerprint) {
        throw const RecoveryError('私钥结果与当前搜索不一致，原文件未改动。');
      }
      final candidates = engine
          .check(savedCursor)
          .where(
            (m) =>
                m.public['target_id'] == value['target_id'] &&
                m.public['match'] == value['match'],
          )
          .toList();
      if (candidates.length != 1 ||
          entity.path !=
              store
                  .file(store.matchName(candidates.single, savedCursor))
                  .path) {
        throw const RecoveryError('私钥结果标识或文件名无效。');
      }
      store.verify(
        value,
        store.result(candidates.single, savedCursor, fingerprint),
      );
      await mode(entity.path, '600');
      if (value['match'] == 'standard_address_match') {
        completed.add(value['target_id'] as String);
      } else {
        legacyCount++;
      }
    }
    if (old != null) {
      final priorCompleted = old['completed_target_ids'];
      final priorLegacy = old['legacy_matches'];
      if (priorCompleted is! List ||
          priorCompleted.any((id) => !completed.contains(id)) ||
          priorLegacy is! int ||
          priorLegacy > legacyCount) {
        throw const RecoveryError('进度引用的匹配结果缺失，原进度未覆盖。');
      }
    }
    final session = Stopwatch()..start();
    var activeMicros = 0, sleepMicros = 0, sessionChecked = 0;
    var nextSave = 5000, nextProgress = options.progressSeconds * 1000;
    var status = 'running', reason = 'searching';
    Map<String, Object?> state() => {
      'version': 1,
      'fingerprint': fingerprint,
      'status': status,
      'reason': reason,
      'chain': options.chain,
      'mode': options.mode,
      'start_cursor': startCursor,
      'next_cursor': cursor,
      'next_counter': cursor ~/ engine.familyCount,
      'family_count': engine.familyCount,
      'candidates_checked': checked,
      'account_max': options.endAccount,
      'target_count': engine.targets.length,
      'standard_matched_count': completed.length,
      'remaining_targets': [
        for (final t in engine.targets)
          if (!completed.contains(t.id)) t.toJson(),
      ],
      'completed_target_ids': completed.toList()..sort(),
      'legacy_matches': legacyCount,
      'cpu_percent_of_one_core': options.cpuPercent,
      'session_active_microseconds': activeMicros,
      'session_sleep_microseconds': sleepMicros,
      'rss_bytes': ProcessInfo.currentRss,
      'updated_at_utc': DateTime.now().toUtc().toIso8601String(),
    };
    snapshot = state;
    Future<void> save() => atomicJson(store.file('checkpoint.json'), state());
    await save();
    await runtime(true);
    await store.log(
      '离线搜索：${engine.targets.length} 个目标；${options.chain}；单线程约 ${options.cpuPercent}% 单核，RSS 上限 ${options.maxRssMb} MiB。',
    );
    while (cursor < engine.endCursor &&
        completed.length < engine.targets.length) {
      if (stopping) {
        reason = 'interrupted';
        break;
      }
      if (ProcessInfo.currentRss > options.maxRssMb * 1048576) {
        reason = 'memory_limit';
        break;
      }
      if (options.runSeconds > 0 &&
          session.elapsed.inSeconds >= options.runSeconds) {
        reason = 'session_time_limit';
        break;
      }
      if (options.limit > 0 && sessionChecked >= options.limit) {
        reason = 'session_candidate_limit';
        break;
      }
      final slice = Stopwatch()..start();
      while (slice.elapsedMilliseconds < options.sliceMs &&
          cursor < engine.endCursor &&
          !stopping) {
        final matches = engine.check(cursor);
        for (final match in matches) {
          final created = await store.saveMatch(match, cursor, fingerprint);
          if (match.public['match'] == 'standard_address_match') {
            completed.add(match.public['target_id'] as String);
          } else if (created) {
            legacyCount++;
          }
          await store.log(
            '已保存匹配：${match.public['chain']} ${match.public['target_address']}；${match.public['match']}；文件 ${store.matchName(match, cursor)}',
          );
        }
        // Advance only after every result for this candidate has reached disk.
        cursor++;
        checked++;
        sessionChecked++;
        if (matches.isNotEmpty) await save();
        if (completed.length == engine.targets.length ||
            (options.limit > 0 && sessionChecked >= options.limit))
          break;
      }
      activeMicros += slice.elapsedMicroseconds;
      final rest =
          (slice.elapsedMicroseconds *
                  (100 - options.cpuPercent) /
                  options.cpuPercent)
              .ceil();
      // Yield regularly for signals even when the host takes a long time to derive.
      var remaining = rest;
      while (remaining > 0 && !stopping) {
        final delay = min(remaining, 100000);
        await Future<void>.delayed(Duration(microseconds: delay));
        sleepMicros += delay;
        remaining -= delay;
      }
      if (session.elapsedMilliseconds >= nextSave) {
        await save();
        nextSave = session.elapsedMilliseconds + 5000;
      }
      if (session.elapsedMilliseconds >= nextProgress) {
        await store.log(
          '已检查 $checked；标准匹配 ${completed.length}/${engine.targets.length}；下一序号 ${cursor ~/ engine.familyCount}；本轮 ${sessionChecked ~/ max(1, session.elapsed.inSeconds)} 个/秒；RSS ${(ProcessInfo.currentRss / 1048576).toStringAsFixed(1)} MiB。',
        );
        nextProgress =
            session.elapsedMilliseconds + options.progressSeconds * 1000;
      }
    }
    if (completed.length == engine.targets.length) {
      status = 'all_standard_matched';
      reason = status;
    } else if (cursor >= engine.endCursor) {
      status = 'range_exhausted';
      reason = 'configured_range_exhausted';
    } else {
      status = 'paused';
    }
    await save();
    await store.log(
      '已结束：$status（$reason）；标准匹配 ${completed.length}/${engine.targets.length}，旧版线索 $legacyCount。',
    );
    return status == 'range_exhausted' ? 4 : (reason == 'memory_limit' ? 5 : 0);
  } catch (_) {
    if (store.ownsLock) {
      if (snapshot != null) {
        await atomicJson(store.file('checkpoint.json'), {
          ...snapshot(),
          'status': 'error',
          'reason': 'worker_error',
        });
      }
      await store.log('启动或搜索失败；检查参数、输入、进度和文件权限。未输出秘密内容。', console: false);
      if (launchId != null)
        await atomicJson(store.file('launch.json'), {
          'launch_id': launchId,
          'status': 'failed',
        });
    }
    rethrow;
  } finally {
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    await store.close();
  }
}

Future<int> control(Options options) async {
  final store = Store(options.stateDir);
  final runtime = readJson(store.file('runtime.json'));
  Future<bool> alive() async =>
      runtime != null &&
      runtime['pid'] is int &&
      runtime['identity'] is String &&
      await identity(runtime['pid'] as int) == runtime['identity'];
  if (options.control == 'ready') {
    if (await alive() &&
        runtime!['launch_id'] == options.launchId &&
        runtime['ready'] == true)
      return 0;
    final launch = readJson(store.file('launch.json'));
    if (launch?['launch_id'] == options.launchId &&
        launch?['status'] == 'failed')
      return 2;
    return 1;
  }
  if (options.control == 'stop') {
    if (!await alive()) {
      stdout.writeln('没有可核验的运行中进程。');
      return 0;
    }
    if (!Process.killPid(runtime!['pid'] as int, ProcessSignal.sigterm))
      throw const RecoveryError('发送停止信号失败。');
    for (var i = 0; i < 150; i++) {
      if (!await alive()) {
        stdout.writeln('任务已停止，进度已保留。');
        return 0;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    throw const RecoveryError('停止请求已发送，进程仍在退出；请稍后查看 status。');
  }
  if (options.control != 'status') throw const RecoveryError('不支持的控制操作。');
  stdout.writeln(await alive() ? '进程：运行中（PID ${runtime!['pid']}）' : '进程：已停止');
  final state = readJson(store.file('checkpoint.json'));
  if (state == null) {
    stdout.writeln('尚无保存的进度。');
    return 0;
  }
  stdout.writeln(
    '最近保存状态：${state['status']} / ${state['reason']}\n已检查：${state['candidates_checked']}\n标准匹配：${state['standard_matched_count']}/${state['target_count']}\n剩余目标：${(state['remaining_targets'] as List).length}\n最近保存（UTC）：${state['updated_at_utc']}',
  );
  for (final target in state['remaining_targets'] as List) {
    stdout.writeln('  ${target['chain']} ${target['address']}');
  }
  return 0;
}

const help = '''
独立离线多目标恢复（不联网、不发送交易）
  ./recovery.sh start --config input.env --targets targets.txt --chain tron
  ./recovery.sh status | stop | logs
  ./recovery.sh run [同 start 参数]  # 前台运行

--chain tron|bsc|both     默认 both，只筛选目标，不改变历史派生路径
--targets FILE           每行 tron 地址 或 bsc 地址；默认 targets.txt
--config FILE            可重复 1–16 次；只读取数据，不执行配置
--state-dir DIR          默认 state，改变搜索内容应使用新目录
--mode account|index     默认 account
--base-path PATH         index 模式默认 m/44'/60'/0'/0
--index N                account 模式固定末级索引，默认 0
--start N --end N        搜索起止序号，默认 0–2147483647
--account-start/--account-max 为 --start/--end 的兼容别名
--purposes 44,49,84 --coins 0,60,195 --changes 0
--cpu-percent N          默认 25，范围 5–75（单个核心）
--max-rss-mb N           默认 256；在候选批次间检查 RSS
--run-seconds N --limit N  本轮时长/候选数限制，0 表示不限制
--slice-ms N             计算时间片，默认 40，范围 5–100 毫秒
--progress-seconds N     默认 30；日志轮换，进度每 5 秒保存
--self-test              仅使用公开测试向量
每个命中立即保存，全部目标标准匹配才停止。旧版哈希只算线索。
''';

void selfTest() {
  final options = Options()..endAccount = 0;
  final sources = materialsFromMnemonic(
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about',
  );
  const address = '0x9858effd232b4033e47d90003d41ec34ecaeda94';
  final targets = [Target('bsc', address, targetBytes(address))];
  final engine = Engine(options, sources, targets);
  final matches = [
    for (var i = 0; i < engine.endCursor; i++) ...engine.check(i),
  ];
  if (matches.length != 1 ||
      matches.single.public['path'] != "m/44'/60'/0'/0/0" ||
      matches.single.public['match'] != 'standard_address_match')
    throw StateError('Standard vector failed');
  final legacy = matches.single.public['legacy_tron'] as String;
  final legacyEngine = Engine(options, sources, [
    Target('tron', legacy, targetBytes(legacy)),
  ]);
  final clues = [
    for (var i = 0; i < legacyEngine.endCursor; i++) ...legacyEngine.check(i),
  ];
  if (clues.length != 1 ||
      clues.single.public['match'] != 'legacy_hash_match_only')
    throw StateError('Legacy vector failed');
  stdout.writeln('公开标准/旧版地址测试向量通过。');
}

Future<void> main(List<String> args) async {
  try {
    final options = Options.parse(args);
    if (options.help) {
      stdout.write(help);
      return;
    }
    if (options.selfTest) {
      selfTest();
      return;
    }
    exitCode = options.control == null
        ? await run(options)
        : await control(options);
  } on RecoveryError catch (e) {
    stderr.writeln(e.message);
    exitCode = 2;
  } catch (_) {
    stderr.writeln('输入、进度或计算异常；已停止，未输出秘密内容。');
    exitCode = 2;
  }
}
