# Asterkeel Wallet · 星舟钱包

Asterkeel Wallet is a Flutter cross-platform self-custodial Web3 wallet foundation covering iOS, Android, macOS, and Windows project targets.

## Current milestone

This milestone contains the first real wallet vertical slice:

- Multiple BIP39 wallets: create or import more wallets after onboarding without replacing existing ones
- Direct single EVM/TRON private-key import from the welcome screen and Settings, with masked input, network selection, validation and duplicate detection
- BIP32 EVM accounts at `m/44'/60'/0'/0/i` and TRON accounts at `m/44'/195'/0'/0/i`, with named groups, account derivation, search and persistent active-account selection
- Platform-backed secure storage through Keychain, Keystore, macOS Keychain, and Windows Credential Manager
- User-selected EVM and TRON network profiles with no RPC connection until selection
- Multi-network native balance reads through JSON-RPC after the user enables one or more networks
- A current-operation network for signing, with each network's RPC pool and current working endpoint visible in Settings
- Per-network editable ordered RPC pools, built-in free public endpoints, automatic failover, custom EVM network profiles, and Chain ID checks
- Clickable native-asset rows, searchable full asset list, and asset details with refresh/send/receive actions
- Local EVM/TRON signing and broadcast for native coins and ERC20, BEP20 and TRC20 tokens
- Recovery phrase display followed by word-position verification before a newly created wallet is saved
- Address-first asset home: linked EVM/TRON addresses, cross-chain coin totals, compact lists and USDT-based reference USD values
- Optional Moralis / Alchemy / TronGrid asset discovery with user-supplied keys and setup guides
- Simplified Chinese, Traditional Chinese and English, with system matching and persistent language selection
- Cloud backup is deliberately shown as disabled until iCloud/Google Drive integration has a secure design
- Responsive blue-accented light and dark themes with distinct desktop and phone layouts
- Receive address copy and an explicit send review form
- CSV/TSV batch import for chain + private-key rows, with validation, duplicate skipping, and secure local storage

This is not a mainnet-ready release. Swaps, WalletConnect, dApp discovery, full multi-chain adapters, hardware wallets, backup export, and security audit gates are not complete. Ethereum Mainnet, Ethereum Sepolia, Polygon Mainnet, Polygon Amoy, BNB Smart Chain Mainnet, and TRON Mainnet are selectable profiles; the user chooses which networks to view and when to connect.

## Run locally

```bash
flutter pub get
flutter run -d macos
```

### 使用构建脚本（macOS 主机）

项目根目录提供 `build.sh`，从任何目录调用都会在本项目内构建：

```bash
# 编译并运行 iOS 模拟器应用（优先已启动的 iPhone，否则自动启动一个）
./build.sh ios-sim run

# 查看可用模拟器；使用名称或 UUID 指定设备
./build.sh ios-sim devices
./build.sh ios-sim run --device "iPhone 18 Pro"

# 只编译，不启动；无参数也执行此操作
./build.sh ios-sim build

# iPhone / iPad 真机调试（先完成下方的首次配置）
./build.sh ios devices
./build.sh ios run
./build.sh ios run --device IPHONE_DEVICE_ID
./build.sh ios build

# macOS 编译、运行及发布模式
./build.sh macos build --mode release
./build.sh macos run

# 将其他参数透传给 Flutter
./build.sh ios-sim run -- --dart-define=APP_ENV=dev
./build.sh --help
```

模拟器构建产物位于 `build/ios/iphonesimulator/Runner.app`，不能安装到
真实 iPhone；模拟器仅支持 Debug 模式。`run` 包含编译、安装及启动，并保留
Flutter 调试终端：`r` 热更新、`R` 重启、`q` 退出、`d` 脱离并保持应用运行。
同名模拟器存在多个时，用 `devices` 输出中的 UUID 指定。

需要完整 Xcode、已安装的 iOS Simulator runtime，以及 PATH 中的 Flutter
（也会尝试 `$HOME/develop/flutter/bin/flutter`）。可通过
`FLUTTER_BIN=/path/to/flutter ./build.sh ios-sim run` 指定 SDK。
脚本自动补充 Homebrew 的命令搜索目录，以查找 CocoaPods。

### iPhone / iPad 真机首次配置

1. 用数据线连接并解锁设备，在 iPhone 上确认“信任此电脑”；首次建议使用 USB。
2. 在 iPhone 的 **设置 → 隐私与安全性 → 开发者模式** 中开启，按提示重启并确认。
   如果找不到此选项，先在 Xcode 的设备管理窗口中完成连接和配对。
3. 用 Xcode 打开 **ios/Runner.xcworkspace**，在 **Xcode → Settings → Apple Accounts**
   登录 Apple 账号。选择 **Runner target → Signing & Capabilities**，启用
   **Automatically manage signing**，Team 选择自己的开发团队或 Personal Team。
   如果 Bundle Identifier 注册冲突，把 `com.example.stoneWallet` 改成自己唯一的标识。
   项目已有 Team 配置；脚本保留它，首次使用仍需确认是当前账号可使用的团队。
4. 在 Xcode 选择已连接的真机，等待设备准备完成；若出现证书信任提示，在手机的
   **设置 → 通用 → VPN 与设备管理** 中信任对应开发者。如果弹出“本地网络”权限，
   允许用于 Flutter 调试连接。
5. 运行 `./build.sh ios devices`，随后执行 `./build.sh ios run`。
   只有一台可用真机时自动选择，多台时通过 `--device` 指定 ID 或完整名称。
   脚本仅选择 Flutter 识别到的可用 iOS 真机，不会选中模拟器。

个人 Apple 账号可用于本机真机测试，无需先购买付费会员。后续可在 Xcode 配对设备后
配置无线调试；日常排查连接问题时先使用 USB。
详见 [Flutter 官方 iOS 真机配置说明](https://docs.flutter.dev/platform-integration/ios/setup)。

真机的 `build` 默认也为 Debug；可通过 `--mode release` 构建 Release，后者不支持热更新。
`build` 仅生成应用；`run` 执行编译、安装和调试。真机需要有效开发签名，模拟器产物不能
直接安装到 iPhone。`./build.sh ios build -- --no-codesign` 可仅验证未签名的真机编译，
生成的应用不能直接安装调试。

For iOS or Android, first start a simulator/emulator or connect a physical device,
then run `flutter devices`. Use the actual device ID from its output with
`flutter run -d DEVICE_ID` (replace `DEVICE_ID`); `ios` and `android` are platform
names, not device selectors. If no iOS simulator runtime is installed, download it
with `xcodebuild -downloadPlatform iOS`, then open Xcode's Simulator/Device Hub and
boot an iPhone simulator before listing devices again. Windows desktop builds run
on a Windows host with `flutter run -d windows`.

For a quick local check:

```bash
flutter analyze
flutter test
```

## 资产首页与语言

设置钱包密码后可创建或导入钱包，完成后进入资产页。手机底部提供「资产 / 账户 / 动态」，
桌面侧栏还提供「Omni」（macOS）和「设置」。设置作为独立页面打开，
返回保留视图、币种选择、筛选、搜索内容及滚动位置。外观设置支持跟随系统、浅色、深色，默认跟随系统并记住选择；系统深浅色变化会即时生效。

设置采用独立导航栈，分为钱包与账户、资产、网络与数据、安全与备份、通用五个分类。
首页顶部固定搜索入口，提供语言、资产展示、网络 RPC 快捷入口；详细配置逐级进入。
宽屏（≥1100）左侧显示设置目录、右侧显示当前页面，窄屏逐页返回；窗口缩放、语言
与主题切换保留当前配置页面和表单。网络列表与索引服务列表仅显示名称和状态，进入
详情后再编辑节点、查看申请指引或配置密钥。资产页的展示设置直接进入对应子页。

设置搜索在本地匹配简体中文、繁體中文、英语名称及 RPC、节点、API Key 等别名。
结果显示所属路径和非敏感当前值，点击直达并定位具体选项；返回保留本次关键词与
结果位置。搜索不索引地址、节点 URL、凭证或用户数据，不持久保存搜索历史。


资产页提供“地址总览 / 按币种”两种视图：以当前账户的关联 EVM、TRON 地址为范围，
按地址类型和已启用网络筛选。首次默认总览、简洁模式、前 5 个币种；简洁列表展示数量，
详细模式增加约合 USD。菜单可添加币种、管理网络、搜索完整列表或筛选稳定币 / 其他币种。
设置中的“资产展示”管理 3 / 5 / 10 / 全部、估值 / 稳定币优先 / 名称排序、隐藏零余额、
显示疑似垃圾资产。展开全部和搜索不改变估值合计。旧语言与 USDT/USDC 选择保留；
旧主分类默认进入新总览。NFT / RWA 仅保留类型，不查询持仓或显示空栏目。

多语言采用 [Flutter 官方方案](https://docs.flutter.dev/ui/internationalization)：
`flutter_localizations`、`lib/l10n/*.arb` 和 `flutter gen-l10n`。
设置与首次欢迎页均可选择跟随系统、简体中文、繁體中文或 English。首次默认跟随系统；
中文 Hant 脚本或 TW/HK/MO 地区使用繁体，其他中文使用简体；未支持的语言回退英语。
切换立即生效，保留当前页面、表单、账户及交易提交状态。已有钱包、账户名称保持原样，
新建默认名称使用创建时的语言；助记词、私钥、地址、合约、哈希及符号均不翻译。

偏好单独保存在 `stone_wallet.v1.app_preferences`（version 1），字段为
语言、外观模式、视图、显示模式、条数、排序、资产 / 地址 / 网络筛选及选中币种；旧 `category / family`
字段保留兼容。通过串行队列保存，避免快速操作覆盖其他偏好。
无效字段按项回退，读取失败不会阻止钱包加载；保存失败显示提示。此改动不迁移或改写
钱包密钥、账户名称、代币列表及网络记录。

核心错误通过 `MessageCode` 和参数传到界面后翻译；余额状态由枚举表示。
金额继续使用 BigInt 精确计算，展示分组在字符串上完成。广播结果不确定时保留交易
哈希并禁用再次提交，语言切换不解除此状态。所有测试使用公开测试助记词和模拟 RPC，
不进行真实转账。

```bash
flutter gen-l10n
flutter analyze
flutter test
./build.sh ios build -- --no-codesign

# 生成三种语言的手机、桌面、深浅色和 1.3 倍字体预览（macOS）
flutter test test/preferences_localization_test.dart \
  --dart-define=RENDER_LOCALES=true --plain-name='preview and all messages'
# 输出：build/locale-previews/
```

## Networks and assets

### Address overview, per-coin view and valuation

The default overview groups assets across the current account's linked addresses,
not every account in a mnemonic wallet. Its compact reference-value header replaces
the old gradient hero and distribution ring. Lists default to five coins and can be
expanded or searched; tapping a coin opens its per-chain view, and tapping a chain
opens the existing native or token details. Zero balances can be revealed in display
settings; failed and pending balances are never treated as zero.

`PortfolioHolding` carries the chain, actual address, raw units, asset identity,
state and RPC/indexer source. Known coin identities can aggregate across chains;
unrecognized tokens retain chain/contract identities even when their tickers match.

`BinanceQuoteService` reads public USDT spot markets without an API key. ETH, BNB,
POL, TRX and USDC use their explicit market mapping; canonical USDT-family contracts
use a reference price of 1. Values use **1 USDT ≈ 1 USD**, not a separately sourced
fiat rate. Quotes cache for 60 seconds; a failed refresh can retain a marked stale
quote for up to five minutes, after which it is excluded. Unmapped assets keep their
quantities and show no price. Partial coverage is labeled **已估值合计**; testnet
balances are excluded. Market requests contain only symbols, never account addresses.
All multiplication and sums use BigInt-backed exact decimals; rounding is for display.
See [Binance's market-data-only API](https://developers.binance.com/en/docs/products/spot/faqs/market_data_only).

The default catalog contains Ethereum USDT, TRON USDT, BNB Chain Binance-Peg
BSC-USD (shown as USDT), and Polygon USDT0. The latter two versions are labeled
explicitly. USDT-family quantities are summed with exact BigInt arithmetic across
6- and 18-decimal units. Coin quantities and reference USD values are separate; the latter use the USDT
market assumptions described above. Only registered chain/contract pairs enter
stablecoin totals; a custom token named USDT cannot inflate them. Testnet tokens
are excluded from the aggregate.

Click **添加币种** to show/hide the presets or add Circle USDC on Ethereum/Polygon.
**添加自定义代币** accepts a network and contract, reads its symbol and decimals
from that chain, then requires **确认添加**. ERC20/BEP20 and TRC20 queries are
read-only while querying balances and adding tokens. Token
preferences persist locally under `stone_wallet.v1.watched_tokens`, separately
from wallet secrets. Corrupt preference records are reported rather than silently
replaced. Wallet keys and existing network settings are preserved.

RPC queries run only on enabled networks. Reading metadata for a custom contract is
an explicit connection check. Unknown or failed values remain `—`; errors and
reference assumptions live in the compact information sheet. Switching accounts or
changing networks discards old responses. Adding or hiding watched tokens refreshes
their RPC balances.

### Optional asset indexers

In **设置 → 资产索引服务**, each provider has setup steps, key signup, official docs,
plans, connection testing and secure key entry. Nothing is queried until the user
saves and enables a configuration for an enabled supported network.

| Provider | Integrated networks | Guide |
|---|---|---|
| Moralis | Ethereum, Polygon, BNB Chain | [Token balances](https://docs.moralis.com/data-api/evm/wallet/token-balances) |
| Alchemy | Ethereum, Polygon | [Token API](https://www.alchemy.com/docs/reference/token-api-quickstart) |
| TronGrid | TRON TRC20 | [Indexed balances](https://developers.tron.network/reference/get-trc20-token-balances-by-address) |

One provider is assigned per chain; saving a replacement updates that assignment.
Service keys are stored separately in platform secure storage under
`stone_wallet.v1.asset_indexer_configs`. Enablement sends that chain's linked public
address to the selected provider. Keys can be changed, disabled or deleted. Provider
plan limits remain linked to their current pricing pages rather than hard-coded quotas.

Discovery fetches up to five 100-item pages per chain initially. Remaining cursors
show **继续加载资产** and incomplete coverage; repeated cursors and invalid records
remain explicitly incomplete. Results are deduplicated by address/chain/contract,
with watched RPC holdings taking precedence. Discovered tokens can be added to the
watched catalog from details. Only identity-mapped tokens receive market prices;
indexer-provided USD values and matching ticker names are not used to guess prices.
Explicit spam flags are hidden by default, with a setting to reveal them.

Discovery caches are in memory for the current account and are cleared on account,
network or credential changes; late replies are discarded. Indexer outages never
remove the watched-asset RPC path or affect the native signer. Tests use synthetic
responses for authentication, pagination, duplicate holdings, malformed metadata,
quota errors, account races, exact valuation, stale quotes and setup flows.

Token details show the exact contract, chain, decimals, account address and receive
QR. Choose **发送** on the asset home or in asset details to transfer native coins
and ERC20, BEP20 or TRC20 tokens, including USDT on BNB Smart Chain and TRON.
The review displays the sender, recipient, chain, amount, token contract and
estimated native fee. Signing and broadcast start after confirmation. Use the
returned hash to check chain inclusion and execution in the explorer.

Sources: [Tether's contract registry](https://tether.to/en/supported-protocols/),
[BNB Chain token mapping](https://explorer.bnbchain.org/asset/USDT-6D8),
[USDT0 Polygon](https://usdt0.to/ecosystem/polygon),
[Circle USDC registry](https://developers.circle.com/stablecoins/usdc-contract-addresses),
[TRON read-only contract calls](https://developers.tron.network/docs/smart-contract-interaction).

`flutter test test/stablecoin_test.dart` checks amount aggregation, spoofed symbols,
preferences, ABI calls, failover, account-response races and the add-token flows.
To render synthetic-data previews on macOS:

```bash
flutter test test/stablecoin_test.dart --dart-define=RENDER_STABLECOINS=true
# Output: build/stablecoin-previews/
```

### BNB Smart Chain and TRON

Enable **BNB Smart Chain** or **TRON** in the network selector. BSC uses Chain ID
56, BNB and the existing EVM account address. TRON uses the standard
`m/44'/195'/0'/0/i` derivation path and a Base58Check `T…` address, distinct from
that mnemonic account's EVM address. Existing mnemonic wallets automatically have
both addresses; adding accounts advances the same account index on both paths.
Private-key imports accept TRON in single and batch imports and derive its address
from the exact imported key. The header, receive QR, copy action, wallet manager,
asset details and Settings follow the current network's address and path.

TRX balances and transfers use SUN (1 TRX = 1,000,000 SUN). TRON validates the
mainnet genesis block for every endpoint, handles unactivated accounts as zero,
and rejects malformed replies rather than reporting a zero balance. Native TRX
transfers are encoded locally as `TransferContract` protobuf, SHA256-hashed and
signed on-device with secp256k1. No private key or mnemonic is sent to an API.
Retries reuse the identical signed transaction; uncertain broadcasts retain their
hash and block resubmission. Stale reference blocks are rejected. TRON API errors,
rate limits and network mismatches trigger the next configured endpoint.

TRX transfers may consume TRX when bandwidth is insufficient, and transferring to
an unactivated address can incur activation fees. This release supports the native
assets **BNB and TRX** and BEP20/TRC20 transfers. TRC20 uses the sender's native TRX
balance and available Energy and Bandwidth to estimate the fee. Staking and TRON
multisignature permissions are outside this transfer flow. Automated verification
uses synthetic keys and mock RPC responses.

Network references: [BNB configuration](https://docs.bnbchain.org/bnb-smart-chain/developers/wallet-configuration/),
[TRON addresses](https://developers.tron.network/docs/account),
[TRON mnemonic path](https://tronweb.network/docu/docs/5.2.0/API%20List/utils/fromMnemonic/),
[TRON protocol](https://github.com/tronprotocol/protocol/blob/master/core/Tron.proto),
[TRON networks](https://developers.tron.network/docs/networks),
[PublicNode TRON gateway](https://tron.publicnode.com/).

`flutter test test/tron_test.dart` verifies address vectors, migration compatibility,
precision, local transaction contents, recoverable signatures, failover and UI
address/amount behavior with public test credentials and mocked HTTP.

### Wallets and accounts

Click the current wallet name at the top, or **设置 → 管理钱包与账户**, to open
**钱包管理**. The model follows the wallet/account grouping described in
[OKX's wallet management guide](https://web3.okx.com/zh-hans/help/how-do-i-manage-my-wallet-app):

- A mnemonic wallet owns one recovery phrase and can derive **账户 1, 账户 2, …**
  with **添加账户**. The form allows editing the full EVM and TRON BIP32 paths
  separately, including hardened components and large indices such as
  `m/44'/195'/0'/0/925183485`. Defaults continue with unused standard paths.
  Paths are validated and duplicate paths in the same wallet are rejected.
  A private-key wallet has one account and does not expose account derivation.
- **创建新钱包** offers a recovery-phrase wallet and a private-key wallet.
  For the recovery-phrase wallet, verify the requested words before saving.
  For the private-key wallet, choose a network, back up the locally generated
  key, then confirm to save and open the wallet.
- **导入钱包** offers mnemonic, single private-key and batch private-key import.
  Different mnemonic phrases create independent wallet groups; importing the
  same phrase selects its existing first account and preserves all derived
  accounts and names. Settings exposes create and import actions too.
- Rename wallets and accounts with their edit buttons, search by wallet/account
  name or address, copy public addresses and select any account. The header,
  assets, receive address and signing account follow the selection. Settings
  shows the selected account's actual derivation path. Selection survives restart.

Wallet secrets, account indices, per-chain derivation paths, names and selection
are saved together in one versioned platform-secure-storage record (`stone_wallet.v2.wallet_book`). Legacy
single-mnemonic and batch-private-key records are validated and migrated together;
their original secure-storage keys are retained as a recovery copy. Invalid
records or failed writes do not silently discard or replace existing wallets.
Mutations and reads are serialized to prevent concurrent derivations from reusing
an index. The original address and network configuration are preserved.

Recovery phrases restore the same deterministic addresses; account names and the
number of locally added accounts are local metadata. After restoring a phrase on
a fresh installation, use **添加账户** to recreate its additional addresses in
order, or enter the original full paths for custom accounts. Keep custom paths
with your offline recovery records. On macOS, SQLCipher schema version 6 stores
these paths with the addresses; older accounts retain their original standard
paths after migration.

### 钱包管理与删除

左侧「钱包」进入分页管理页，可组合搜索和链、平台、类型筛选，并按资产估值、
名称或添加时间排序。顶部钱包入口提供快速切换及「钱包管理」入口。点击钱包行
查看账户、地址和分页别名，通过「使用此账户」切换签名账户。

「查询全部余额」手动启动后台扫描，支持暂停和继续。余额及查询时间保存在
本机加密存储中，重启后可查看。链筛选限定估值范围，查询失败保留上次成功值
及时间，并显示结果不完整。macOS 使用 SQLCipher 分页读取余额和管理数据。

支持跨页勾选、本页全选和全部筛选结果删除，确认前显示固定的影响清单及数量。
钱包详情可删除整个钱包或编号大于 0 的派生账户。删除会清理当前钱包簿的
密钥记录、别名、索引和余额缓存，既有迁移恢复来源保留。派生编号只递增，
删除末尾账户后新增账户会使用新编号。全部钱包删空后显示欢迎页。

`flutter test test/wallet_management_test.dart test/custom_derivation_test.dart` checks custom paths, address/signature recovery, migration, failed writes,
duplicate imports, concurrent derivation, renaming, search, switching and restart.
`flutter test integration_test/wallet_management_test.dart -d DEVICE_ID` checks
the complete native flow with only synthetic in-memory wallet data.

To import one existing account, choose **导入私钥**, select a network and enter a
64-character hexadecimal EVM/TRON private key (an optional `0x` prefix is accepted).
The key is saved in platform-backed secure storage; successful import activates
the account and connects to the selected network for its balance. Invalid or
duplicate imports stay in the form for correction. Existing mnemonic and imported
accounts remain available in the wallet picker as **主钱包** and **私钥账户**.
Single and batch imports share the same storage, including existing batch data.

### OmniVault 旧版错误地址兼容

在「钱包管理 → 添加账户」勾选「OmniVault 旧版地址模式（仅查看）」，
按填写的 EVM/TRON 路径复现旧版 `Keccak256(0x04 || X || Y)` 地址算法。
账户列表及资产页会标记「旧版哈希错误」，可查询旧地址余额，并显示派生密钥
实际控制的标准地址。模式随账户保存，macOS SQLCipher schema 4 自动迁移旧库。

这只能复现地址，不能通过修改钱包获得错误地址的资金控制权。应用禁止这类账户
转账、请求收款及导出冒充该地址控制密钥的私钥。可选的「核对旧地址与路径」会在
本机检查所填路径和 `195'/0'`、`60'/0'`、`60'/1'` 历史分支，分别标记标准地址匹配、
错误哈希匹配和未匹配。标准地址匹配时，可使用真实路径并关闭旧版模式添加正常账户。
助记词及私钥不会发送给服务端，核验结果只包含公开地址和路径。

### Mac 和 Android 上管理 OmniVault 平台地址库

从「账户 → Omni」进入。欢迎页也提供直接进入 Omni 的入口。在 OmniVault 的
「地址库 → 库存与设备」登记设备公钥和指纹，选择「平台专属地址库」并授权平台。
在钱包中选择「添加连接」，填写连接名称、HTTPS 服务地址、服务器通信公钥和独立
核对的 SHA‑256 指纹。每台服务端分别登记设备和授权平台。可保存多个连接，
平台按服务端分组列出，点击平台打开对应地址库。旧版连接会自动加入列表，
暂时不用的连接可归档后恢复。

钱包设备对接以 OmniVault 服务端仓库的 `docs/ADDRESS_POOL_EXTERNAL_INTEGRATION.md`
及 `/internal/v2/vault/` 地址库接口、`/internal/v1/device/` 设备业务接口为准。服务端 `docs/openapi.yaml` 描述平台业务
`/v1/` 接口，使用独立的 API Key/Secret 鉴权。钱包使用登记的设备 RSA 密钥，
统一校验签名后的原始响应，并在同步日志保留请求 ID、HTTP 状态及可核对的错误类型。

在连接卡片打开「备份与自动管理」。验证本地备份位置并启用后，现有和以后获准接入地址库的平台都会自动恢复或创建独立的 BIP‑39 钱包。也可进入平台手动生成或导入助记词，每批支持 1–1,000 个 BSC 或 TRON 地址。同步可查看库存、阈值和已分配地址。
新地址库使用 `m/44'/60'/2'/0/i`（BSC）和 `m/44'/195'/2'/0/i`（TRON）。
Mac 将助记词保存在本机 SQLCipher 钱包簿，Android 使用钱包密码派生的密钥加密助记词，并在 Android Keystore 保存设备签名密钥。OmniVault 地址库只接收公开地址。
导入助记词用于新建地址库。已有批次和索引用 `.akpool` 恢复。换机时重新登记设备，恢复后的历史
地址仍使用原助记词，新增地址从新助记词派生。

平台「操作」显示所选链的下一个派生索引。批次详情显示实际使用的索引范围。
「检查待续传批次」检查手动上传批次的服务器回执，将本机的未确认记录更新为已入库，
并显示还可上传或需要先备份的批次数。可继续使用上传队列发送同一批次。
自动补库批次沿用原租约与回执恢复流程。

Android 可用 `./build.sh android build` 构建，安装后可独立登记设备和运行地址库管理。
授权在线心跳或后台补库后，Android 使用带通知的前台服务运行任务。
已授权任务会在设备重启且系统允许启动服务后恢复。Android 使用应用专属目录保存自动本地备份，
也可手动导入导出 `.akpool` 或配置 S3。Mac 继续提供按平台的自动归集。

### macOS 上导入 OmniVault 私钥

在欢迎页或「设置 → 钱包 → 导入钱包」中选择「批量导入私钥表格」，打开
OmniVault 导出的 UTF-8 CSV。文件应包含 `platform`、`uid`、`chain`、
`address`、`private_key`、`key_status`、`reason`。应用会在本机核对 BSC
和 TRON 主网地址，按源文件行号显示预览，确认后保存有效记录。

新钱包以「平台 · UID」命名。同链同地址的其他来源保存为别名。在钱包管理中可按
平台或 UID 前缀搜索，改名后也可通过原别名找到钱包。点击钱包旁的别名按钮可查看完整列表。
macOS 钱包簿使用 SQLCipher 加密，数据库密钥保存在本机 Keychain。首次打开新版时会迁移已有钱包。
旧的双列 CSV/TSV 和单条私钥入口仍可使用。

macOS 构建通过 Swift Package Manager 使用 SQLCipher Community Edition，
遵循其 [BSD 许可证](https://github.com/sqlcipher/SQLCipher.swift/blob/4.20.0/LICENSE.md)。

Choose a network name in **Manage Networks** to set the operation chain; checkboxes
enable additional chains for balance viewing. Click **Save** to connect. Syncing,
success and failure are tracked independently per chain; unavailable balances show
`—`, not zero.

Use **Edit RPC** for any enabled network or **Add Custom Chain** in Settings (also
available in Manage Networks). Configure the name, Chain ID, native symbol, RPC URLs,
optional explorer URL and testnet flag. Saved profiles and RPC overrides survive
restarts and work with batch private-key imports by network name or Chain ID.
Custom profiles use the EVM signer and 18-decimal native-asset model. Built-in TRON
uses its own HTTP API, address derivation, six-decimal SUN amounts and signer;
Bitcoin, Solana and additional protocols need separate adapters. EVM RPCs verify `eth_chainId` before reads and signing; TRON HTTP APIs verify the
mainnet genesis block.

### Automatic RPC failover

The defaults in `lib/wallet_core.dart` include two free, keyless public endpoints
for each built-in network (TRON uses HTTP API roots):

| Network | First endpoint | Backup endpoint |
| --- | --- | --- |
| Ethereum | `https://eth.drpc.org` | `https://ethereum-rpc.publicnode.com` |
| Ethereum Sepolia | `https://ethereum-sepolia-rpc.publicnode.com` | `https://rpc.sepolia.ethpandaops.io` |
| Polygon | `https://polygon.drpc.org` | `https://polygon-bor-rpc.publicnode.com` |
| Polygon Amoy | `https://polygon-amoy.drpc.org` | `https://polygon-amoy-bor-rpc.publicnode.com` |
| BNB Smart Chain | `https://bsc-dataseed.bnbchain.org` | `https://bsc-rpc.publicnode.com` |
| TRON | `https://api.trongrid.io` | `https://tron-rpc.publicnode.com` |

Sources: [dRPC](https://drpc.org/docs/ethereum-api),
[PublicNode](https://www.publicnode.com),
[Polygon network docs](https://docs.polygon.technology/pos/reference/rpc-endpoints),
[Sepolia chain registry](https://github.com/ethereum-lists/chains/blob/master/_data/chains/eip155-11155111.json).
These are shared services with provider rate limits; availability depends on the
local network and the provider. They do not include a private Alchemy API key.

Enter one HTTP/HTTPS RPC per line in **编辑 RPC**. Order sets priority and duplicate
URLs are removed. **恢复内置免费节点** restores the shipped list; click Save to apply.
Each chain uses its own pool, remembers its last working endpoint for that running
service, and tries the next endpoint on timeout, HTTP/rate-limit errors, malformed
responses, JSON-RPC errors or a mismatched Chain ID. Every EVM endpoint is checked
against the network's Chain ID before balance reads, signing preparation and
broadcast; TRON endpoints instead validate the mainnet genesis block. Each EVM chain check/operation and each TRON HTTP request has a five-second timeout; one pass
through the pool is attempted, with no endless retry. All-node failures leave the
balance unavailable (`—`) and show an error. No RPCs are contacted before a chain
is enabled or the user explicitly starts a connection check.

Old single-URL settings automatically gain the built-in backups. Existing custom
URLs stay first; the retired Cloudflare/Polygon default URLs are replaced. A new
explicitly saved pool is respected, even if it contains only one URL.

Transaction preparation can fail over before signing finishes. Broadcast retries
always reuse identical signed bytes and the same transaction hash; failover does
not re-sign with a new nonce. If every broadcast attempt fails, the send panel
shows the locally calculated transaction hash and disables another signature in
that panel until the user checks the status. Successful broadcast is still not a
confirmation that the transaction has been mined.

`flutter test test/rpc_failover_test.dart` verifies failover with simulated nodes;
the following opt-in native test reads balances using synthetic public test data
and first forces a failed endpoint before trying the built-in public nodes:

```bash
flutter test integration_test/rpc_failover_test.dart -d macos
```

Coin rows open per-chain lists, whose rows open the corresponding asset details.
Native details retain refresh, receive, send and current-chain actions.
Android release includes Internet permission and allows user-configured HTTP RPCs;
iOS permits these HTTP RPC connections through its transport configuration.

## Responsive layout checks

The welcome screen splits at 1000 logical pixels. The wallet has no phone bottom navigation. It uses a compact rail from 760 and a
full two-item sidebar from 1100; the linked-account header and Settings entry remain
fixed above the asset scroller. macOS starts at 1200×800 with an 800×600 minimum content size.

`flutter test test/responsive_layout_test.dart` covers both themes, 1.3× text,
breakpoint boundaries, keyboard insets, wallet switching, and long scrolling lists.
Mobile mnemonic import opens without autofocus; tap the input to show the native
keyboard. Panel results resolve after the old route's exit transition and removal,
so callers do not replace a page while its input/selection overlays are still
mounted. Close/submit actions release input focus before popping the route.
`flutter test test/ios_lifecycle_test.dart` checks rapid close, swipe dismissal,
selection menus, keyboard insets, import completion and route disposal ordering.
`flutter test integration_test/import_lifecycle_test.dart -d DEVICE_ID` checks the
native import flow using only in-memory synthetic data.
To render the desktop and phone welcome/assets/settings previews using a local CJK font:

```bash
flutter test test/responsive_layout_test.dart \
  --dart-define=RENDER_LAYOUTS=true \
  --dart-define=LAYOUT_FONT=/absolute/path/to/cjk-font.ttf \
  --name='(1200px|390px).*scale 1.0'
```

Previews are saved under `build/layout-previews/` using synthetic test wallet data.
The macOS sandbox permits outbound RPC connections and access to user-selected files for imports and encrypted backup export.

On macOS the login keychain protects one key for the SQLCipher wallet database.
Preferences, OmniVault device identity, connection settings and backup credentials
use that database. Startup can request keychain access once. If the database is
locked, choose **Unlock now** to authorize access in the macOS dialog. Cancelling
returns to the same screen and the button is available again. Background jobs
share the open database. Exporting a platform recovery phrase
requires a separate, explicit owner verification.

Older releases stored individual items in the login keychain. On upgrade the
wallet imports the items it can read silently, including the original device
identity. If macOS requires individual approval, an existing database wallet
stays available. The wallet remembers approvals in its encrypted database and
rechecks item modification dates when it reopens. An unread old value is protected
from overwrites. OmniVault can resume once its device and settings are available.
The import keeps the originals and completes when every item is available.
A local update can defer automatic keychain prompts until a chosen time by setting
`--dart-define=ASTERKEEL_KEYCHAIN_QUIET_UNTIL=<ISO-8601 instant>` at build time.
**Unlock now** and **Continue import** are available during that period. Each click
can request access to one item. **Check again** always checks silently.

To verify the actual native secure-storage path with temporary synthetic data:

```bash
ASTERKEEL_TEST_DATABASE="$(uuidgen)" flutter test integration_test/secure_storage_test.dart -d macos
```

The macOS test requires an isolated test database and uses a synthetic key.
Rebuild and relaunch with `flutter run -d macos` after changing native dependencies
or signing configuration.

## Next production milestone

1. Move key derivation/signing into an audited native/Rust core with zeroization and hardware-backed key wrapping.
2. Add chain allowlists, nonce/fee simulation, transaction history indexing, and phishing/contract-risk checks.
3. Add token support, WalletConnect v2, multi-chain adapters, hardware wallets, recovery verification, and independent security audits before enabling mainnet.

### 低负载持续恢复脚本

钱包侧栏和未创建钱包时的首页均可进入独立的「地址恢复」页面，手动填写助记词、
可选的 BIP39 密码、CHAIN_XPUB 和目标 TRON/EVM 地址。搜索完全在本机运行：

- 「账户编号递增」固定末尾地址索引，按账户编号 0、1、2……搜索固定的历史路径分支。
- 「地址索引递增」固定填写的基础路径，按末尾索引 0、1、2……派生；两种模式均可设置起止范围。
- 默认使用单计算线程、约 25% 单核负载，可调整至 5–50%；每 5 秒保存进度，暂停或退出时保存当前位置。
  切换页面不会中断搜索，重新打开应用后需手动继续。新增内存超过 128 MiB 时自动暂停。
- 输入、历史任务和匹配私钥保存在 macOS SQLCipher 加密数据库（schema 6），
  私钥默认隐藏，可单独查看、复制或导出仅当前用户可读的 JSON 结果。导出结果不包含助记词。

CHAIN_XPUB 仅用于核验公开地址及与助记词的对应关系，不会被当作私钥恢复成功。
结果区分标准地址匹配和旧版错误哈希匹配；错误哈希匹配的派生私钥不控制该错误地址。
设置「仅标准地址匹配时停止」后，错误哈希结果会保留并继续搜索，最多保留 32 条后暂停。
顺序搜索不会随机尝试，也不保证在给定范围内找到目标。

页面与下述命令行工具共用 `lib/recovery_engine.dart` 派生引擎。
`flutter test test/address_recovery_test.dart test/address_recovery_ui_test.dart`
使用公开测试助记词检查顺序、暂停续跑、结果、加密存储通道和页面操作。

`tool/recovery/recover_address.dart` 提供离线、可续跑的助记词派生地址搜索。
默认单计算线程、约 25% 单核负载、256 MiB RSS 上限，5 秒原子保存进度，
Ctrl+C 安全退出，同目录启动自动续跑，并限制日志大小。配置作为数据读取，
助记词和私钥不进入日志；私钥结果保存到权限为 0600 的本地文件。
标准地址匹配和旧版错误哈希匹配使用不同状态，后者不表示恢复资金控制权。
私有输入及进度放在 Git 忽略的 `.recovery-local/` 目录。
完整用法见 `tool/recovery/README.txt`。集成检查使用公开测试助记词：

```sh
dart compile exe tool/recovery/recover_address.dart -o /tmp/recover-address
python3 tool/recovery/test_recovery.py /tmp/recover-address
```

### 独立 Linux 后台多目标恢复工具

[`tool/address-recovery/`](tool/address-recovery/README.md) 可以整体复制到 Linux，
首次通过 `build.sh` 编译后使用 Bash 管理后台搜索，不依赖钱包或 Flutter。
支持多个 TRON/BSC 目标及链筛选，每命中一个立即保存并继续搜索，
全部目标标准匹配后停止；支持安全停止、状态查看和断点续跑。

### OmniVault 自动健康检查与补库

1. 添加 OmniVault 连接后，在「备份与自动管理」确认一次本地加密备份位置。已有连接可直接从连接卡片进入。默认目录由钱包管理，也可选择其他目录。仅使用本地文件时设置一次恢复密码。已有可写 S3 配置的连接会沿用保存的恢复密钥。
2. 可选的 S3 副本在同一窗口设置，支持已有存储桶、SigV4 路径式访问及指定对象前缀。配置账户需要列出该前缀和读写其对象的权限。本机服务可使用 `http://127.0.0.1:9000`，远程服务使用 HTTPS。创建恢复密钥后请单独保管，换机时选择「使用已有恢复密钥」。
3. S3 连通后，钱包会在本机加密已有助记词和完整批次历史，自动将密文副本上传到 S3，并检查已知备份目录中的旧 `.akpool`。其他位置的历史文件可通过「补入旧备份目录」一次选中。旧文件使用独立密码时，输入原密码解锁。文件在本机重新加密后上传并回读验证。钱包在应用运行期间重试未完成的备份。
4. 点击「保存并启用自动管理」。每个授权平台先查找可验证的本地和 S3 备份。找到一致的历史就恢复，全部检查成功且没有备份才生成新助记词。已有本地钱包继续使用原密钥。如果仅服务端保留旧地址，钱包同步它们并标出本机缺少对应助记词的记录。新助记词用于后续批次。
5. 连接从服务端同步各链阈值、目标库存、批量及检查间隔，再按服务端租约补库。每批先更新同一平台的本地加密文件，配置了 S3 时也验证 S3 副本，最后上传公开地址。重启或请求超时后先查询原批次回执。备份失败会暂停该平台的上传并在连接卡片和同步日志显示原因。

升级后，钱包会沿用已启用的旧平台备份设置，并在启动时检查整条连接。首选目录暂时无法写入时，钱包使用自带的本地目录保存加密文件。首选目录恢复后会自动切回并更新备份。如果本机缺少平台助记词，且唯一已知的旧备份暂时无法读取，该平台会等待原备份恢复。

新设备需在 OmniVault 登记并授权，连接同一服务和备份位置即可自动恢复。也可在「恢复指定备份」选择某个 S3 版本，或在空平台导入本地文件。每个 S3 写入来源提供最近三个已提交快照，已归档的旧文件可另行恢复。恢复保留历史地址及其助记词，并使用新种子派生后续地址。导出助记词仍需通过 macOS 身份验证。

### 资金监管与手动批量归集（macOS，BSC / TRON）

从「Omni → 平台 → 归集」进入，或在设置打开「手续费与资源」。按策略归集仅限能核验
平台归属并由本机原生 Omni 地址库密钥控制的地址。普通钱包和通过 CSV 导入到钱包簿的地址
可用「单次归集」或在统一地址详情单笔转账。
地址按链去重，保留来源、归属、签名能力和查询时间。

侧栏「归集」默认展示任务历史，右上角「新建归集」提供单次和循环两种入口。
两种模式都可以多选 BSC 和 TRON 的主币及已知代币，并按链填写收款地址。来源可选择「全部归集」，或组合多选助记词钱包、独立私钥钱包及平台。平台支持 Omni 地址库平台和导入标签。
同链地址在同一批内去重。普通钱包使用表单的收款地址，Omni 使用相应平台已启用的匹配策略及其费用限制。
缺少匹配策略、需要人工放行或不能由本机签名的平台地址会在预览中显示原因。
单次归集实时查询余额并生成预览，确认后执行一批。归集先处理代币，再从所选主币中扣除手续费和预留。预览显示不符合执行条件的地址。

循环归集提供每周、每月和大额触发三个预设。每月按启用日的日号计算，短月份使用当月最后一天。
大额触发每五分钟检查所选币种，各币种的可用余额合计超过各自阈值时归集该币种。
授权时确认来源、收款地址、币种和每轮费用上限，执行期间需保持钱包打开并解锁。可在「循环方案」暂停。
授权固定地址及匹配的 Omni 策略。新增地址需重新选择，平台归属或已授权策略改变时需重新确认。

在「手续费与资源」可为 BSC、TRON 各指定一个内部 Gas 钱包。可直接生成私钥钱包并在确认备份后绑定到该链，也可选择已有钱包。更换时沿用现有补费上限。单次归集按预览中的补费需求使用它，
并执行每个来源地址的补费上限和钱包的每日支出上限。配置 Gas 钱包本身不会发起交易。

使用自定义归集策略时，先在「手续费与资源」创建本地项目，
再批量设置项目、平台、用途、冻结和币种预留。地址库项目和分配用途可从已同步信息预填；
缺少本机密钥、停用、冻结、归属冲突和旧版错误地址只监测。订单及未分配地址需要本批次
人工放行并记录原因。

「归集策略」按项目、平台、用途、链和资产合约匹配，支持指定地址及显式优先级；同优先级冲突阻止执行。
策略默认关闭，启用前配置归集地址、费用上限；启用补费、委托或租赁时还需每日支出上限。
金额与手续费使用原始整数单位，预览会重新读取链上余额，扣除预留、保留数量和主币手续费。
选择本页或全部筛选结果后生成固定清单，确认内容包括补费、资源获取、代币转出、主币转出及资源回收。

补费来自指定的本地可签名钱包；TRON 自有委托使用已质押的 Stake 2.0 能量／带宽，默认不锁定，
任务只回收本批新增份额。资源顺序 `own,rental,burn` 可按策略调整；预览锁定所选路径和支出上限。
TRON 同时展示预计消耗和资源失效时的最大可能费用，批准上限覆盖后者；预留主币也按最大可能燃烧金额校验。
费用增加、归属改变、冻结或余额不足时暂停，保留已发生步骤。应用运行期间追踪确认并继续已批准任务；
重启后先核实原交易和租赁订单，剩余步骤需要手动继续。取消仅停止未执行步骤，仍跟踪已广播交易及必要的资源回收。

第三方租赁在「设置 → 钱包 → 手续费与资源」配置。内置编辑模板支持 HTTPS 的 GET/POST JSON 接口、
API Key 请求头和点分隔 JSON 字段映射，不执行脚本。报价字段为 `id`、`units`、`price`、`expiresAt`：
数量和价格为原始整数（价格单位 SUN），到期时间为 Unix 毫秒；下单和查询映射 `orderId`、`status`。
逐单链上付款还需报价返回 `paymentAddress`，并在 `paymentAddresses` 显式允许该地址。
`queryByClientRequestId` 仅在服务商支持按客户端请求号核实时启用。下单结果不确定时查询原单，无法核实时不重复购买。
结果无法核实时，任务显示订单号和请求编号，可记录人工核实的订单号或失败结果；处理记录单独留痕，继续执行仍需核对原订单。
API Key 单独存入平台安全存储；特殊签名、非 JSON 协议或需要交易附言的支付应增加专用适配，不能直接使用通用模板。

监管周期按项目选择启用，默认五分钟，退出应用停止；启动后补查当前余额，不把余额变化当作完整历史入账流水。
SQLCipher schema 7 增量保存监管快照、规则、批次、已签名交易、租赁订单和预算占用；链上成功需核对执行结果，
BSC 等待 finalized 区块，TRON 查询固化交易；代币转移还校验 Transfer 日志。所有签名在广播前先持久化，重试复用原签名内容。

```sh
flutter analyze
flutter test test/funds_test.dart test/fund_resources_test.dart test/fund_pool_sources_test.dart test/funds_ui_test.dart
flutter test test/transfer_test.dart test/rpc_failover_test.dart test/tron_test.dart
flutter test test/funds_ui_test.dart --dart-define=RENDER_FUNDS=true
# 合成数据界面预览：build/fund-previews/
# macOS 构建后可运行真实 SQLCipher 的隔离迁移／任务锁检查：
./tool/funds/check_native_storage.sh
```

### 钱包密码、动态验证与自动归集

首次启动新版时设置钱包密码。已有钱包的密钥、Omni 助记词及恢复任务迁入密码加密存储。
钱包默认闲置五分钟锁定，可在「设置 → 安全与备份 → 自动锁定」调整时长。人工单笔转账需要验证密码，
查看／导出密钥和批准批量归集还需要
Google Authenticator 兼容的动态码。可在「设置 → 安全与备份 → 钱包安全」绑定或更换验证器。
恢复码与钱包密码可用于重新绑定。请保管助记词、私钥和 Omni 加密备份凭证。

启用自动归集前，先为 BSC 或 TRON 在「手续费与资源」配置专用 GAS 账户和全局每日费用上限。
在 Omni 平台配置归集策略，指定用途为「用户入账」，设置固定归集地址和单笔金额上限，再做只读
试算并用密码及动态码启用。自动规则仅处理已分配的原生地址库用户入账地址，支持已配置的
自有资源和可按原请求编号对账的第三方租赁。每日自动转出及费用预算按 UTC 日计算。

macOS 13 或更新版本支持独立后台授权。在「Omni → 平台详情 → 锁定后保持在线」授权后，钱包
锁定或退出时会为该平台发送在线心跳。此授权只用于心跳。完成 Omni 钱包初始化和自动备份配置后，
可在平台详情授权「后台补库」。已试算并启用的归集规则，可从规则列表的电脑图标授予「后台归集」
权限。各项授权均使用钱包密码和已启用的动态码。首次授权后，按系统提示允许 macOS 登录项中的后台项目。

后台服务在当前 macOS 用户已登录时运行，锁定钱包或退出界面后继续。睡眠、注销或关机时暂停，
登录或唤醒后恢复。归集使用单独导入并明确分配的专用 GAS／资源账户，普通钱包的密码解密密钥和
助记词仍留在交互钱包。平台配置或租赁凭证改变后，受影响授权需要重新确认。锁定页可分别暂停保持连接、同步与补库、自动归集，并查看最近送达的在线心跳。
暂停只阻止后续作业，已提交的订单和转账仍可核对。可在「设置 → 安全与备份 → 锁定页 Omni」
控制状态是否显示，或用钱包密码与动态码恢复作业。规则或平台中的后台控制可撤销单项授权。

前台和后台共享加密任务记录。签名结果先写入记录，恢复时先查原哈希。租赁先持久化原请求编号，
恢复时查询原单，结果未知的请求不会重新下单。未授予后台权限的规则在钱包打开且解锁时执行。

macOS 已登录的桌面会话可运行以下隔离检查。脚本用合成数据库及一项临时 LaunchAgent 验证
前台进程退出和子进程被终止后恢复。钱包和内置的 Asterkeel Omni Service 需要使用同一开发签名，
以访问同一钥匙串。原生记录检查验证后台作用域、单执行者锁、租赁请求编号及签名哈希。

```sh
./tool/funds/check_background_worker.sh "/path/to/signed-debug/Asterkeel Wallet.app"
./tool/funds/check_native_storage.sh
```


### OmniVault 后台主动备库

在钱包里为已有 OmniVault 连接配置一次「备份与自动管理」。之后，在 OmniVault 的「系统设置 → 外部设备 → 查看与授权」保存平台权限，运行中的钱包会在下一轮目录检查时自动发现变更。地址库接入允许该平台备库。平台查询、入账查询、回调日志和回调重试分别控制钱包「平台业务」中可用的操作。单独开通业务查询的平台也会出现在连接下。

要为使用系统旧钱包的平台准备首批地址，在上游「地址配置 → 设备备库与模式切换」选中这台钱包和每链数量，点击「备库成功后切换为地址库」。钱包自动完成派生、备份验证和上传。回调重试会实际推送入账通知，需要在钱包确认。请求中断后再次操作会使用已保存在本机的同一请求编号。

钱包解锁并启用连接的自动管理后，会按平台上报备库能力。支持 `manual_refill_supported` 的服务通常每 5 秒检查一次备库任务，设备授权目录约每分钟更新。上游发起的任务可以独立于日常补库策略执行。钱包校验任务的设备和平台，每个批次验证本地加密文件及已配置的 S3 副本。上游复核所有业务链的库存后切换地址模式。连接旧服务端时继续使用原有地址库协议。
