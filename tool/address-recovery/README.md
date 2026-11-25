# 独立后台地址恢复工具

把整个目录复制到 Linux 服务器，即可脱离钱包后台运行。支持多个 TRON/BSC 目标，每命中一个立即保存；其他目标继续搜索，全部目标标准匹配后停止。运行过程离线，不调用 RPC、不联网、不发送交易。

## 首次构建

构建机需要 Bash、Dart SDK **3.11 或以上、4.0 以下**，首次获取依赖需要网络。在目标 Linux 系统及对应 CPU 架构上执行：

```bash
./build.sh
cp input.env.example input.env
cp targets.txt.example targets.txt
chmod 600 input.env
```

也可在相同系统和架构的构建机编译后，把整个目录复制到服务器。构建产物是 `build/recover-address`，日常启停仅需 Bash、Linux 基础命令及这个程序，无需安装 Dart、Flutter 或钱包。已缓存依赖时支持 `./build.sh --offline`。`DART_BIN=/绝对路径/dart ./build.sh` 可指定 SDK。

编译产物按系统和架构区分：Mac 编译的程序不能复制到 Linux；Linux ARM64 与 x86_64 也应分别构建。不要在任务运行时重新编译；先停止再构建。

## 填写输入

在本机编辑 `input.env`，填入自己的助记词；不要将助记词放进启动命令。`BIP39_PASSPHRASE` 仅在原钱包使用过 BIP39 附加口令时填写，不是钱包解锁密码。

目标文件 `targets.txt` 每行一个地址，支持空行、整行或行末 `#` 注释：

```text
# 以下为公开测试地址，请替换
bsc 0x9858effd232b4033e47d90003d41ec34ecaeda94
tron TNNrLX8qUY6pYY29Wyh7bWCLZnuic39qjr
```

同一链的重复地址会合并；BSC 十六进制地址大小写不影响匹配。链名使用小写 `tron` 或 `bsc`。TRON 地址检查 Base58Check，BSC 地址要求 `0x` 加 40 位十六进制。

`--config FILE` 可以重复指定 1–16 份配置，最多 32 个不同根密钥。读取 `MNEMONIC`、`COLLECT_MNEMONIC`、`MNEMONICS`，以及可选的 `BIP39_PASSPHRASE`；支持现有 `.env`、JSON 和简单 YAML 标量格式。多助记词使用 JSON 的 `MNEMONICS` 数组。所有配置都按数据解析，不会 `source` 或执行其中命令。输入必须包含助记词，单独 xPub 不支持私钥恢复。

## 后台运行

```bash
# 同时搜索文件中的 TRON 和 BSC 目标
./recovery.sh start

# 只匹配 TRON 目标，使用单独进度目录
./recovery.sh start --chain tron --state-dir state/tron

# 只匹配 BSC 目标，使用单独进度目录
./recovery.sh start --chain bsc --state-dir state/bsc

# 状态、实时日志、安全停止；进度目录必须与启动时一致
./recovery.sh status --state-dir state/tron
./recovery.sh logs --state-dir state/tron
./recovery.sh stop --state-dir state/tron
```

后台使用 `nohup`，关闭 SSH 或终端后继续运行。`logs` 中按 Ctrl+C 只退出日志查看。机器重启后需重新执行同一启动命令，不包含开机自启动。

默认配置、目标和进度位于工具目录的 `input.env`、`targets.txt`、`state/`。显式传入的相对路径相对于调用命令的当前目录；含空格的路径请加引号。无需切换到钱包目录，也不会读取钱包数据库。

`run` 使用与 `start` 相同的参数，但在前台运行，适合排查输入错误，按 Ctrl+C 保存退出。`--help` 查看全部参数，`--self-test` 仅检查公开测试向量：

```bash
./recovery.sh run --config /绝对路径/input.env --targets /绝对路径/targets.txt
./recovery.sh --help
./recovery.sh --self-test
```

## 搜索方式

默认 `--mode account`：固定末级索引 `0`，遍历账户编号 `0–2147483647`。保留历史分支 `purpose=44,49,84`、`coin=0,60,195`、账户硬化与非硬化、`change=0`：

```text
m / purpose' / coin' / account[硬化或非硬化] / change / index
```

例如旧任务固定索引为 `925183485`，则显式指定：

```bash
./recovery.sh start --chain tron --index 925183485 --state-dir state/old-index
```

`--mode index` 固定基础路径，只递增最后一级索引：

```bash
./recovery.sh start --chain bsc --mode index \
  --base-path "m/44'/60'/0'/0" --start 0 --end 1000000 --state-dir state/bsc-index

./recovery.sh start --chain tron --mode index \
  --base-path "m/44'/195'/0'/0" --start 0 --end 1000000 --state-dir state/tron-index
```

选择 `--chain` **只筛选目标地址，不修改派生路径**。index 模式的默认基础路径仍是 `m/44'/60'/0'/0`，应按实际历史设置。可用 `--purposes`、`--coins`、`--changes` 显式限制账户模式路径，例如 `--coins 195`。

## 即时结果与续跑

- `state/checkpoint.json`：公开进度、标准匹配数量、剩余目标及最近保存时间，不含助记词或私钥。
- `state/match-*.private.json`：每个命中的独立结果，包含链、目标、派生路径、标准/旧版地址、匹配类型及 `derived_private_key`。结果为本机明文文件，权限 `0600`，目录 `0700`；妥善保护整个进度目录。
- `state/progress.log`、`.1`：轮换日志，各约 512 KiB，不含助记词或私钥。
- `runtime.json`、`run.lock`、`launch.json`：进程管理信息；运行中不要删除或修改。

每个候选只派生一次，同时查询多个目标。命中后先原子保存私钥结果，再推进游标并保存公开进度。旧版错误哈希匹配只记为 `legacy_hash_match_only` 线索，不算标准地址恢复成功，该派生私钥不控制旧版错误地址。

正常停止、范围耗尽、运行限制和进程异常均保留已有结果。进度每 5 秒原子保存；意外断电可能重算最近一段，续跑会重新核验已有结果并去重，不跳过未保存的候选。只有全部目标标准匹配才自动成功停止；范围耗尽会保留仍未匹配的目标。标准地址匹配后，链上权限仍需另行核对。

再次使用同一命令与进度目录即可续跑。修改助记词来源、目标、链、模式、基础路径或路径组合时必须换进度目录，工具会拒绝混用。续跑可修改负载和本轮限制，也可扩大 `--end`，不允许缩小；`--start` 只对新进度目录生效。旧钱包或 `tool/recovery/` 的进度格式不直接导入。

## 资源控制

默认单计算线程，约单个核心 25% 负载、256 MiB RSS 上限，`nice 10`。RSS 在批次间检查，是暂停阈值，不是操作系统硬内存配额。每 30 秒记录进度。可以降低负载：

```bash
./recovery.sh start --cpu-percent 10 --max-rss-mb 256
```

CPU 允许 5–75，表示单个核心而非整机。`--run-seconds N`、`--limit N` 限制本轮时长或候选数，默认为 `0` 不限制。范围搜索不保证一定找到地址。

## 自检与集成测试

仅使用公开测试助记词，测试不读取真实配置。Python 3 仅用于集成测试：

```bash
dart analyze
dart run test/engine_test.dart
python3 test/integration_test.py
bash -n build.sh recovery.sh
```

计算源码是钱包恢复算法的独立副本；以后变更派生算法时，须同步核对两边的公开测试向量。此目录不引用外部钱包源码，独立构建不会加载 Flutter。
