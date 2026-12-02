// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get securityVerify => '验证';

  @override
  String get walletAddressChecked => '余额查询时间';

  @override
  String get walletRevealPrivateKey => '查看私钥';

  @override
  String get walletSecretHidden => '内容已隐藏';

  @override
  String get walletShowSecret => '显示';

  @override
  String get walletHideSecret => '隐藏';

  @override
  String get walletCopyPrivateKey => '复制私钥';

  @override
  String get walletPrivateKeyCopied => '私钥已复制';

  @override
  String get walletSecretCopyFailed => '复制失败，请重试。';

  @override
  String get activityStatus => '状态';

  @override
  String get securityLegacyCopies => '部分旧版钥匙串条目仍存在。下次解锁钱包时会重试清理。';

  @override
  String get securityPassword => '钱包密码';

  @override
  String get securityCreatePassword => '设置钱包密码';

  @override
  String get securityConfirmPassword => '再次输入密码';

  @override
  String get securityLocked => '钱包已锁定';

  @override
  String get securityUnlock => '解锁';

  @override
  String get securityUnlockHint => '输入钱包密码访问你的账户。';

  @override
  String get securitySetupHint =>
      '请使用 12–256 个字符。离线保管助记词、私钥和 Omni 备份凭证，忘记密码时可用来恢复钱包。';

  @override
  String get securityWrongPassword => '钱包密码不正确。';

  @override
  String get securityPasswordLength => '钱包密码需要 12–256 个字符。';

  @override
  String get securityPasswordMismatch => '两次输入的密码不一致。';

  @override
  String get securityInvalidCode => '验证码无效。';

  @override
  String get securityUsedCode => '请等待验证器生成新的动态码。';

  @override
  String get securityRetry => '尝试次数过多，请稍后重试。';

  @override
  String get securityStorageError => '无法读取或保存钱包保护数据，请检查安全存储后重试。';

  @override
  String get securityCode => '动态验证码';

  @override
  String get securityNewCode => '新验证器的动态码';

  @override
  String get securityScanFactor =>
      '使用 Google Authenticator 扫码或输入配置密钥，再用生成的 6 位动态码验证。';

  @override
  String get securityBindFactor => '绑定验证器';

  @override
  String get securityReplaceFactor => '更换验证器';

  @override
  String get securityRecoveryCodes => '恢复码';

  @override
  String get securitySaveCodes => '请离线保管恢复码。验证器丢失时，可用钱包密码和其中一枚恢复码重新绑定。';

  @override
  String get securityCodesSaved => '已保存恢复码';

  @override
  String get securityConfirmSensitive => '验证敏感操作';

  @override
  String get securityConfirmTransfer => '授权转账';

  @override
  String get securityChangePassword => '修改钱包密码';

  @override
  String get securityAutoLock => '自动锁定';

  @override
  String get securityAutoLockHint => '闲置达到所选时长后，需输入钱包密码解锁。';

  @override
  String securityAutoLockMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get securityAutoLockOff => '关闭';

  @override
  String get securityNewPassword => '新钱包密码';

  @override
  String get securityFactorEnabled => '已启用动态验证';

  @override
  String get securityFactorHint => '用于密钥导出和批量归集';

  @override
  String get securityRecoverFactor => '恢复验证器访问';

  @override
  String get securityRecoveryCode => '恢复码';

  @override
  String get securityShowPassword => '显示密码';

  @override
  String get securityHidePassword => '隐藏密码';

  @override
  String get omniLockSettings => '锁定页 Omni';

  @override
  String get omniLockShowStatus => '锁定页显示 Omni 状态';

  @override
  String get omniLockShowHint => '只显示各类作业状态。暂停入口始终可用。';

  @override
  String get omniLockStatusShown => '显示状态';

  @override
  String get omniLockStatusHidden => '隐藏状态';

  @override
  String get omniLockControls => 'Omni 状态';

  @override
  String get omniGuideRefillNext => '在 Omni 选择平台，再点「后台补库」。';

  @override
  String get omniGuideSweepNext => '选择已启用的归集规则，再点电脑图标。';

  @override
  String get omniGuideHidden => '要开启后台作业，请先解锁，再选择平台或归集规则。';

  @override
  String get omniGuideApproval => '等待 macOS 许可';

  @override
  String get omniGuideAllowInSettings => '在「登录项与扩展」允许星舟钱包在后台运行。';

  @override
  String get omniGuideOpenSettings => '系统设置';

  @override
  String get omniGuideUnlockSetup => '解锁后设置';

  @override
  String get omniGuideUnlockResume => '解锁后恢复';

  @override
  String get omniGuideResume => '已暂停，验证身份后可恢复。';

  @override
  String get omniGuideSettingsFailed => '无法打开系统设置。';

  @override
  String get omniActivityConnection => '连接状态';

  @override
  String get omniActivityCurrentTask => '当前任务';

  @override
  String get omniActivityNoConnectionRecord => '暂无连接检查记录';

  @override
  String get omniActivityNoConnections => '未配置连接';

  @override
  String get omniActivityNotChecked => '尚未检查连接';

  @override
  String omniActivityConnected(int connected, int total) {
    return '$connected/$total 个连接正常';
  }

  @override
  String omniActivityLastChecked(String time) {
    return '最近检查 $time';
  }

  @override
  String omniActivityStarted(String time) {
    return '开始于 $time';
  }

  @override
  String get omniActivityIdle => '当前无任务';

  @override
  String get omniActivityUnknown => '暂无法确认运行状态';

  @override
  String get omniActivityCheckingInventory => '正在检查库存';

  @override
  String get omniActivitySyncingAddresses => '正在同步地址';

  @override
  String get omniActivityRefilling => '正在补库';

  @override
  String get omniActivityReconciling => '正在核对归集记录';

  @override
  String get omniActivityCheckingCollection => '正在检查归集规则';

  @override
  String get omniActivityCollecting => '正在执行归集步骤';

  @override
  String get omniLockPauseAction => '暂停';

  @override
  String get omniLockRefill => '同步与补库';

  @override
  String get omniLockSweep => '自动归集';

  @override
  String get omniLockOff => '未开启';

  @override
  String get omniLockOnline => '可运行';

  @override
  String get omniLockWaiting => '后台服务暂未响应';

  @override
  String get omniLockPaused => '已暂停';

  @override
  String get omniLockUnknown => '暂无法读取状态';

  @override
  String get omniLockPauseRefill => '暂停同步与补库';

  @override
  String get omniLockPauseSweep => '暂停自动归集';

  @override
  String get omniLockPauseHint => '暂停后续作业。已提交的订单和转账仍可核对。恢复请先解锁并进入设置。';

  @override
  String omniLockPauseDone(String job) {
    return '已暂停$job。';
  }

  @override
  String get omniLockPauseFailed => '暂停失败，请重试。';

  @override
  String get omniLockResume => '恢复全部已暂停的 Omni 作业';

  @override
  String get omniLockNoPauses => '当前没有已暂停的 Omni 作业。';

  @override
  String get securityLock => '锁定钱包';

  @override
  String get activityTitle => '动态';

  @override
  String get walletAccountsTitle => '账户';

  @override
  String get walletReceive => '收款';

  @override
  String get omniCollect => '归集';

  @override
  String get omniRemoveEnvironment => '删除环境';

  @override
  String get omniRemovePlatform => '删除平台';

  @override
  String get omniRemoveLocalOnly => '从本机钱包删除此范围及本地地址库。链上资金和 Omni 服务端记录仍保留。';

  @override
  String omniRemovePlatformCount(int count) {
    return '涉及 $count 个平台';
  }

  @override
  String omniRemoveAssetCount(int addresses, int seeds) {
    return '本机已生成 $addresses 个地址，涉及 $seeds 组助记词。';
  }

  @override
  String get omniRemoveKeepAssets => '保留资产（加密备份）';

  @override
  String get omniRemoveKeepAssetsHint => '为每个含助记词的平台保存可恢复的 .akpool 文件。';

  @override
  String get omniRemoveNoBackupWarning => '没有可用备份时，删除本机助记词后可能无法动用相关地址上的资金。';

  @override
  String get omniRemoveConfirm => '确认删除';

  @override
  String get omniRemoveWithBackup => '备份后删除';

  @override
  String get omniRemoveWithoutBackup => '删除且不备份';

  @override
  String get omniRemoveBackupDestination => '选择加密备份保存位置';

  @override
  String get omniRemoveComplete => '已从本机删除。';

  @override
  String omniRemoveBackupComplete(String path) {
    return '已从本机删除。已校验的备份保存在 $path';
  }

  @override
  String get omniRemoveChanged => '地址库或平台范围已经变化，请重新查看删除清单。';

  @override
  String get omniRemoveJobs => '此范围仍有后台补库或归集授权。请先撤销相应授权，再删除。';

  @override
  String get omniRemoveBusy => '这些地址还有正在处理的交易或归集。请在作业处理完后再删除。';

  @override
  String get omniRemoveRecoverPlatform => '恢复已删除的平台';

  @override
  String get omniRemoveRecoverHint =>
      '如果你有此平台的 .akpool 备份，可以先恢复助记词和地址，再重新添加平台。';

  @override
  String get omniRemoveReaddPlatform => '仅重新添加';

  @override
  String get backgroundPresence => '锁定后保持在线';

  @override
  String get backgroundPresenceHint => '允许此设备在钱包锁定或退出后向此平台发送在线心跳。补库和归集需要各自授权。';

  @override
  String get backgroundPresenceSent => '心跳已送达';

  @override
  String get omniLockPresence => '保持连接';

  @override
  String get omniLockPausePresence => '暂停保持连接';

  @override
  String get omniGuidePresenceNext => '打开 Omni 平台详情，选择「锁定后保持在线」。';

  @override
  String omniActivityLastHeartbeat(String time) {
    return '最近心跳 $time';
  }

  @override
  String get backgroundRefill => '后台补库';

  @override
  String get backgroundSweep => '后台归集';

  @override
  String get backgroundRefillHint =>
      '允许此设备在界面锁定或退出时，从本平台现有 Omni 钱包派生地址、验证备份并补库。';

  @override
  String get backgroundSweepHint =>
      '允许这台 Mac 在界面锁定或退出时执行已批准的归集规则。手续费和资源仅使用明确选定的独立专用账户。';

  @override
  String get backgroundEnabled => '后台服务已启用';

  @override
  String get backgroundApproval => '请在 macOS 系统设置中允许后台项目。';

  @override
  String get backgroundOff => '后台项目未启用';

  @override
  String get backgroundUnavailable => '需要 macOS 13 或更新版本';

  @override
  String get backgroundMissing => '找不到钱包内置的后台项目，请重新安装应用。';

  @override
  String get backgroundInstallFailed => '暂时无法启动后台服务。请重试。';

  @override
  String get backgroundInstallRetry => '重试启动后台服务';

  @override
  String get backgroundSettings => '打开登录项设置';

  @override
  String get backgroundRevoke => '撤销后台授权';

  @override
  String get backgroundAuthorize => '授权后台作业';

  @override
  String get appName => '星舟钱包';

  @override
  String get manageWalletsTitle => '钱包';

  @override
  String get manageUpdateFailed => '更新失败';

  @override
  String get manageWalletChanged => '钱包簿已变化，请重新核对删除清单。';

  @override
  String get manageAdd => '创建或导入';

  @override
  String get managePlatform => '平台';

  @override
  String get manageAllChains => '全部网络';

  @override
  String get manageAllPlatforms => '全部平台';

  @override
  String get manageNoPlatform => '无平台';

  @override
  String get manageType => '类型';

  @override
  String get manageAllTypes => '全部类型';

  @override
  String get manageSort => '排序';

  @override
  String get manageValueSort => '资产从高到低';

  @override
  String get manageNameSort => '名称升序';

  @override
  String get manageNewestSort => '最新添加';

  @override
  String get manageMnemonicCategory => '助记词钱包';

  @override
  String get managePrivateKeyCategory => '独立私钥地址';

  @override
  String get manageRevealPhrase => '查看助记词';

  @override
  String get manageGenerateAddress => '生成地址';

  @override
  String get manageFilters => '筛选与排序';

  @override
  String get manageFiltersActive => '已筛选';

  @override
  String get manageBatchSelect => '批量选择';

  @override
  String get manageSelectionDone => '结束选择';

  @override
  String manageAddressMatches(int count) {
    return '$count 个地址';
  }

  @override
  String manageMatches(int count) {
    return '$count 个钱包';
  }

  @override
  String get manageQueryBalances => '查询全部余额';

  @override
  String manageSummaryValued(int valued, int total) {
    return '已估值 $valued / $total';
  }

  @override
  String get manageChainValueScope => '当前估值仅汇总所选网络的资产。';

  @override
  String get manageSelectPage => '选择本页';

  @override
  String get manageSelectAll => '选择全部筛选结果';

  @override
  String manageSelected(int count) {
    return '已选 $count 个';
  }

  @override
  String get manageClear => '清空选择';

  @override
  String get manageDelete => '删除';

  @override
  String get manageCurrent => '当前';

  @override
  String manageAccounts(int count) {
    return '$count 个账户';
  }

  @override
  String get manageNotQueried => '未查询';

  @override
  String get manageConfirmDelete => '确认删除';

  @override
  String get manageCancel => '取消';

  @override
  String manageDeleteCounts(int wallets, int accounts) {
    return '删除 $wallets 个钱包、$accounts 个账户';
  }

  @override
  String get manageDeleteExplanation =>
      '将从当前钱包簿移除所选记录和签名密钥，同时清理别名及余额缓存。恢复访问需要重新导入助记词或私钥。既有迁移恢复来源继续保留。';

  @override
  String get manageDeleteActive => '包含当前账户。删除后将选中剩余账户，全部删空后返回欢迎页。';

  @override
  String get manageDeleteWallet => '删除钱包';

  @override
  String get manageDeleteAccount => '删除账户';

  @override
  String get manageUseAccount => '使用此账户';

  @override
  String get msgSyncing => '同步中…';

  @override
  String get msgRefreshAssets => '刷新资产';

  @override
  String get msgManageNetworks => '管理网络';

  @override
  String get msgStablecoins => '稳定币';

  @override
  String get msgOtherCoins => '其他币种';

  @override
  String get msgAddTokens => '添加币种';

  @override
  String get msgSearchAssetsOrNetworks => '搜索资产或网络';

  @override
  String get msgNativeCoinsPayNetworkFeesUnsyncedBalancesAppear =>
      '原生币用于支付网络费用。未同步余额显示为 —。';

  @override
  String get msgTokensAreIdentifiedByNetworkAndContractMatching =>
      '按网络与合约区分代币；同名代币不会自动合并。';

  @override
  String get msgNoMatchingAssets => '没有匹配的资产。';

  @override
  String msgAssetDetails(String p0) {
    return '$p0 资产详情';
  }

  @override
  String get msgSend => '发送';

  @override
  String get msgReceive => '接收';

  @override
  String get msgUseThisNetwork => '设为当前链';

  @override
  String get msgRefreshBalance => '刷新余额';

  @override
  String get msgNetwork => '网络';

  @override
  String get msgWalletAddress => '钱包地址';

  @override
  String get msgRpcUrl => 'RPC 地址';

  @override
  String get msgBlockExplorer => '区块浏览器';

  @override
  String get msgExplorerLinkCopied => '浏览器链接已复制';

  @override
  String get msgCopyExplorerLink => '复制浏览器链接';

  @override
  String get msgSystemDefault => '跟随系统';

  @override
  String get languageSimplifiedChinese => '简体中文';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get msgLanguage => '语言';

  @override
  String get msgPreferencesCouldNotBeSavedPreviousSettingsMay =>
      '偏好未能保存，重启后可能恢复旧设置。';

  @override
  String get msgYourKeysYourWallet => '你的密钥，\n你的钱包。';

  @override
  String get msgManageYourOnchainAssetsCreateAWalletOr =>
      '轻松管理你的链上资产。\n创建钱包，或导入已有账户，即可开始。';

  @override
  String get msgSelfCustodyWallet => '自托管钱包';

  @override
  String get msgTransactionsAreSignedOnThisDeviceYouControl =>
      '交易在本机签名，密钥由你掌握。';

  @override
  String get msgSecureDeviceStorage => '系统安全存储';

  @override
  String get msgRecoveryCredentialsStayInThisDeviceSSecure =>
      '恢复凭证保存在本机系统安全存储中。';

  @override
  String get msgChooseYourNetworks => '网络由你选择';

  @override
  String get msgRpcConnectionsStartOnlyAfterYouEnableA => '启用网络后，才会连接对应的 RPC。';

  @override
  String get msgGetStartedWithWallet => '开始使用星舟钱包';

  @override
  String get msgChooseHowToGetStarted => '选择适合你的方式';

  @override
  String get msgCreateWallet => '创建新钱包';

  @override
  String get msgImportRecoveryPhrase => '导入助记词';

  @override
  String get msgImportPrivateKey => '导入私钥';

  @override
  String get msgImportPrivateKeyFile => '批量导入私钥表格';

  @override
  String get msgCsvTsvColumnsChainPrivateKey => 'CSV / TSV · 包含「链」「私钥」两列';

  @override
  String get msgKeepYourRecoveryPhraseAndPrivateKeysSafe =>
      '请妥善保管助记词与私钥，它们是恢复钱包的凭证。';

  @override
  String get msgNetworksAndRpc => '网络与 RPC';

  @override
  String get msgNoNetworkSelectedEnableANetworkToQuery => '尚未选择网络。启用网络后才会查询余额。';

  @override
  String get msgTransactionNetwork => '当前操作链';

  @override
  String get msgTestnet => '测试网';

  @override
  String get msgMainnet => '主网';

  @override
  String endpointCount(int p0) {
    return '$p0 个节点 · 失败自动切换';
  }

  @override
  String get msgActiveEndpoint => '当前可用节点';

  @override
  String get msgSyncingMore => '○ 同步中…';

  @override
  String get msgRpcConnected => '● RPC 已连接';

  @override
  String get msgNotSynced => '○ 尚未同步';

  @override
  String get msgEditRpc => '编辑 RPC';

  @override
  String get msgAddCustomNetwork => '添加自定义链';

  @override
  String get msgWalletSecurity => '钱包安全';

  @override
  String get msgAccountSource => '账户来源';

  @override
  String get msgDerivationPath => '派生路径';

  @override
  String get msgPrivateKeyImport => '私钥导入';

  @override
  String get msgRecoveryPhrasesAndPrivateKeysRemainInSecure =>
      '助记词与私钥仅保存在本机安全存储中，请自行保管恢复凭证。';

  @override
  String get msgWalletManagement => '钱包管理';

  @override
  String walletAndAccountSummary(int p0, int p1) {
    return '$p0 个钱包 · $p1 个账户\n创建、导入更多钱包，或在助记词钱包下继续添加账户。';
  }

  @override
  String get msgManageWalletsAndAccounts => '管理钱包与账户';

  @override
  String get msgChooseFileToImport => '选择表格导入';

  @override
  String get msgBackup => '备份';

  @override
  String get msgIcloudGoogleDriveBackupNotConnected =>
      'iCloud / Google Drive 云备份（暂未接入）';

  @override
  String get msgKeepYourRecoveryCredentialsInASecureOffline =>
      '请将恢复凭证妥善保存在离线安全位置。';

  @override
  String get msgOnchainAssets => '链上资产';

  @override
  String get msgViewAll => '查看全部';

  @override
  String get msgAssets => '资产';

  @override
  String get msgBalance => '余额';

  @override
  String get msgStatus => '状态';

  @override
  String get msgSynced => '已同步';

  @override
  String msgNetworksQueried(String p0, int p1) {
    return '$p0/$p1\n链已查询';
  }

  @override
  String get msgQueriedBalanceDistribution => '已查询余额分布';

  @override
  String get msgStablecoinOverview => '稳定币总览';

  @override
  String get msgRefreshStablecoins => '刷新稳定币';

  @override
  String msgCurrentAccount(String p0) {
    return '当前账户 · $p0';
  }

  @override
  String msgTrackedTotal(String p0) {
    return '已展示 $p0 总量';
  }

  @override
  String get msgQueriedSubtotal => '已查询合计';

  @override
  String msgNetworksQueriedMore(String p0, int p1, String p2) {
    return '$p0/$p1 条链已查询$p2';
  }

  @override
  String get msgFullySynced => ' · 已完整同步';

  @override
  String get msgCoverageIsIncomplete => ' · 余额可能尚未完整';

  @override
  String get msgIncludesTrackedUsdtBinancePegVersionsTokenQuantities =>
      '含已展示的 USDT0 / Binance-Peg 版本；仅按代币数量汇总，不是美元估值。';

  @override
  String get msgOnlyAddedCircleUsdcContractsAreCountedBy =>
      '仅汇总已添加的 Circle USDC 合约，按代币数量统计。';

  @override
  String get msgViewNetworkDistribution => '查看各链分布 →';

  @override
  String msgByNetwork(String p0) {
    return '各链 $p0';
  }

  @override
  String get msgEnableQueryNetworks => '启用查询网络';

  @override
  String msgNoAddedYet(String p0) {
    return '尚未添加 $p0';
  }

  @override
  String get msgAddTokensToViewTheirNetworkDistribution => '添加币种后即可查看跨链分布。';

  @override
  String get msgEnableStablecoinNetworks => '启用稳定币查询网络';

  @override
  String msgOfQueriedBalances(String p0) {
    return '占已查询余额 $p0%';
  }

  @override
  String get msgZeroBalance => '余额为 0';

  @override
  String get msgAwaitingOnchainBalance => '等待链上余额';

  @override
  String get msgCopyReceiveAddress => '复制收款地址';

  @override
  String get msgQuerying => '查询中…';

  @override
  String get msgCurrentAccountReceiveAddress => '当前账户收款地址';

  @override
  String msgTokenContractDecimals(int p0) {
    return '合约地址 · $p0 位精度';
  }

  @override
  String get msgCheckTheNetworkAndContractBeforeReceivingToken =>
      '请核对收款网络和合约。此处用于查看与收款，暂不提供代币转账。';

  @override
  String get msgCannotReadThisTokenCheckTheNetworkContract =>
      '无法读取代币，请检查网络、合约与节点。';

  @override
  String get msgAddingATokenChangesItsDisplayOnlyIt => '添加仅改变资产展示，不会发起授权或交易。';

  @override
  String get msgCommonStablecoins => '常用稳定币';

  @override
  String get msgAddedCustomTokens => '已添加的自定义代币';

  @override
  String get msgHideToken => '隐藏代币';

  @override
  String get msgAddCustomToken => '添加自定义代币';

  @override
  String get msgTokenContractAddress => '代币合约地址';

  @override
  String get msgProcessing => '处理中…';

  @override
  String get msgReadTokenInfo => '读取代币信息';

  @override
  String msgDecimals(String p0, int p1) {
    return '$p0 · $p1 位精度';
  }

  @override
  String get msgCustomTokensWithMatchingTickersAreNotAutomatically =>
      '自定义同名代币不会自动计入 USDT / USDC 汇总。';

  @override
  String msgMatchesAPresetContractItWillBeIncluded(String p0) {
    return '已匹配预置合约，将计入 $p0 汇总。';
  }

  @override
  String get msgAdded => '已添加';

  @override
  String get msgConfirmAddition => '确认添加';

  @override
  String get msgSwitchTheme => '切换主题';

  @override
  String get msgClose => '关闭';

  @override
  String get msgSelectWallet => '选择钱包';

  @override
  String get msgRecoveryPhraseWallet => '助记词钱包';

  @override
  String get msgSwap => '兑换';

  @override
  String get msgMakeSureTheReceivingNetworkMatchesTheNetwork =>
      '请确认接收资产的网络与你选择的网络一致。';

  @override
  String get msgEnableMultipleNetworksToViewBalancesOnlySelected =>
      '可同时启用多条链查看余额。只有点击保存后，选中的网络才会访问 RPC。';

  @override
  String get msgDisconnectAllNetworks => '断开所有网络';

  @override
  String get msgSaveNetworkSelection => '保存网络选择';

  @override
  String get msgTapANetworkNameToUseItFor => '点击网络名称可切换当前链；勾选框用于同时启用多条链。';

  @override
  String get msgUseForTransactions => '设为当前操作链';

  @override
  String get msgRecoveryPhraseVerificationFailedCheckWordsAnd =>
      '助记词校验不正确，请重新核对第 2、6、10 个单词。';

  @override
  String get msgVerifyRecoveryPhrase => '验证恢复助记词';

  @override
  String get msgWriteDownRecoveryPhrase => '记录恢复助记词';

  @override
  String get msgVerifyAndOpenWallet => '验证并进入钱包';

  @override
  String get msgIWroteItDownVerify => '我已记录，继续验证';

  @override
  String get msgWrittenVerify => '记录  ✓     →     ② 验证';

  @override
  String get msgWriteDownVerify => '① 记录     →     ② 验证';

  @override
  String get msgEnterTheRequestedWordsToFinishCreatingYour =>
      '请输入指定位置的单词，验证后完成创建。';

  @override
  String get msgWriteDownTheseWordsInOrderAndKeep => '请按顺序记录以下单词，保存在离线安全位置。';

  @override
  String msgWord(String p0) {
    return '第 $p0 个单词';
  }

  @override
  String get msgDoNotScreenshotCopyOrSendYourRecovery =>
      '不要截图、复制或发送助记词。校验在本机完成。';

  @override
  String get msgImportWallet => '导入钱包';

  @override
  String get msgEnterYourExistingRecoveryPhraseSeparatingWordsWith =>
      '输入已有钱包的助记词，单词之间用空格分隔。';

  @override
  String get msgImport => '导入';

  @override
  String get msgEnterYourOrWordRecoveryPhrase => '请输入 12 或 24 个助记词单词';

  @override
  String get msgChooseANetworkToViewAfterImporting => '请选择导入后要查看的网络。';

  @override
  String get msgPrivateKeyImportFailedPleaseTryAgain => '私钥导入失败，请重试。';

  @override
  String get msgRestoreAnAccountWithAnEvmTronHexadecimal =>
      '使用已有的 EVM / TRON 十六进制私钥恢复账户，无需助记词。';

  @override
  String get msgImporting => '导入中…';

  @override
  String get msgImportAndOpenWallet => '导入并进入钱包';

  @override
  String get msgSelectANetwork => '请选择网络';

  @override
  String get msgPrivateKey => '私钥';

  @override
  String get msgHexadecimalCharactersOptionallyPrefixedWithX =>
      '64 位十六进制，可带 0x 前缀';

  @override
  String get msgShowPrivateKey => '显示私钥';

  @override
  String get msgHidePrivateKey => '隐藏私钥';

  @override
  String get msgPrivateKeysStayInSecureDeviceStorageAfter =>
      '私钥仅保存在本机系统安全存储中。导入成功后，将连接所选网络查询余额；私钥不会发送给 RPC。';

  @override
  String get msgImportResults => '导入结果';

  @override
  String get msgDone => '知道了';

  @override
  String msgImportedSkippedOrFailed(String p0, String p1) {
    return '成功 $p0 条 · 跳过或失败 $p1 条';
  }

  @override
  String msgRow(String p0, String p1) {
    return '第 $p0 条：$p1';
  }

  @override
  String get msgAmountMustBeGreaterThanZero => '金额必须大于 0。';

  @override
  String get msgAmountExceedsTheAvailableBalance => '金额超过当前余额。';

  @override
  String msgSendMore(String p0) {
    return '发送 $p0';
  }

  @override
  String msgSignedOnThisDevice(String p0, String p1) {
    return '$p0 · $p1 · 在本机完成签名';
  }

  @override
  String get msgCheckTheTransactionStatusFirst => '请先确认交易状态';

  @override
  String get msgSignAndBroadcast => '签名并广播';

  @override
  String get msgRecipientAddress => '收款地址';

  @override
  String msgAmount(String p0) {
    return '金额（$p0）';
  }

  @override
  String msgAvailable(String p0, String p1, String p2) {
    return '可用余额：$p0 $p1 · $p2';
  }

  @override
  String get msgInsufficientBandwidthConsumesTrxAnUnactivatedRecipientMay =>
      '带宽不足时消耗 TRX，接收方未激活可能另收费用';

  @override
  String get msgGasFeesAreChargedSeparately => 'Gas 费另行扣除';

  @override
  String msgTransactionHash(String p0) {
    return '交易哈希：$p0';
  }

  @override
  String get msgSettings => '设置';

  @override
  String get msgYourKeysStayWithYouTransactionsAreSigned => '密钥由你掌握\n签名在本机完成';

  @override
  String get msgHome => '首页';

  @override
  String get msgChooseNetwork => '选择网络';

  @override
  String get msgChainIdMustBeAValidPositiveInteger => 'Chain ID 必须是有效的正整数。';

  @override
  String get msgThisChainIdAlreadyExistsEditItsRpc =>
      '该 Chain ID 已存在，请编辑现有网络的 RPC。';

  @override
  String get msgConfigureAtLeastOneRpcUrl => '请至少配置一个 RPC 地址。';

  @override
  String get msgTronHttpApiIsAvailableTheMainnetGenesis =>
      'TRON HTTP API 可用，已验证主网创世区块。';

  @override
  String get msgRpcIsAvailableAndItsChainIdMatches =>
      'RPC 可用，Chain ID 与网络配置一致。';

  @override
  String get msgConnectionCheckFailedCheckTheRpcUrlNetwork =>
      '检测失败，请检查 RPC 地址、网络或访问凭证。';

  @override
  String get msgCouldNotSaveNetworkSettingsPleaseTryAgain => '网络配置保存失败，请重试。';

  @override
  String get msgAddCustomEvmNetwork => '添加自定义 EVM 链';

  @override
  String get msgEditNetworkAndRpc => '编辑网络与 RPC';

  @override
  String get msgEnterOneRpcUrlPerLineInPriority =>
      '每行填写一个 RPC 地址，按顺序尝试；失败后自动切换，后续优先使用可用节点。';

  @override
  String get msgSaving => '保存中…';

  @override
  String get msgSaveNetworkSettings => '保存网络配置';

  @override
  String get msgNetworkName => '网络名称';

  @override
  String get msgForExampleBase => '例如：Base';

  @override
  String get msgForExample => '例如：8453';

  @override
  String get msgNativeCurrencySymbol => '原生代币符号';

  @override
  String get msgForExampleEth => '例如：ETH';

  @override
  String get msgHttpsPrimaryEndpointHttpsBackupEndpoint =>
      'https://第一个节点\nhttps://备用节点';

  @override
  String get msgOneUrlPerLineOrderSetsPriorityDuplicates => '每行一个；顺序即优先级，自动去重。';

  @override
  String get msgRestoreBuiltInFreeEndpoints => '恢复内置免费节点';

  @override
  String get msgBlockExplorerUrlOptional => '区块浏览器地址（可选）';

  @override
  String get msgChecking => '检测中…';

  @override
  String get msgCheckRpcConnection => '检测 RPC 连接';

  @override
  String get msgOperationFailedPleaseTryAgain => '操作失败，请重试。';

  @override
  String get msgRenameAccount => '重命名账户';

  @override
  String get msgRenameWallet => '重命名钱包';

  @override
  String walletAccountCount(String p0, int p1) {
    return '$p0 · $p1 个账户';
  }

  @override
  String get privateKeyBackupTitle => '备份私钥';

  @override
  String get privateKeyBackupNote => '选择网络，并妥善备份私钥。恢复这个钱包时需要它。';

  @override
  String get privateKeyBackedUp => '我已备份私钥';

  @override
  String get privateKeySaveAndOpen => '保存并进入钱包';

  @override
  String get privateKeySaveFailed => '无法保存私钥钱包，请重试。';

  @override
  String get msgPrivateKeyWallet => '私钥钱包';

  @override
  String get msgCopyAccountAddress => '复制账户地址';

  @override
  String get msgAddAccount => '添加账户';

  @override
  String walletAndAccountCount(int p0, int p1) {
    return '$p0 个钱包 · $p1 个账户';
  }

  @override
  String get msgARecoveryPhraseWalletCanHaveMultipleAccounts =>
      '一个助记词钱包可添加多个账户；新的助记词或私钥会保存为独立钱包。';

  @override
  String get msgSearchWalletsAccountsOrAddresses => '搜索钱包、账户或地址';

  @override
  String get msgNoMatchingWalletsOrAccounts => '没有匹配的钱包或账户';

  @override
  String get msgExistingWalletsAreKeptYouCanSwitchAt => '已有的钱包会保留，可随时切换。';

  @override
  String get msgRestoreAWalletAndAddDerivedAccounts => '恢复钱包，并继续添加派生账户';

  @override
  String get msgImportOneEvmTronAccount => '导入已有的单个 EVM / TRON 账户';

  @override
  String get msgImportMultipleAccountsFromCsvTsv => '从 CSV / TSV 导入多个账户';

  @override
  String get msgNamesMustContainCharacters => '名称需要包含 1 至 64 个字符。';

  @override
  String get msgSaveName => '保存名称';

  @override
  String get msgName => '名称';

  @override
  String get msgCustomToken => '自定义代币';

  @override
  String get msgInvalidTokenInformationReadTheContractAgain =>
      '代币信息无效，请重新读取合约。';

  @override
  String get msgTokenSymbolContainsInvalidCharacters => '代币符号包含无效字符。';

  @override
  String get msgTheTokenContractReturnedAnInvalidValue => '代币合约返回值无效。';

  @override
  String get msgInvalidTokenSymbol => '代币符号无效。';

  @override
  String get msgOnlyTokensWithDecimalsAreSupported => '仅支持 0–36 位精度的代币。';

  @override
  String get msgCannotReadTheTokenSymbol => '无法读取代币符号。';

  @override
  String get msgInvalidTokenSymbolEncoding => '代币符号编码无效。';

  @override
  String get msgInvalidTokenSymbolLength => '代币符号长度无效。';

  @override
  String get msgCannotReadTheSavedTokenListExistingRecords =>
      '本机代币列表无法读取，未覆盖原有记录。';

  @override
  String get msgThisTokenHasAlreadyBeenAddedOnThis => '该链上的代币已添加。';

  @override
  String get msgNetworkDisabled => '未启用网络';

  @override
  String get msgQueryingMore => '查询中';

  @override
  String get msgQueryFailed => '查询失败';

  @override
  String get msgTronMainnetIdentifierDoesNotMatchTheProtocol =>
      'TRON 主网标识与协议不匹配。';

  @override
  String get msgEnterTheNetworkNameAndNativeCurrencySymbol => '请填写网络名称和原生代币符号。';

  @override
  String get msgEnterAValidHttpHttpsUrl => '请输入有效的 HTTP / HTTPS 地址。';

  @override
  String get msgCannotAccessKeychainQuitRebuildAndRunThe =>
      '无法访问系统钥匙串（-34018）。请退出应用并重新编译运行；热重载无法更新原生签名权限。';

  @override
  String get msgCannotAccessSecureDeviceStorageCheckThatKeychain =>
      '无法访问本机安全存储，请检查系统钥匙串是否已解锁及访问是否被允许。';

  @override
  String get msgCannotReadSavedNetworkSettingsCheckTheStored =>
      '本机网络配置无法读取，请检查保存的数据。';

  @override
  String get msgAccountIndexIsOutOfRange => '账户序号超出有效范围。';

  @override
  String get msgInvalidRecoveryPhraseCheckTheWordsAndTheir => '助记词无效，请检查单词和顺序。';

  @override
  String get msgCannotDeriveTheEvmPrivateKey => '无法派生 EVM 私钥。';

  @override
  String get msgInvalidPrivateKeyEnterHexadecimalCharacters =>
      '私钥无效，应为 64 位十六进制字符串。';

  @override
  String get msgPrivateKeyValueIsOutOfRange => '私钥无效，数值超出有效范围。';

  @override
  String get msgInvalidPrivateKeyCannotCreateAnAccount => '私钥无效，无法创建账户。';

  @override
  String get msgBinance => '币安';

  @override
  String get msgTron => '波场';

  @override
  String msgRpcNetworkMismatchExpectedReceived(String p0, String p1) {
    return 'RPC 链不匹配：预期 $p0，实际 $p1。';
  }

  @override
  String msgAllRpcEndpointsAreUnavailableTryAgainLater(int p0) {
    return '全部 $p0 个 RPC 节点均不可用，请稍后重试或编辑节点列表。';
  }

  @override
  String get msgTheTokenAndNetworkDoNotMatch => '代币与网络不匹配。';

  @override
  String get msgTheRpcReturnedADifferentTransactionHash => 'RPC 返回的交易哈希不匹配。';

  @override
  String get msgBroadcastStatusIsUncertainCheckTheTransactionHash =>
      '无法确认交易是否已广播。请先按交易哈希查询确认状态，避免再次发起转账。';

  @override
  String msgEnterAValidAmountWithAtMostDecimal(int p0) {
    return '请输入有效金额，最多支持 $p0 位小数。';
  }

  @override
  String get msgMainWallet => '主钱包';

  @override
  String get msgNoNetworkSelected => '未选择网络';

  @override
  String get msgChooseANetworkToView => '请先选择要查看的链';

  @override
  String get msgRpcNotConnected => '未连接 RPC';

  @override
  String get msgNativeAsset => '原生资产';

  @override
  String get msgConnectionFailed => '连接失败';

  @override
  String get msgAwaitingSync => '待同步';

  @override
  String get msgWallet => '钱包';

  @override
  String get msgRpcRequestTimedOutCheckTheUrlOr => 'RPC 请求超时，请检查地址或更换节点。';

  @override
  String get msgRpcRequestFailedCheckTheNetworkEndpointOr =>
      'RPC 请求失败，请检查网络、节点地址或访问凭证。';

  @override
  String msgCouldNotConnectToEditRpcSettingsOr(String p0) {
    return '$p0 连接失败，可在设置中修改 RPC 或重试。';
  }

  @override
  String get msgTheAccountHasChangedReopenThisAsset => '账户已切换，请重新打开资产。';

  @override
  String get msgCouldNotSaveNetworkSelectionPleaseTryAgain => '网络选择保存失败，请重试。';

  @override
  String get msgPrivateKeyAccountImported => '私钥账户已导入';

  @override
  String get msgTheAccountWasSavedButCouldNotBe => '账户已保存，加载失败，请重新打开钱包。';

  @override
  String get msgCannotReadThisFile => '无法读取表格文件。';

  @override
  String get msgNoImportableRowsTheHeaderMustContainChain =>
      '表格没有可导入的数据。首行为：链,私钥';

  @override
  String importedRowSummary(int p0, String p1) {
    return '成功导入 $p0 条$p1。';
  }

  @override
  String msgFailed(String p0) {
    return '，$p0 条失败';
  }

  @override
  String get msgChain => '链';

  @override
  String msgSelectedConnectingToRpc(String p0) {
    return '已选择 $p0，正在连接 RPC…';
  }

  @override
  String msgNetworkSettingsSaved(String p0) {
    return '$p0 网络配置已保存';
  }

  @override
  String get msgSwapsAreNotConnectedNoOrderOrSignature => '兑换功能尚未接入，没有创建订单或签名。';

  @override
  String get msgUnavailable => '暂不可用';

  @override
  String get msgAddressCopied => '地址已复制';

  @override
  String get msgSelectANetworkBeforeSending => '发送前请先选择网络。';

  @override
  String msgTransactionBroadcast(String p0) {
    return '交易已广播：$p0';
  }

  @override
  String get msgWalletOperationFailedPleaseTryAgain => '钱包操作失败，请重试。';

  @override
  String get msgMostRecentlyBroadcastTransaction => '最近广播的交易';

  @override
  String get msgEnterAValidTronAddressStartingWithT =>
      '请输入有效的 TRON 地址（T 开头，含正确校验码）。';

  @override
  String get msgTheTronEndpointReturnedAnErrorTryAnother =>
      'TRON 节点返回错误，请更换节点或稍后重试。';

  @override
  String get msgTronNetworkMismatchAMainnetEndpointIsRequired =>
      'TRON 节点网络不匹配：需要 TRON 主网。';

  @override
  String msgAllTronEndpointsAreUnavailableTryAgainLater(int p0) {
    return '全部 $p0 个 TRON 节点均不可用，请稍后重试或编辑节点列表。';
  }

  @override
  String get msgTrcQueryFailedCheckTheContractAndEndpoint =>
      'TRC20 合约查询失败，请检查合约和节点。';

  @override
  String get msgTheTronEndpointReturnedADifferentAccountS =>
      'TRON 节点返回了不同账户的余额。';

  @override
  String get msgTheTronEndpointReturnedAnInvalidBalance => 'TRON 节点返回的余额无效。';

  @override
  String get msgTrxAmountIsOutOfRange => 'TRX 金额超出有效范围。';

  @override
  String get msgTronReferenceBlockIsInvalidOrStaleCheck =>
      'TRON 参考区块无效或已过期，请检查本机时间和节点。';

  @override
  String get msgTheTronEndpointDidNotConfirmTheBroadcast => 'TRON 节点未确认交易广播。';

  @override
  String get msgCannotReadTheWalletBookCheckSecureStorage =>
      '本机钱包簿无法读取，请检查安全存储。';

  @override
  String get msgAccount => '账户 1';

  @override
  String msgPrivateKeyAccount(String p0) {
    return '私钥账户 $p0';
  }

  @override
  String get msgSavedPrivateKeyAccountDataIsCorrupted => '本机保存的私钥账户数据已损坏。';

  @override
  String msgWalletMore(String p0) {
    return '钱包 $p0';
  }

  @override
  String get msgUnsupportedNetwork => '不支持的链。';

  @override
  String get msgDuplicateEntrySkipped => '重复记录，已跳过。';

  @override
  String get msgOnlyRecoveryPhraseWalletsCanDeriveAdditionalAccounts =>
      '只有助记词钱包可以派生新账户。';

  @override
  String msgAccountMore(String p0) {
    return '账户 $p0';
  }

  @override
  String get msgAccountNotFound => '找不到此账户。';

  @override
  String get msgWalletNotFound => '找不到此钱包。';

  @override
  String get msgUnexpectedErrorPleaseTryAgain => '未知错误，请稍后重试。';

  @override
  String get msgSelfCustodyEvmTron => '自托管 · EVM / TRON';

  @override
  String get portfolioOverview => '地址总览';

  @override
  String get portfolioByCoin => '按币种';

  @override
  String get portfolioReferenceValue => '参考资产估值';

  @override
  String get portfolioValuedSubtotal => '已估值合计';

  @override
  String get portfolioAllAddresses => '全部关联地址';

  @override
  String get portfolioAllNetworks => '全部启用网络';

  @override
  String get portfolioAllAssets => '全部资产';

  @override
  String get portfolioSimple => '简洁';

  @override
  String get portfolioDetailed => '详细';

  @override
  String get portfolioDisplaySettings => '资产展示';

  @override
  String get portfolioDisplayMode => '展示模式';

  @override
  String get portfolioInitialCount => '首屏币种数量';

  @override
  String get portfolioAll => '全部';

  @override
  String get portfolioSort => '资产排序';

  @override
  String get portfolioSortValue => '估值从高到低';

  @override
  String get portfolioStableFirst => '稳定币优先';

  @override
  String get portfolioSortName => '名称';

  @override
  String get portfolioHideZero => '隐藏已确认的零余额';

  @override
  String get portfolioShowSpam => '显示索引服务标记的疑似垃圾资产';

  @override
  String portfolioExpand(String p0) {
    return '展开全部（$p0）';
  }

  @override
  String get portfolioCollapse => '收起';

  @override
  String get portfolioSelectCoin => '选择币种';

  @override
  String get portfolioSearch => '搜索币种、合约或网络';

  @override
  String portfolioChainCount(int p0) {
    return '$p0 条链';
  }

  @override
  String portfolioCoinCount(int p0) {
    return '$p0 个币种';
  }

  @override
  String get portfolioInformation => '估值与查询详情';

  @override
  String get portfolioValueExplanation =>
      '按 USDT 市价估算，1 USDT≈1 USD；仅包含已启用网络下已添加和已发现的资产。';

  @override
  String get portfolioVersionExplanation =>
      'USDT0、Binance-Peg 版本使用 USDT 参考价；同名符号不会自动归并或匹配行情。';

  @override
  String portfolioCoverage(String p0, String p1, String p2) {
    return '$p0/$p1 项持仓已查询 · $p2 项未定价';
  }

  @override
  String get portfolioPartial => '部分结果';

  @override
  String get portfolioStalePrices => '行情已过期，使用近期缓存';

  @override
  String get portfolioNoPrice => '暂无参考价格';

  @override
  String get portfolioNoAssets => '没有符合条件的资产';

  @override
  String get portfolioShowZero => '查看零余额资产';

  @override
  String get portfolioRefresh => '刷新余额与行情';

  @override
  String get portfolioSourceRpc => '余额来自 RPC';

  @override
  String get portfolioSourceIndexer => '索引服务发现';

  @override
  String get portfolioPriceSource => '行情：Binance 公开 USDT 交易对';

  @override
  String portfolioUpdated(String p0) {
    return '行情时间：$p0';
  }

  @override
  String get portfolioTestnetExcluded => '测试网资产不计入估值。';

  @override
  String get discoveryServices => '资产索引服务';

  @override
  String get discoveryConfigure => '配置自动发现';

  @override
  String get discoveryNotConfigured => '自动发现未配置';

  @override
  String get discoveryQuerying => '正在发现资产…';

  @override
  String get discoveryPartial => '资产发现尚未完成';

  @override
  String get discoveryUnavailable => '自动发现暂不可用';

  @override
  String get discoveryLoadMore => '继续加载资产';

  @override
  String discoveryConfigureProvider(String p0) {
    return '配置 $p0';
  }

  @override
  String get discoveryGetKey => '获取 API Key';

  @override
  String get discoveryDocs => '官方文档';

  @override
  String get discoveryPlans => '套餐与额度';

  @override
  String get discoveryApiKey => '服务 API Key';

  @override
  String get discoveryKeyHint => '填写自己的服务密钥，不是钱包私钥';

  @override
  String get discoveryKeyRequired => '请填写服务 API Key。';

  @override
  String get discoveryPrivacy => '启用后，所选服务商会收到对应网络的关联公开地址。服务密钥保存在本机安全存储中。';

  @override
  String get discoveryAssignments => '选择网络（将替换该网络的现有索引服务）';

  @override
  String get discoveryChooseNetwork => '请至少选择一个受支持的已启用网络。';

  @override
  String get discoveryTest => '测试连接';

  @override
  String get discoveryConnected => '连接成功，密钥与响应有效。';

  @override
  String get discoverySaveEnable => '保存并启用';

  @override
  String get discoveryEnabled => '已启用';

  @override
  String get discoveryDisabled => '已停用';

  @override
  String get discoveryDisable => '停用';

  @override
  String get discoveryDelete => '删除配置';

  @override
  String get discoveryEdit => '配置';

  @override
  String get discoveryUnauthorized => '服务密钥无效或权限不足，请检查密钥和套餐权限。';

  @override
  String get discoveryLimited => '索引服务额度不足或触发限流，请稍后重试。';

  @override
  String get discoveryResponseInvalid => '索引服务返回了无效的资产数据。';

  @override
  String get discoveryRequestFailed => '索引服务连接失败，已关注资产仍可查看。';

  @override
  String get discoverySettingsUnreadable => '无法读取索引服务配置，原记录已保留。';

  @override
  String get discoverySaveFailed => '索引服务配置保存失败，请重试。';

  @override
  String get discoveryUnsupported => '本应用尚未接入该服务在此网络的资产发现。';

  @override
  String get discoveryWatch => '加入关注';

  @override
  String get discoveryWatched => '已加入关注资产';

  @override
  String get discoveryMoralisGuide =>
      '注册 Moralis → 获取 Web3 API Key → 选择 Ethereum、Polygon 或 BNB Chain。额度以套餐页为准。';

  @override
  String get discoveryAlchemyGuide =>
      '创建 Alchemy App → 启用 Ethereum 或 Polygon → 复制 API Key。本应用使用 Token API。';

  @override
  String get discoveryTronGridGuide =>
      '登录 TronGrid → 创建 API Key → 启用 TRON 主网。本应用发现 TRC20 持仓。';

  @override
  String get discoveryLinkCopied => '浏览器未能打开，链接已复制。';

  @override
  String get discoveryNoEnabledNetworks => '请先启用一个受支持网络，再配置自动发现。';

  @override
  String get portfolioAddressDetails => '关联地址';

  @override
  String get portfolioBalanceStatus => '余额状态';

  @override
  String get portfolioSpam => '疑似垃圾资产';

  @override
  String get portfolioNoCoin => '当前筛选下没有币种';

  @override
  String get discoveryNotConfiguredShort => '未配置';

  @override
  String get settingsSearch => '搜索设置';

  @override
  String get settingsSearchHint => '语言、显示模式、RPC…';

  @override
  String get settingsQuickLinks => '常用设置';

  @override
  String get settingsCategories => '全部设置';

  @override
  String get settingsWallets => '钱包与账户';

  @override
  String get settingsWalletsHint => '管理、创建与导入';

  @override
  String get settingsAssetsHint => '展示偏好与关注币种';

  @override
  String get settingsData => '网络与数据';

  @override
  String get settingsDataHint => '网络 RPC 与资产索引服务';

  @override
  String get settingsSecurity => '安全与备份';

  @override
  String get settingsSecurityHint => '账户安全信息与备份说明';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsGeneralHint => '语言与外观主题';

  @override
  String get settingsAppearance => '外观主题';

  @override
  String get settingsLight => '浅色';

  @override
  String get settingsDark => '深色';

  @override
  String get settingsWatchedTokens => '关注币种管理';

  @override
  String get settingsNoResults => '没有找到相关设置';

  @override
  String get settingsClearSearch => '清空搜索';

  @override
  String get settingsUnavailable => '暂未接入';

  @override
  String get settingsNetworkDisabled => '未启用';

  @override
  String get settingsNetworkEnabled => '已启用';

  @override
  String get settingsNetworkState => '启用网络';

  @override
  String get settingsBackupHint => '恢复凭证请妥善离线保管。云备份暂未接入。';

  @override
  String get settingsMatchedOption => '已定位此设置';

  @override
  String get omniImportTitle => '预览 OmniVault 导入';

  @override
  String get omniImportResult => 'OmniVault 导入结果';

  @override
  String omniReading(int count) {
    return '正在校验，已处理 $count 行…';
  }

  @override
  String get omniConfirm => '确认导入';

  @override
  String get omniNewWallet => '新钱包';

  @override
  String get omniAliasesAdded => '新增别名';

  @override
  String get omniDuplicates => '重复';

  @override
  String get omniSkipped => '跳过';

  @override
  String get omniFailed => '失败';

  @override
  String get omniAllRows => '全部记录';

  @override
  String get omniNoRows => '此类别没有记录';

  @override
  String omniLine(int line) {
    return '第 $line 行';
  }

  @override
  String get omniPreviousPage => '上一页';

  @override
  String get omniNextPage => '下一页';

  @override
  String get omniWalletAliases => '钱包别名';

  @override
  String get omniHeader => 'OmniVault CSV 必须包含七个必需列，且表头不能重复。';

  @override
  String get omniInvalidEncoding => '文件必须使用 UTF-8 编码。';

  @override
  String omniMalformedCsv(int line) {
    return '第 $line 行的 CSV 引号格式无效。';
  }

  @override
  String get omniColumnCount => '此行列数与表头不一致。';

  @override
  String get omniInvalidStatus => '无法识别私钥导出状态。';

  @override
  String get omniInvalidIdentity => '平台和 UID 各需 1 至 256 个字符，且不能包含控制字符。';

  @override
  String get omniInvalidAddress => '原地址在该链上的格式无效。';

  @override
  String get omniAddressMismatch => '私钥派生地址与原地址不一致。';

  @override
  String get omniWalletChanged => '钱包簿已有变更，请重新打开文件进行校验。';

  @override
  String get omniStorageError => '加密钱包数据库未能完成此操作。';

  @override
  String get walletUnlockRequired =>
      '打开钱包需要访问 Mac 的「登录」钥匙串。点「立即解锁」，在 macOS 系统窗口中授权。';

  @override
  String get walletUnlockNow => '立即解锁';

  @override
  String get walletStorageMigrationTitle => '迁移旧版钱包资料';

  @override
  String get walletKeychainQuiet => '自动授权提示已暂停。点「立即解锁」，现在就能在 macOS 系统窗口中授权。';

  @override
  String get walletLegacyStorageInvalid => '旧版钱包记录无法读取。请检查原来的登录钥匙串后再试。';

  @override
  String walletStorageMigrationCount(int count) {
    return '还有 $count 条旧钥匙串记录需要 macOS 授权。';
  }

  @override
  String get walletStorageMigrationAllow =>
      '点「继续迁移」可立即授权一条旧记录。选择「始终允许」可让 macOS 记住这条授权。';

  @override
  String get walletStorageMigrationItems => '查看待迁移记录';

  @override
  String get walletStorageMigrationContinue => '继续迁移';

  @override
  String get walletStorageRecheck => '重新检查';

  @override
  String get walletStorageOmniWaiting =>
      'OmniVault 的设备或备份资料仍待授权。迁移这些资料后，钱包会恢复已开启的自动同步。';

  @override
  String get omniRecordTooLarge => 'CSV 中有一条记录超过支持的大小。';

  @override
  String get omniSearchHint => '搜索钱包名、平台、UID 或地址前缀';

  @override
  String get omniFileHint => '支持 OmniVault CSV 或包含链和私钥的 CSV/TSV';

  @override
  String get transferChooseAsset => '选择要发送的资产';

  @override
  String get transferReview => '核对转账';

  @override
  String get transferEdit => '修改转账';

  @override
  String get transferSender => '转出地址';

  @override
  String get transferContract => '代币合约';

  @override
  String get transferFee => '预计网络手续费';

  @override
  String get transferTronFeeNote => 'TRX 手续费会随可用能量和带宽变化。';

  @override
  String get transferViewTransaction => '查看链上交易';

  @override
  String get transferInvalidRecipient => '请输入该网络的有效收款地址。';

  @override
  String get transferAmountTooLarge => '金额超过该网络支持的范围。';

  @override
  String get transferSimulationFailed => '网络未通过转账模拟，请检查金额和收款地址。';

  @override
  String get transferTokenDecimalsChanged => '代币合约返回的精度不同，请刷新代币信息后再发送。';

  @override
  String get transferFeeUnavailable => '无法估算手续费，请重试或检查 RPC 节点。';

  @override
  String get transferInsufficientFee => '原生币余额不足，无法支付本次转账及其网络手续费。';

  @override
  String get transferReviewExpired => '请重新核对转账后再签名。';

  @override
  String get walletBalancesTitle => '全部钱包余额';

  @override
  String walletBalancesStarted(String time) {
    return '$time 开始查询';
  }

  @override
  String get walletBalancesChecking => '查询中';

  @override
  String get walletBalancesPaused => '已暂停';

  @override
  String get walletBalancesFinished => '查询完成';

  @override
  String get walletBalancesLoadFailed => '钱包列表读取失败';

  @override
  String walletBalancesProgress(String state, int checked, int total) {
    return '$state · $checked / $total 个账户';
  }

  @override
  String get walletBalancesScope =>
      '按美元估值从高到低排列。指定链的钱包查来源链，其余钱包查已启用网络。涵盖原生币、内置和关注的代币，以及已配置的代币发现。测试网资产不计入估值。';

  @override
  String walletBalancesIncompleteCount(int count) {
    return '$count 个账户结果不完整';
  }

  @override
  String get walletBalancesPause => '暂停查询';

  @override
  String get walletBalancesResume => '继续查询';

  @override
  String get walletBalancesBackground => '转到后台查询';

  @override
  String get walletBalancesNoNetwork => '无可查询网络';

  @override
  String get walletBalancesQueryIncomplete => '余额或代币发现不完整';

  @override
  String get walletBalancesTokenListError => '无法读取关注代币';

  @override
  String get walletBalancesMissingPrices => '部分资产缺少报价';

  @override
  String get walletBalancesNoHoldings => '查询范围内余额为零。';

  @override
  String get walletBalancesWaiting => '正在等待首批结果…';

  @override
  String get walletBalancesEmpty => '没有可查询的钱包。';

  @override
  String get omniPoolTitle => 'OmniVault 地址库';

  @override
  String get omniProjectAdd => '添加连接';

  @override
  String get omniProjectName => '连接名称';

  @override
  String get omniProjectNameError => '请输入 1–64 个字符的连接名称。';

  @override
  String get omniProjectRename => '重命名连接';

  @override
  String get omniProjectArchive => '归档连接';

  @override
  String get omniProjectRestore => '恢复连接';

  @override
  String get omniProjectArchiveList => '已归档连接';

  @override
  String get omniProjectActive => '常用连接';

  @override
  String get omniProjectArchived => '连接已归档。';

  @override
  String get omniProjectRestored => '连接已恢复。';

  @override
  String get omniProjectExists => '此连接已保存。';

  @override
  String get omniProjectExistsArchived => '此连接已归档。选择「恢复连接」将其重新加入项目列表。';

  @override
  String get omniProjectSearch => '搜索连接名称、主机、平台名称或代码';

  @override
  String get omniProjectEmpty => '添加 OmniVault 连接后即可查看授权平台。';

  @override
  String get omniProjectNoResults => '没有匹配的连接或平台。';

  @override
  String get omniProjectUnchecked => '尚未检查';

  @override
  String get omniProjectConnecting => '连接中';

  @override
  String get omniProjectConnected => '已连接';

  @override
  String get omniProjectPending => '待授权';

  @override
  String get omniProjectUnavailable => '连接检查失败';

  @override
  String omniProjectCheckTime(String time) {
    return '检查于 $time';
  }

  @override
  String omniProjectCacheTime(String time) {
    return '平台列表核验于 $time';
  }

  @override
  String omniProjectInventoryTime(String time) {
    return '库存同步于 $time';
  }

  @override
  String get omniPoolSetupHelp =>
      '在 OmniVault「地址库 → 库存与设备」登记此设备并授权平台。通过独立可信渠道核对服务端指纹。';

  @override
  String get omniPoolDevice => '设备 ID';

  @override
  String get omniPoolFingerprint => 'SHA-256 指纹';

  @override
  String get omniPoolCopyPublicKey => '复制设备公钥';

  @override
  String get omniPoolServerKey => '服务端公钥（PEM）';

  @override
  String get omniPoolConnect => '连接';

  @override
  String get omniPoolConnection => '连接设置';

  @override
  String get omniPoolNoPlatforms => '此设备尚未获得平台授权。';

  @override
  String get omniPoolRefreshPlatforms => '刷新平台';

  @override
  String get omniPoolCreate => '创建平台助记词';

  @override
  String get omniPoolExportMnemonic => '导出平台助记词';

  @override
  String get omniPoolExportHelp => '持有助记词即可控制它生成的地址，请离线保管。';

  @override
  String get omniPoolSeedLabel => '助记词';

  @override
  String get omniPoolActiveSeed => '当前';

  @override
  String get omniPoolHistoricalSeed => '历史';

  @override
  String get omniPoolRevealMnemonic => '验证身份并显示';

  @override
  String get omniPoolExportAuthReason => '显示平台助记词';

  @override
  String get omniPoolExportAuthFailed => '身份验证未通过，请重试。';

  @override
  String get omniPoolExportAuthUnavailable => '当前无法进行 macOS 身份验证。';

  @override
  String get omniPoolCopyMnemonic => '复制助记词';

  @override
  String get omniPoolSeedCopied => '助记词已复制';

  @override
  String get omniPoolExportError => '无法读取平台助记词。';

  @override
  String get omniPoolCopySeedError => '无法复制助记词。';

  @override
  String get omniPoolWriteWords => '请离线保存这些助记词，并填写第 3 和第 18 个词。';

  @override
  String omniPoolWord(int index) {
    return '第 $index 个词';
  }

  @override
  String get omniPoolCount => '数量（1–1,000）';

  @override
  String get omniPoolGenerate => '生成地址';

  @override
  String get omniPoolUpload => '上传';

  @override
  String get omniPoolUploadPublicHelp => '上传仅发送公开地址和入库所需的标识。私钥和助记词保留在本机。';

  @override
  String omniPoolUploadAll(int count) {
    return '上传全部待上传批次（$count）';
  }

  @override
  String omniPoolUploadProgress(int uploaded, int total) {
    return '正在上传批次（$uploaded/$total）…';
  }

  @override
  String omniPoolUploadResult(int uploaded, int total) {
    return '已确认上传 $uploaded/$total 个批次。';
  }

  @override
  String get omniPoolCheckLocalBatch => '检查本地批次和备份';

  @override
  String get omniPoolCheckRemoteBatch => '查询批次是否已入库';

  @override
  String get omniPoolSendBatch => '发送公开地址并等待入库回执';

  @override
  String get omniPoolSaveReceipt => '在本地记录上传确认';

  @override
  String omniPoolStepFailed(String step) {
    return '失败步骤 · $step';
  }

  @override
  String get omniPoolRequestTimeout => '等待 OmniVault 响应超时。';

  @override
  String get omniPoolRequestRejected => 'OmniVault 拒绝了请求。';

  @override
  String get omniPoolRecheckReceipt => '核对原批次是否已入库';

  @override
  String get omniPoolBatchConflict => 'OmniVault 已有同一批次 ID，但内容不同。';

  @override
  String get omniPoolAddressReserved => '本批次有地址已被 OmniVault 预留。';

  @override
  String get omniPoolAddressIssued => '本批次有地址已被 OmniVault 分配。';

  @override
  String get omniPoolAddressInInventory => '本批次有地址已存在于 OmniVault 库存中。';

  @override
  String get omniPoolInvalidBatch => 'OmniVault 拒绝了批次格式，请核对批次 ID、链、地址和钱包标识。';

  @override
  String get omniPoolReplayError => 'OmniVault 报告请求 ID 重复，或防重放服务暂不可用。';

  @override
  String get omniWireDeviceAuth => 'OmniVault 返回 HTTP 401。请核对设备登记、公钥和本机时间。';

  @override
  String get omniWireEndpoint => '找不到所请求的钱包设备接口，请核对 HTTPS 地址及服务端版本。';

  @override
  String get omniWireRedirect => 'OmniVault 返回重定向，请填写最终的 HTTPS 服务地址。';

  @override
  String get omniWireUnavailable => 'OmniVault 或其网关暂时不可用。';

  @override
  String get omniWireRefillExpired => '补库任务的租约已过期。';

  @override
  String get omniWireRefillChanged => '库存或策略已变化，目前无需完成该补库任务。';

  @override
  String get omniWireRefillMissing => 'OmniVault 已找不到该补库任务。';

  @override
  String get omniWireRefillMismatch => '批次的链或地址数量与补库任务不一致。';

  @override
  String get omniAutoPending => '待自动补库';

  @override
  String get omniAutoManaged => '请通过「立即检查」继续处理该自动补库批次。';

  @override
  String get omniPoolReceiptUnconfirmed => '这批地址的入库结果还未确认。重试时会先查询同一批次是否已入库。';

  @override
  String omniPoolRequestId(String id) {
    return '请求 ID $id';
  }

  @override
  String get omniPoolBackupVerified => '本地加密备份已保存并验证。';

  @override
  String omniPoolGenerated(int count, String chain) {
    return '已生成 $count 个 $chain 公开地址。';
  }

  @override
  String get omniPoolViewBatchAddresses => '查看地址';

  @override
  String omniPoolBatchAddressCount(int count) {
    return '$count 个地址';
  }

  @override
  String get omniPoolBatchReadError => '无法读取此本地批次的公开地址。';

  @override
  String omniPoolBatchId(String id) {
    return '批次 ID $id';
  }

  @override
  String get omniPoolUploaded => '已上传';

  @override
  String get omniPoolReady => '待上传';

  @override
  String get omniPoolBatches => '本地批次';

  @override
  String get omniPoolNeedsBackup => '需要已验证的备份';

  @override
  String get omniPoolBackup => '保存本地加密备份';

  @override
  String get omniPoolBackupCopy => '另存一份加密备份';

  @override
  String get omniPoolRestore => '从备份文件恢复';

  @override
  String get omniPoolBackupRestored => '已恢复平台助记词和地址批次。';

  @override
  String get omniPoolRestoreHelp =>
      '恢复时，请在另一台设备或空的钱包中打开同一个 OmniVault 连接和平台，然后选择「从备份文件恢复」。';

  @override
  String get omniPoolChooseBackupHelp => '选择此平台的 .akpool 文件，再输入创建备份时设置的密码。';

  @override
  String get omniPoolPassphrase => '备份口令（至少 12 个字符）';

  @override
  String get omniPoolConfirmPassphrase => '确认备份口令';

  @override
  String get omniPoolContinue => '继续';

  @override
  String get omniPoolSync => '同步库存和地址';

  @override
  String get omniPoolSyncLogs => '同步日志';

  @override
  String get omniPoolLogEmpty => '此平台还没有同步或上传日志。';

  @override
  String get omniPoolLogReadError => '无法读取本地同步日志。';

  @override
  String get omniPoolLogSucceeded => '成功';

  @override
  String get omniPoolLogRunning => '进行中';

  @override
  String get omniPoolLogInterrupted => '已中断';

  @override
  String get omniPoolLogBatchMissing => '查询时批次尚未入库';

  @override
  String get omniPoolLogRequest => '请求';

  @override
  String omniPoolLogPage(int page, int count) {
    return '地址第 $page 页 · $count 个地址';
  }

  @override
  String omniPoolLogSnapshot(int count) {
    return '已保存本地库存快照 · $count 个地址';
  }

  @override
  String get omniPoolLogCopy => '复制日志';

  @override
  String get omniPoolLogCopied => '日志已复制';

  @override
  String get omniPoolAvailable => '可用';

  @override
  String get omniPoolAllocated => '已分配';

  @override
  String get omniPoolDisabled => '已停用';

  @override
  String get omniPoolThreshold => '告警阈值';

  @override
  String get omniPoolOrder => '订单';

  @override
  String get omniPoolRetry => '重试';

  @override
  String get omniPoolConnectionError => '请检查 HTTPS 地址、公钥和核对后的指纹。';

  @override
  String get omniPoolAccessError => '请在 OmniVault 检查设备登记和平台授权。';

  @override
  String get omniPoolNetworkError => '无法连接 OmniVault，请重试。';

  @override
  String get omniPoolVerificationError => 'OmniVault 数据校验失败，已保存的记录仍保留。';

  @override
  String get omniPoolBackupError => '备份校验失败，请检查文件、口令和所选平台。';

  @override
  String get omniPoolInputError => '请检查助记词，或输入 1 至 1,000 的生成数量。';

  @override
  String get omniPoolError => '地址库操作失败。请检查连接或本地存储后重试。';

  @override
  String get omniPoolPlatform => '平台';

  @override
  String get omniPoolChain => '链';

  @override
  String get omniPoolAddresses => '地址';

  @override
  String get omniPoolAllChains => '全部链';

  @override
  String get omniDashboardNotSynced => '库存尚未同步';

  @override
  String get omniDirectoryInventoryTitle => '库存总览';

  @override
  String get omniDirectoryRefresh => '刷新库存';

  @override
  String get omniDirectoryConnections => '连接';

  @override
  String get omniDirectoryScope => '连接与平台';

  @override
  String get omniDirectoryPlatforms => '个平台';

  @override
  String get omniDirectoryCovered => '已同步';

  @override
  String get omniDirectoryNotSynced => '待同步';

  @override
  String get omniDirectoryCacheFailed => '无法读取已保存的库存。';

  @override
  String get omniDirectoryRefreshFailed => '有平台刷新失败，仍显示最近核验的库存。';

  @override
  String get omniDirectoryPlatformFailed => '刷新失败';

  @override
  String get omniDashboardAuthorized => '设备已授权';

  @override
  String get omniDashboardLowStock => '库存偏低';

  @override
  String get omniDashboardBatchOverview => '批次概览';

  @override
  String get omniDashboardBatchUnit => '个本地批次';

  @override
  String get omniDashboardNeedsBackup => '待备份';

  @override
  String get omniDashboardBatchActions => '手动生成';

  @override
  String get omniDashboardViewTab => '查看';

  @override
  String get omniDashboardOperationsTab => '操作';

  @override
  String get omniDashboardBackupActions => '备份与助记词';

  @override
  String get omniBackupDetails => '备份详情与恢复说明';

  @override
  String get omniBackupFilePath => '备份文件路径';

  @override
  String get omniBackupS3 => 'S3 备份';

  @override
  String get omniBackupVerified => '已验证';

  @override
  String get omniBackupReadbackVerified => '已回读验证';

  @override
  String get omniBackupPending => '待验证';

  @override
  String get omniDashboardGoToBackup => '前往备份';

  @override
  String get omniDashboardSyncActions => '同步与上传';

  @override
  String get omniDashboardSyncComplete => '库存和地址已同步。';

  @override
  String get omniDashboardOperationStatus => '操作状态';

  @override
  String get omniDashboardUploadQueue => '逐个上传批次';

  @override
  String get omniDashboardBatchDetails => '详情';

  @override
  String get omniDashboardCount => '数量';

  @override
  String get omniDashboardBatchId => '批次 ID';

  @override
  String get omniDashboardAddress => '公开地址';

  @override
  String get omniDashboardOwner => '分配给';

  @override
  String get omniDashboardStatus => '状态';

  @override
  String get omniDashboardActions => '操作';

  @override
  String get omniDashboardCopyAddress => '复制地址';

  @override
  String get omniDashboardClearSearch => '清空搜索';

  @override
  String omniDashboardRange(int from, int to, int total) {
    return '第 $from–$to 条，共 $total 条';
  }

  @override
  String get omniPoolSearchAddress => '搜索地址、UID、订单或批次';

  @override
  String get invalidDerivationPath =>
      '请输入完整路径，如 m/44\'/60\'/0\'/0/1。每级索引范围为 0–2147483647，最多 255 级。';

  @override
  String get duplicateDerivationPath => '此钱包已有账户使用其中的派生路径，请为两条链选择尚未使用的路径。';

  @override
  String get derivedAccountHint =>
      '可直接修改两条链的完整派生路径，EVM 网络共用 EVM 路径。新增账户将按这些路径生成地址并签名。';

  @override
  String get evmDerivationPath => 'EVM 派生路径';

  @override
  String get tronDerivationPath => 'TRON 派生路径';

  @override
  String get legacyAddressMode => 'OmniVault 旧版地址模式（仅查看）';

  @override
  String get legacyAddressWarning =>
      '复现将 0x04 前缀一起哈希的旧算法。生成相同地址不代表恢复了资金控制权。此类账户仅支持查看余额，不能转账、请求收款或导出该地址私钥。';

  @override
  String get legacyAddressBadge => '旧版哈希错误 · 仅查看';

  @override
  String get legacyAddressCannotSign =>
      '此地址由旧版错误哈希生成，派生密钥控制的是另一个标准地址，无法用于此地址的转账或收款请求。';

  @override
  String get legacyStandardAddresses => '派生密钥实际控制的标准地址';

  @override
  String get legacyCheckAddress => '待核对的旧地址（选填）';

  @override
  String get legacyCheck => '核对旧地址与路径';

  @override
  String get legacyMatchStandard => '匹配到标准地址。使用匹配路径并关闭旧版模式，可添加正常账户。';

  @override
  String get legacyMatchHash => '匹配到旧版错误哈希地址，确认了地址生成错误，但不代表拥有该地址的控制权。';

  @override
  String get legacyMatchNone => '所填路径及三个已知历史分支均未匹配，请核对原助记词与 xPub 的真实路径。';

  @override
  String get legacyMatchedPath => '匹配路径';

  @override
  String get legacyUseMatchedPath => '使用匹配路径';

  @override
  String get recoveryTitle => '地址恢复';

  @override
  String get recoveryIntro => '在本机按顺序生成地址并匹配目标，支持暂停和断点续跑。';

  @override
  String get recoveryMnemonic => '助记词';

  @override
  String get recoveryXpub => 'CHAIN_XPUB（选填，用于核验）';

  @override
  String get recoveryPassphrase => 'BIP39 附加口令（选填）';

  @override
  String get recoveryTarget => '目标地址（TRON / EVM）';

  @override
  String get recoveryMode => '顺序搜索方式';

  @override
  String get recoveryAccountMode => '账户序号递增';

  @override
  String get recoveryIndexMode => '地址索引递增';

  @override
  String get recoveryAccountHint => '账户序号从起点依次递增，轮流检查常见派生分支；末级索引固定。';

  @override
  String get recoveryIndexHint => '基础路径固定，末级地址索引从起点依次递增。';

  @override
  String get recoveryBasePath => '基础派生路径';

  @override
  String get recoveryFixedIndex => '固定末级索引';

  @override
  String get recoveryStart => '起始序号';

  @override
  String get recoveryEnd => '结束序号';

  @override
  String get recoveryCpu => '单核计算负载';

  @override
  String get recoveryResources => '单计算线程，计算与休息交替进行。内存异常增加时自动暂停；任务及进度加密保存在本机。';

  @override
  String get recoveryStandardOnly => '只在标准地址匹配时停止';

  @override
  String get recoveryStartTask => '开始新任务';

  @override
  String get recoveryResume => '继续已保存任务';

  @override
  String get recoveryPause => '暂停并保存';

  @override
  String get recoveryNew => '清空表单';

  @override
  String get recoveryHistory => '本地任务记录';

  @override
  String get recoveryReady => '等待开始';

  @override
  String get recoveryRunning => '顺序搜索中';

  @override
  String get recoveryPausing => '正在保存暂停';

  @override
  String get recoveryPaused => '已暂停，可续跑';

  @override
  String get recoveryStandardMatch => '标准地址匹配';

  @override
  String get recoveryLegacyMatch => '仅旧版错误哈希匹配';

  @override
  String get recoveryExhausted => '设定范围已遍历';

  @override
  String get recoveryError => '任务异常，已停止';

  @override
  String get recoveryChecked => '已核验候选';

  @override
  String get recoveryNext => '下一顺序号';

  @override
  String get recoveryCurrentPath => '最近核验路径';

  @override
  String get recoverySpeed => '候选 / 秒';

  @override
  String get recoveryStandardAddress => '派生密钥的标准地址';

  @override
  String get recoveryLegacyAddress => '旧版算法地址';

  @override
  String get recoveryVerification => 'CHAIN_XPUB 核验';

  @override
  String get recoveryXpubStandard => '配置的 xPub 在所选索引下匹配标准目标地址。';

  @override
  String get recoveryXpubLegacy => '配置的 xPub 在所选索引下仅匹配旧版错误哈希。';

  @override
  String get recoveryXpubNone => '配置的 xPub 在当前核验索引下未匹配目标。';

  @override
  String get recoveryOriginMismatch => '助记词在当前基础分支下与 xPub 不一致；这不是已找回密钥的证明。';

  @override
  String get recoveryWarning => '旧版错误哈希匹配只表示找到原派生密钥，不代表恢复目标地址的资金控制权。持续搜索不保证命中。';

  @override
  String get recoveryMatchHint => '标准地址匹配后仍需核对链上权限。本工具不会自动转账。';

  @override
  String get recoveryShow => '显示敏感信息';

  @override
  String get recoveryHide => '隐藏敏感信息';

  @override
  String get recoveryPrivateKey => '匹配的派生私钥';

  @override
  String get recoveryCopyKey => '复制派生私钥';

  @override
  String get recoveryExport => '导出匹配结果与私钥';

  @override
  String get recoveryExported => '匹配结果已导出';

  @override
  String get recoveryStorageError => '无法读取或保存加密任务，请检查本机安全存储。';

  @override
  String get recoveryWorkerError => '搜索已停止，已保留最近保存的进度。';

  @override
  String get recoveryInvalidXpub => '请输入有效的扩展公钥 xPub，不能填写 xPrv。';

  @override
  String get recoveryInvalidTarget => '目标地址无效，请检查完整地址。';

  @override
  String get recoveryInvalidRange => '序号范围或负载设置无效，索引范围为 0–2147483647。';

  @override
  String get recoveryInvalidPath => '基础派生路径无效，请填写如 m/44\'/60\'/0\'/0。';

  @override
  String get recoverySavedHint => '暂停后可选择任务继续；修改搜索条件时请开始新任务，原任务和匹配结果会保留。';

  @override
  String get omniAutoTitle => '健康检查与自动补库';

  @override
  String get omniAutoDescription =>
      '钱包运行时会按 OmniVault 策略生成地址。每批先验证本地加密备份，再上传公开地址。';

  @override
  String get omniAutoUpdateBackup => '更新备份';

  @override
  String omniAutoLastBackup(String time) {
    return '上次验证备份 $time';
  }

  @override
  String get omniAutoReselectDirectory => '重新选择备份目录';

  @override
  String get omniAutoDirectoryUnavailable => '无法访问自动备份目录。重新选择目录后可继续。';

  @override
  String get omniAutoSeedCreated => '已在本机自动生成平台助记词。';

  @override
  String get omniAutoBackupVerified => '已写入并验证本地加密备份。';

  @override
  String get omniAutoBackupFallback => '当前使用钱包自带的本地备份目录。原目录恢复写入后会自动切回。';

  @override
  String get omniAutoSyncPending => '地址列表将在下一轮自动重试刷新。';

  @override
  String get omniAutoKeychain =>
      '仅将自动备份的派生加密密钥保存在本机安全存储中，不保存备份密码。请保留密码，用于在其他设备恢复备份。';

  @override
  String get omniAutoMonitoring => '仅健康监测';

  @override
  String get omniAutoEnabled => '自动补库已启用';

  @override
  String get omniAutoReady => '钱包可用';

  @override
  String get omniAutoUnsupported => '请升级 OmniVault 服务端以启用健康与补库接口。';

  @override
  String get omniAutoFailed => '健康或补库检查失败，请查看同步日志和备份目录。';

  @override
  String get omniAutoMonitoringOnly => '当前 OmniVault 服务端仅支持健康监测。升级服务端后才能自动补库。';

  @override
  String get omniAutoPoliciesDisabled => '服务端的 BSC 和 TRON 自动补库策略均未启用。';

  @override
  String get omniAutoHealthScope => '服务端返回的健康数据与当前平台不一致。';

  @override
  String get omniAutoHealthInventory => '服务端返回的库存数据无效。';

  @override
  String get omniAutoHealthCapability => '服务端返回的补库能力或租约信息无效。';

  @override
  String get omniAutoHealthPolicy => '服务端返回的链补库策略无效。';

  @override
  String get omniAutoHealthHeartbeat => '服务端返回的健康上报回执无效。';

  @override
  String get omniAutoChainPolicyDisabled => '服务端未启用此链的自动补库策略。';

  @override
  String get omniAutoChainNotRequired => '服务端已关闭自动补库，或当前平台无需此链。';

  @override
  String get omniAutoLeaseBusy => '另一台设备正在处理此链的补库任务。';

  @override
  String get omniAutoWalletNotReady => '服务端判定钱包当前无法领取补库任务。';

  @override
  String get omniAutoStockHealthy => '可用库存达到补库阈值。';

  @override
  String get omniAutoTargetReached => '库存已达到补库目标。';

  @override
  String get omniAutoLastCheck => '最近检查';

  @override
  String get omniAutoDirectory => '自动备份目录';

  @override
  String get omniAutoConfigure => '启用自动补库';

  @override
  String get omniAutoDisable => '关闭自动补库';

  @override
  String get omniAutoCheck => '立即检查';

  @override
  String get omniAutoAbandoned => '任务已终止';

  @override
  String fundsText(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'sweepAllSources': '全部归集',
      'sweepCustomSources': '自定义范围',
      'sweepOmniPlatforms': 'Omni 平台',
      'sweepImportTags': '导入标签',
      'sweepSourceSearch': '搜索钱包或平台',
      'sweepPlatformPolicyNote': 'Omni 地址沿用平台的已启用归集策略。',
      'sweep_sources_required': '请至少勾选一个钱包、平台或导入标签。',
      'sweepsHome': '归集',
      'newSweep': '新建归集',
      'sweepHistory': '任务历史',
      'sweepSchedules': '循环方案',
      'recurringSweep': '循环归集',
      'sweepSchedulePreset': '循环预设',
      'sweep_weekly': '每周归集',
      'sweep_monthly': '每月归集',
      'sweep_threshold': '大额触发',
      'recurringNote': '钱包打开并解锁时执行。',
      'thresholdNote': '解锁期间每 5 分钟检查一次。每种币的可用余额合计超过各自阈值时，触发该币的归集。',
      'sweepAssets': '选择币种（可多选）',
      'sweepThreshold': '余额阈值',
      'sweepRunFeeCap': '每轮费用上限',
      'reviewSchedule': '确认循环方案',
      'sweepNextRun': '下次检查',
      'recurringAuthorizationNote':
          '确认后，钱包解锁期间会按此方案归集所列币种。来源固定为本次核对的地址，资金转至下列收款地址。',
      'noSweepSchedules': '暂无循环归集方案。',
      'noSweepHistory': '暂无归集任务。',
      'sweep_assets_required': '请至少选择一种受支持币种。',
      'sweep_threshold_required': '请为每个已选币种填写大于零的阈值。',
      'recurring_paused': '循环归集已暂停',
      'recurring_unavailable': '循环归集需要启用钱包保护。',
      'monitorSection': '余额监测',
      'filters': '筛选',
      'filtersActive': '已筛选',
      'automationSection': '自动归集',
      'oneTimeSweep': '单次归集',
      'sweepScope': '归集范围',
      'allWalletAddresses': '全部钱包地址（含导入）',
      'selectedWalletAddresses': '已选钱包地址',
      'sweepPreset': '归集预设',
      'allAssets': '全部受支持资产',
      'tokensOnly': '仅归集代币',
      'feeCapPerTransfer': '每笔资产归集的费用上限',
      'oneTimeNote':
          '填写要归集的网络对应的收款地址，留空则跳过该网络。全部钱包地址包括本机创建和导入的地址。预览会查询主币和已知代币的链上余额，并展示需要的补费。确认后才会发起交易。',
      'gasWallet': '内部 Gas 钱包',
      'generateGasWallet': '生成 Gas 钱包',
      'replaceGasWallet': '更换 Gas 钱包',
      'generateGasWalletNote': '备份私钥后确认，即可将这个地址设为该网络的内部 Gas 钱包。',
      'replaceGasWalletNote': '备份私钥后确认，即可更换该网络的内部 Gas 钱包。新钱包沿用现有补费上限。',
      'saveGasWallet': '保存并设为 Gas 钱包',
      'gasWalletOff': '未启用补费',
      'gasWalletNote': '选用同一网络上可在本机签名的钱包，为代币归集补费。单次归集会跳过这个来源地址。',
      'noGasWalletCandidates': '可以生成或导入此网络上可在本机签名的钱包，用于补费。',
      'gasTopUpCap': '每个来源地址的补费上限',
      'invalid_gas_limits': '补费上限必须大于零，每日上限不能低于补费上限。',
      'gas_wallet_changed': '内部 Gas 钱包配置已变更。可恢复原配置后继续任务，或重新生成预览。',
      'sweep_target_required': '请至少为一个网络填写收款地址。',
      'no_sweep_wallets': '指定范围内没有属于所选网络的钱包地址。',
      'sweep_fee_wallet': '该地址用于补费或提供链上资源。',
      'sweep_native_retained': '有代币未能归集，已保留主币用于后续补费和重试。',
      'sweepAddressCount': '计划转出的地址数',
      'oneTimeGasWallet': '单次归集 Gas 钱包',
      'sweep_managed_source': '该地址由 Omni 平台管理，请使用平台归集。',
      'title': '资金监管',
      'funds': '资金',
      'policies': '归集策略',
      'tasks': '归集任务',
      'resources': '手续费与资源',
      'refresh': '刷新来源',
      'scan': '查询余额',
      'selectPage': '选择本页',
      'selectAll': '选择全部筛选结果',
      'clear': '清除选择',
      'classify': '设置归属与预留',
      'preview': '预览归集',
      'project': '项目',
      'platform': '平台',
      'purpose': '地址用途',
      'chain': '链',
      'asset': '币种',
      'all': '全部',
      'search': '搜索地址、名称、归属',
      'unknown': '尚未查询',
      'stale': '数据过期或查询失败',
      'signable': '可本地签名',
      'watchOnly': '仅监测',
      'conflict': '归属冲突',
      'empty': '暂无记录',
      'save': '保存',
      'cancel': '取消',
      'close': '关闭',
      'add': '新增',
      'edit': '编辑',
      'enabled': '启用',
      'disabled': '未启用',
      'name': '名称',
      'priority': '优先级（越大越优先）',
      'recipient': '归集地址',
      'minimum': '最低归集数量',
      'retain': '保留数量',
      'maximum': '单笔上限（0 为不限制）',
      'feeCap': '本次操作费用上限（主币）',
      'topUpCap': '单地址补费上限（主币）',
      'dailyCap': '每日补费和租赁支出上限（主币）',
      'delegationCap': '单次委托质押份额上限（TRX）',
      'feeAccount': '手续费钱包',
      'resourceAccount': '自有资源钱包',
      'provider': '租赁服务商',
      'resourceOrder': '资源获取顺序',
      'any': '不限',
      'frozen': '冻结，禁止转出',
      'reserved': '预留数量',
      'updateReserve': '更新选中币种的预留数量',
      'newProject': '新建本地项目',
      'monitor': '启用应用内周期扫描',
      'interval': '检查间隔（秒，至少 30）',
      'monitorNote': '退出应用后停止监测；余额变化不代表完整入账流水。',
      'release': '人工放行本批次的订单及异常地址',
      'releaseReason': '放行原因',
      'confirm': '确认并执行',
      'skipped': '跳过原因',
      'amount': '数量',
      'fee': '预计费用上限',
      'continue': '继续剩余任务',
      'pause': '暂停后续操作',
      'cancelTask': '取消未执行操作',
      'hash': '交易哈希',
      'providerConfig': 'HTTP/JSON 接口配置',
      'apiKey': 'API Key（留空保留原值）',
      'providerNote': '配置报价、下单、查询接口及字段映射。密钥只保存在本机安全存储；特殊签名需专用适配。',
      'resourceNote': '自有资源钱包需预先完成 Stake 2.0 质押。归集后的资源回收会作为独立步骤记录。',
      'previewNote': '确认范围包括补费、资源获取、归集和自有资源回收；超出批准额度时暂停。',
      'noSteps': '没有可以执行的归集项，请查看跳过原因。',
      'saved': '已保存',
      'error': '操作失败，请检查配置或节点后重试。',
      'purpose_unclassified': '未分类',
      'purpose_wallet': '普通钱包',
      'purpose_userDeposit': '长期用户收款',
      'purpose_orderDeposit': '订单收款',
      'purpose_treasury': '归集主钱包',
      'purpose_fee': '手续费钱包',
      'purpose_resource': '资源钱包',
      'state_preview': '待确认',
      'state_approved': '已确认',
      'state_ready': '待执行',
      'state_running': '执行中',
      'state_waiting': '等待链上或资源确认',
      'state_paused': '已暂停',
      'state_signed': '已签名',
      'state_pending': '待链上确认',
      'state_uncertain': '结果待核实',
      'state_confirmed': '已确认成功',
      'state_completed': '已完成',
      'state_failed': '失败',
      'state_cancelled': '已取消',
      'kind_transfer': '归集转账',
      'kind_topup': '补手续费',
      'kind_delegate': '委托资源',
      'kind_reclaim': '回收自有资源',
      'kind_rentOrder': '创建租赁订单',
      'kind_rentalPayment': '支付租赁订单',
      'kind_rentWait': '等待资源到账',
      'unclassified': '请先设置项目、平台和用途',
      'binding_conflict': '请先确认地址归属',
      'policy_conflict': '多条相同优先级策略命中',
      'no_policy': '没有启用的匹配策略',
      'cannot_sign': '本机没有可用签名密钥',
      'key_mismatch': '密钥与地址不匹配',
      'release_required': '需要人工放行并填写原因',
      'below_minimum': '可用金额低于归集阈值',
      'source_busy': '地址有待处理交易或归集任务',
      'invalid_sponsor': '手续费或资源钱包不可用',
      'sponsor_insufficient': '手续费钱包余额不足',
      'resource_insufficient': '可用资源不足',
      'resource_unavailable': '无法取得资源参数',
      'fee_wallet_required': '需要配置手续费钱包',
      'fee_cap': '超过费用上限',
      'topup_cap': '超过补费上限',
      'daily_cap': '超过每日支出上限',
      'fee_changed': '费用超过预览批准上限',
      'balance_changed': '余额或预留金额已变化',
      'binding_changed': '归属、冻结或来源状态已变化',
      'policy_changed': '策略已变化，请重新预览',
      'preview_expired': '预览已过期，请重新生成',
      'provider_unconfigured': '尚未配置租赁接口',
      'provider_unavailable': '租赁接口不可用，结果需核实',
      'provider_response': '租赁接口响应无效',
      'provider_quote': '报价或付款地址校验失败',
      'provider_order_uncertain': '订单结果不确定，请核实原订单',
      'provider_order_changed': '订单金额或付款地址发生变化',
      'quote_expired': '租赁报价已过期',
      'resource_not_received': '链上资源尚未到账',
      'delegation_changed': '资源委托记录已变化',
      'receipt_mismatch': '链上转移结果与计划不符，需人工核实',
      'self_transfer': '归集地址与来源相同',
      'project_required': '请填写项目名称',
      'invalid_policy': '请检查策略金额及配置',
      'invalid_provider': '请检查接口配置与字段映射',
      'daily_cap_required': '请设置每日支出上限',
      'activation_required': '需要先激活 TRON 地址',
      'invalid_interval': '检查间隔应为 30 至 86400 秒',
      'query_failed': '余额或手续费查询失败',
      'operation_failed': '操作失败，请核对节点与任务',
      'source_missing': '来源账户已不存在',
      'busy': '另一个操作正在进行',
      'batch_state': '当前任务状态不允许执行',
      'journal_corrupt': '任务记录不完整，请保留数据并检查',
      'key_header_only': 'API Key 只能配置在认证请求头中',
      'provider_template': '接口模板包含不支持的参数',
      'invalid_resource': '资源类型或份额无效',
      'unsupported_chain': '第一期仅支持 BSC 和 TRON',
      'estimatedFee': '预计消耗',
      'actualFee': '实际手续费',
      'totalFee': '费用上限合计',
      'tronBudgetNote': 'TRON 能量预算包含资源与可能燃烧的 TRX。费用上限按资源失效时的最坏情况计算。',
      'singleTransfer': '单笔转账',
      'rebroadcast': '重播原交易',
      'order_own_rental_burn': '自有资源 → 租赁 → TRX 补费',
      'order_rental_own_burn': '租赁 → 自有资源 → TRX 补费',
      'order_own_burn': '自有资源 → TRX 补费',
      'order_rental_burn': '租赁 → TRX 补费',
      'order_own_rental': '自有资源 → 租赁',
      'order_own': '使用自有资源',
      'order_rental': '使用租赁资源',
      'order_burn': '使用 TRX 补费',
      'order_': '不补充资源',
      'rentalOrderId': '服务商订单号',
      'rentalRequestId': '租赁请求编号',
      'resolveRental': '核实租赁订单',
      'knownOrder': '填写已核实的订单号',
      'verifiedFailure': '已核实该订单失败',
      'resolveRentalNote': '填写服务商核实结果及原因。这只更新任务记录；继续任务时再查询原订单或停止后续步骤。',
      'manual_reason_required': '请填写人工核实原因',
      'manual_failed': '经人工核实，该订单失败',
      'omni_source_required': '仅可归集已核验的 Omni 原生地址库地址',
      'autoEnable': '启用自动归集',
      'autoDisable': '停用自动归集',
      'autoEnabled': '自动归集',
      'autoAmountCap': '每日归集额度',
      'autoFees': '系统 GAS 账户',
      'autoPause': '暂停自动归集',
      'autoResume': '恢复自动归集',
      'autoForeground': '未授予 macOS 后台权限时，需保持钱包打开并解锁',
      'autoScopeHint': '使用指定 Omni 平台、用户入账用途、金额上限和系统 GAS 账户的已启用策略。试算只查询余额和费用。',
      'automatic_rule_invalid': '请检查范围、金额上限、系统 GAS 账户和租赁对账配置。',
      'automatic_paused': '自动归集已暂停',
      'background_scope': '后台授权或来源不可用',
      'background_dedicated_sponsor': '请用独立私钥导入该链的专用手续费或资源账户',
      'background_owned': '此任务由后台服务执行',
      'background_paused': '后台执行已暂停',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniS3Center => '备份中心';

  @override
  String get omniS3Destination => 'S3 备份位置';

  @override
  String get omniS3SetupHelp => '请使用已有存储桶。本机部署可填写回环 IP 和 S3 端口，其他主机须使用 HTTPS。';

  @override
  String get omniS3Endpoint => 'S3 服务地址';

  @override
  String get omniS3Bucket => '存储桶';

  @override
  String get omniS3Prefix => '对象前缀';

  @override
  String get omniS3Region => '签名区域';

  @override
  String get omniS3AccessKey => '访问密钥 ID';

  @override
  String get omniS3SecretKey => '访问密钥 Secret';

  @override
  String get omniS3RecoveryKey => '备份恢复密钥';

  @override
  String get omniS3SaveKey => '请将恢复密钥保存在此设备之外，恢复 S3 备份时需要它。';

  @override
  String get omniS3KeySaved => '我已保存恢复密钥';

  @override
  String get omniS3Connect => '验证并保存连接';

  @override
  String get omniS3CreateKey => '创建恢复密钥并启用备份';

  @override
  String get omniS3RestoreOnly => '仅连接以恢复备份';

  @override
  String get omniS3Configure => '修改 S3 连接';

  @override
  String get omniS3Connected => 'S3 连接已验证';

  @override
  String get omniS3Local => '本机 S3 · 位于此设备';

  @override
  String get omniS3Remote => '通过 HTTPS 连接的 S3';

  @override
  String get omniS3Automatic => '接入 S3 后，自动补库会先验证本地备份文件和 S3 副本，再上传公开地址。';

  @override
  String get omniS3Verified => 'S3 备份已回读验证';

  @override
  String get omniS3Pending => 'S3 备份待验证';

  @override
  String get omniS3Restore => '从 S3 恢复平台';

  @override
  String get omniS3Platform => '平台';

  @override
  String get omniS3NoPlatforms => '连接 OmniVault 后即可选择平台。';

  @override
  String get omniS3ExistingWallet => '此平台已有本地钱包。请选择尚未初始化的平台进行恢复。';

  @override
  String get omniS3FindVersions => '查找备份版本';

  @override
  String get omniS3NoVersions => '此平台暂无已完成的备份。';

  @override
  String get omniS3Restored => '平台已恢复。查看恢复的批次后，可重新启用自动补库。';

  @override
  String get omniS3SettingsError => '请检查 S3 配置。本机 HTTP 须使用回环 IP，其他主机须使用 HTTPS。';

  @override
  String get omniS3AccessError => 'S3 拒绝访问。请检查访问密钥和存储桶权限。';

  @override
  String get omniS3Unavailable => 'S3 未成功响应。请检查服务地址后重试。';

  @override
  String get omniS3Invalid => 'S3 备份校验失败。请检查备份，或尝试较早的版本。';

  @override
  String get omniS3RecoveryError => '无法使用此恢复密钥验证该平台的备份。恢复要求本地平台尚未初始化。';

  @override
  String get omniS3Timeout => '等待 S3 响应超时，备份仍待验证。';

  @override
  String get omniS3Started => '开始验证 S3 快照';

  @override
  String get omniS3CiphertextVerified => 'S3 密文已回读校验，正在确认完成标记。';

  @override
  String get omniAutoSetLocalBackup => '设置本地备份';

  @override
  String get omniAutoLocalBackupRequired => '请先设置备份密码并选择可写入的本地备份目录，再启用自动补库。';

  @override
  String get omniAutoPausedForLocalBackup => '自动补库已暂停，待设置本地备份';

  @override
  String get omniConnectionHistoryAccess => '旧备份目录暂时无法读取，钱包会自动重试。';

  @override
  String get omniConnectionUseKey => '使用已有恢复密钥';

  @override
  String get omniConnectionManagement => '备份与自动管理';

  @override
  String get omniConnectionScopeHint => '适用于此连接下现有和以后新增的所有平台。';

  @override
  String get omniConnectionSaveEnable => '保存并启用自动管理';

  @override
  String get omniConnectionSave => '保存备份设置';

  @override
  String get omniConnectionPause => '暂停自动管理';

  @override
  String get omniConnectionDefaultFolder => '使用默认目录';

  @override
  String get omniConnectionLocalFolder => '本地加密备份';

  @override
  String get omniConnectionS3Optional => '添加 S3 备份（可选）';

  @override
  String get omniConnectionLocalPassword => '设置一次备份密码，换机时用它恢复本地文件。';

  @override
  String get omniConnectionUsesS3Key => '本地文件也可以用已保存的 S3 恢复密钥恢复。';

  @override
  String get omniConnectionVerified => '已备份';

  @override
  String get omniConnectionPending => '待备份';

  @override
  String get omniConnectionHistory => '历史备份补传';

  @override
  String get omniConnectionHistoryFolder => '补入旧备份目录';

  @override
  String get omniConnectionHistoryPassword => '请用旧文件原来的备份密码解锁。';

  @override
  String get omniConnectionHistoryConflict => '找到多份不同的历史，请选择要恢复的备份。';

  @override
  String get omniConnectionUnlock => '解锁已有 S3 备份';

  @override
  String get omniConnectionNeedsKey => '请在连接设置中输入已有 S3 备份的恢复密钥。';

  @override
  String get omniConnectionReadOnly => '此 S3 连接仅用于恢复，请先启用 S3 备份。';

  @override
  String get omniConnectionMissingSeed => '本机缺少对应助记词';

  @override
  String get omniConnectionRestored => '已恢复并验证平台钱包历史';

  @override
  String get omniConnectionManaged => '自动管理已启用';

  @override
  String get omniConnectionManualRecovery => '恢复指定备份';

  @override
  String get omniConnectionArchiveDone => '已检查旧备份目录';

  @override
  String get omniConnectionRecoveryReady => '已验证备份恢复密钥';

  @override
  String get omniConnectionS3Backfill => '接通 S3 后自动补传已有的钱包历史。';

  @override
  String get omniConnectionBackupSource => '旧备份文件';

  @override
  String get omniConnectionActiveHint => '每批地址先验证加密备份，再向 OmniVault 上传公开地址。';

  @override
  String get omniDeviceBusiness => '平台业务';

  @override
  String get omniDevicePlatformInfo => '平台信息';

  @override
  String get omniDeviceDeposits => '入账记录';

  @override
  String get omniDeviceCallbacks => '回调日志';

  @override
  String get omniDeviceRetry => '重试回调';

  @override
  String get omniDeviceResume => '继续上次请求';

  @override
  String get omniDeviceResumeHint =>
      '钱包会沿用原请求编号。如果 OmniVault 已经处理过这次推送，就会返回原结果。';

  @override
  String get omniDeviceRetryHint => 'OmniVault 将向这个平台再次推送这笔入账通知。';

  @override
  String get omniDeviceNoGrants =>
      '在 OmniVault「系统设置 → 外部设备」为这台钱包开通所需的平台业务权限。开通后会自动显示在这里。';

  @override
  String get omniDeviceDepositMissing => 'OmniVault 在所选平台中找不到这笔入账。';

  @override
  String get omniDeviceCallbackConflict => 'OmniVault 提示请求编号已用于其他操作，请核对上游访问日志。';

  @override
  String get omniDeviceUncertain => '推送结果待确认。可先核对回调日志，再沿用原请求编号继续。';

  @override
  String get omniDeviceAwaitingPreparation =>
      '钱包已就绪，等待 OmniVault 发起备库。日常自动补库策略已关闭。';

  @override
  String get omniDeviceTxHash => '交易哈希';

  @override
  String get omniDeviceFilters => '更多筛选';

  @override
  String get omniDeviceSearch => '查询';

  @override
  String get omniDeviceAddressMode => '地址模式';

  @override
  String get omniDeviceNoRecords => '没有符合条件的记录';

  @override
  String get omniDeviceConfirmations => '确认数';

  @override
  String get omniDeviceCallback => '回调';

  @override
  String omniDeviceStatus(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'enabled': '已启用',
      'disabled': '已停用',
      'paused': '业务已暂停',
      'all': '全部状态',
      'detected': '已检测',
      'confirming': '确认中',
      'success': '成功',
      'failed': '失败',
      'delivered': '回调已送达',
      'pending': '等待中',
      'no_url': '未配置回调地址',
      'suppressed': '已停止推送',
      'address_pool': '地址库',
      'legacy_hd': '系统旧钱包',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniPoolCheckPending => '检查待续传批次';

  @override
  String omniPoolUploadCheckResult(int confirmed, int ready, int needsBackup) {
    return '已确认入库 $confirmed 批 · 可续传 $ready 批 · 待备份 $needsBackup 批';
  }

  @override
  String omniPoolNextIndex(int index) {
    return '下一个派生索引：$index';
  }

  @override
  String omniPoolIndexRange(int start, int end) {
    return '派生索引范围：$start–$end';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get securityVerify => '驗證';

  @override
  String get walletAddressChecked => '餘額查詢時間';

  @override
  String get walletRevealPrivateKey => '查看私鑰';

  @override
  String get walletSecretHidden => '內容已隱藏';

  @override
  String get walletShowSecret => '顯示';

  @override
  String get walletHideSecret => '隱藏';

  @override
  String get walletCopyPrivateKey => '複製私鑰';

  @override
  String get walletPrivateKeyCopied => '私鑰已複製';

  @override
  String get walletSecretCopyFailed => '複製失敗，請重試。';

  @override
  String get activityStatus => '狀態';

  @override
  String get securityLegacyCopies => '部分舊版鑰匙圈項目仍存在。下次解鎖錢包時會重試清理。';

  @override
  String get securityPassword => '錢包密碼';

  @override
  String get securityCreatePassword => '設定錢包密碼';

  @override
  String get securityConfirmPassword => '再次輸入密碼';

  @override
  String get securityLocked => '錢包已鎖定';

  @override
  String get securityUnlock => '解鎖';

  @override
  String get securityUnlockHint => '輸入錢包密碼以存取你的帳戶。';

  @override
  String get securitySetupHint =>
      '請使用 12–256 個字元。離線保管助記詞、私鑰和 Omni 備份憑證，忘記密碼時可用來復原錢包。';

  @override
  String get securityWrongPassword => '錢包密碼不正確。';

  @override
  String get securityPasswordLength => '錢包密碼需要 12–256 個字元。';

  @override
  String get securityPasswordMismatch => '兩次輸入的密碼不一致。';

  @override
  String get securityInvalidCode => '驗證碼無效。';

  @override
  String get securityUsedCode => '請等待驗證器產生新的動態碼。';

  @override
  String get securityRetry => '嘗試次數過多，請稍後重試。';

  @override
  String get securityStorageError => '無法讀取或儲存錢包保護資料，請檢查安全儲存空間後重試。';

  @override
  String get securityCode => '動態驗證碼';

  @override
  String get securityNewCode => '新驗證器的動態碼';

  @override
  String get securityScanFactor =>
      '使用 Google Authenticator 掃碼或輸入設定金鑰，再用產生的 6 位動態碼驗證。';

  @override
  String get securityBindFactor => '綁定驗證器';

  @override
  String get securityReplaceFactor => '更換驗證器';

  @override
  String get securityRecoveryCodes => '復原碼';

  @override
  String get securitySaveCodes => '請離線保管復原碼。驗證器遺失時，可用錢包密碼和其中一組復原碼重新綁定。';

  @override
  String get securityCodesSaved => '已儲存復原碼';

  @override
  String get securityConfirmSensitive => '驗證敏感操作';

  @override
  String get securityConfirmTransfer => '授權轉帳';

  @override
  String get securityChangePassword => '修改錢包密碼';

  @override
  String get securityAutoLock => '自動鎖定';

  @override
  String get securityAutoLockHint => '閒置達到所選時間後，需輸入錢包密碼解鎖。';

  @override
  String securityAutoLockMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String get securityAutoLockOff => '關閉';

  @override
  String get securityNewPassword => '新錢包密碼';

  @override
  String get securityFactorEnabled => '已啟用動態驗證';

  @override
  String get securityFactorHint => '用於金鑰匯出和批次歸集';

  @override
  String get securityRecoverFactor => '復原驗證器存取';

  @override
  String get securityRecoveryCode => '復原碼';

  @override
  String get securityShowPassword => '顯示密碼';

  @override
  String get securityHidePassword => '隱藏密碼';

  @override
  String get omniLockSettings => '鎖定頁 Omni';

  @override
  String get omniLockShowStatus => '鎖定頁顯示 Omni 狀態';

  @override
  String get omniLockShowHint => '只顯示各類作業狀態。暫停入口始終可用。';

  @override
  String get omniLockStatusShown => '顯示狀態';

  @override
  String get omniLockStatusHidden => '隱藏狀態';

  @override
  String get omniLockControls => 'Omni 狀態';

  @override
  String get omniGuideRefillNext => '在 Omni 選擇平台，再點「背景補庫」。';

  @override
  String get omniGuideSweepNext => '選擇已啟用的歸集規則，再點電腦圖示。';

  @override
  String get omniGuideHidden => '要開啟背景作業，請先解鎖，再選擇平台或歸集規則。';

  @override
  String get omniGuideApproval => '等待 macOS 許可';

  @override
  String get omniGuideAllowInSettings => '在「登入項目與延伸功能」允許星舟錢包在背景執行。';

  @override
  String get omniGuideOpenSettings => '系統設定';

  @override
  String get omniGuideUnlockSetup => '解鎖後設定';

  @override
  String get omniGuideUnlockResume => '解鎖後恢復';

  @override
  String get omniGuideResume => '已暫停，驗證身分後可恢復。';

  @override
  String get omniGuideSettingsFailed => '無法開啟系統設定。';

  @override
  String get omniActivityConnection => '連線狀態';

  @override
  String get omniActivityCurrentTask => '目前作業';

  @override
  String get omniActivityNoConnectionRecord => '暫無連線檢查記錄';

  @override
  String get omniActivityNoConnections => '未設定連線';

  @override
  String get omniActivityNotChecked => '尚未檢查連線';

  @override
  String omniActivityConnected(int connected, int total) {
    return '$connected/$total 個連線正常';
  }

  @override
  String omniActivityLastChecked(String time) {
    return '最近檢查 $time';
  }

  @override
  String omniActivityStarted(String time) {
    return '開始於 $time';
  }

  @override
  String get omniActivityIdle => '目前沒有作業';

  @override
  String get omniActivityUnknown => '暫無法確認執行狀態';

  @override
  String get omniActivityCheckingInventory => '正在檢查庫存';

  @override
  String get omniActivitySyncingAddresses => '正在同步地址';

  @override
  String get omniActivityRefilling => '正在補庫';

  @override
  String get omniActivityReconciling => '正在核對歸集記錄';

  @override
  String get omniActivityCheckingCollection => '正在檢查歸集規則';

  @override
  String get omniActivityCollecting => '正在執行歸集步驟';

  @override
  String get omniLockPauseAction => '暫停';

  @override
  String get omniLockRefill => '同步與補庫';

  @override
  String get omniLockSweep => '自動歸集';

  @override
  String get omniLockOff => '未開啟';

  @override
  String get omniLockOnline => '可執行';

  @override
  String get omniLockWaiting => '背景服務暫未回應';

  @override
  String get omniLockPaused => '已暫停';

  @override
  String get omniLockUnknown => '暫無法讀取狀態';

  @override
  String get omniLockPauseRefill => '暫停同步與補庫';

  @override
  String get omniLockPauseSweep => '暫停自動歸集';

  @override
  String get omniLockPauseHint => '暫停後續作業。已提交的訂單和轉帳仍可核對。請先解鎖並進入設定以恢復。';

  @override
  String omniLockPauseDone(String job) {
    return '已暫停$job。';
  }

  @override
  String get omniLockPauseFailed => '暫停失敗，請重試。';

  @override
  String get omniLockResume => '恢復所有已暫停的 Omni 作業';

  @override
  String get omniLockNoPauses => '目前沒有已暫停的 Omni 作業。';

  @override
  String get securityLock => '鎖定錢包';

  @override
  String get activityTitle => '動態';

  @override
  String get walletAccountsTitle => '帳戶';

  @override
  String get walletReceive => '收款';

  @override
  String get omniCollect => '歸集';

  @override
  String get omniRemoveEnvironment => '刪除環境';

  @override
  String get omniRemovePlatform => '刪除平台';

  @override
  String get omniRemoveLocalOnly => '從本機錢包刪除此範圍及本機地址庫。鏈上資金和 Omni 伺服器記錄仍保留。';

  @override
  String omniRemovePlatformCount(int count) {
    return '涉及 $count 個平台';
  }

  @override
  String omniRemoveAssetCount(int addresses, int seeds) {
    return '本機已產生 $addresses 個地址，涉及 $seeds 組助記詞。';
  }

  @override
  String get omniRemoveKeepAssets => '保留資產（加密備份）';

  @override
  String get omniRemoveKeepAssetsHint => '為每個含助記詞的平台儲存可復原的 .akpool 檔案。';

  @override
  String get omniRemoveNoBackupWarning => '沒有可用備份時，刪除本機助記詞後可能無法動用相關地址上的資金。';

  @override
  String get omniRemoveConfirm => '確認刪除';

  @override
  String get omniRemoveWithBackup => '備份後刪除';

  @override
  String get omniRemoveWithoutBackup => '刪除且不備份';

  @override
  String get omniRemoveBackupDestination => '選擇加密備份儲存位置';

  @override
  String get omniRemoveComplete => '已從本機刪除。';

  @override
  String omniRemoveBackupComplete(String path) {
    return '已從本機刪除。已驗證的備份儲存在 $path';
  }

  @override
  String get omniRemoveChanged => '地址庫或平台範圍已變更，請重新查看刪除清單。';

  @override
  String get omniRemoveJobs => '此範圍仍有背景補庫或歸集授權。請先撤銷相應授權，再刪除。';

  @override
  String get omniRemoveBusy => '這些地址仍有處理中的交易或歸集。請在作業完成後再刪除。';

  @override
  String get omniRemoveRecoverPlatform => '復原已刪除的平台';

  @override
  String get omniRemoveRecoverHint =>
      '如果你有此平台的 .akpool 備份，可以先復原助記詞和地址，再重新加入平台。';

  @override
  String get omniRemoveReaddPlatform => '僅重新加入';

  @override
  String get backgroundPresence => '鎖定後保持在線';

  @override
  String get backgroundPresenceHint => '允許此裝置在錢包鎖定或退出後向此平台傳送在線心跳。補庫和歸集需要各自授權。';

  @override
  String get backgroundPresenceSent => '心跳已送達';

  @override
  String get omniLockPresence => '保持連線';

  @override
  String get omniLockPausePresence => '暫停保持連線';

  @override
  String get omniGuidePresenceNext => '開啟 Omni 平台詳情，選擇「鎖定後保持在線」。';

  @override
  String omniActivityLastHeartbeat(String time) {
    return '最近心跳 $time';
  }

  @override
  String get backgroundRefill => '背景補庫';

  @override
  String get backgroundSweep => '背景歸集';

  @override
  String get backgroundRefillHint =>
      '允許這台 Mac 在介面鎖定或退出時，從本平台現有 Omni 錢包衍生地址、驗證備份並補庫。';

  @override
  String get backgroundSweepHint =>
      '允許這台 Mac 在介面鎖定或退出時執行已核准的歸集規則。手續費和資源僅使用明確選定的獨立專用帳戶。';

  @override
  String get backgroundEnabled => '背景服務已啟用';

  @override
  String get backgroundApproval => '請在 macOS 系統設定中允許背景項目。';

  @override
  String get backgroundOff => '背景項目未啟用';

  @override
  String get backgroundUnavailable => '需要 macOS 13 或更新版本';

  @override
  String get backgroundMissing => '找不到錢包內建的背景項目，請重新安裝應用程式。';

  @override
  String get backgroundInstallFailed => '暫時無法啟動背景服務。請重試。';

  @override
  String get backgroundInstallRetry => '重試啟動背景服務';

  @override
  String get backgroundSettings => '開啟登入項目設定';

  @override
  String get backgroundRevoke => '撤銷背景授權';

  @override
  String get backgroundAuthorize => '授權背景作業';

  @override
  String get appName => '星舟錢包';

  @override
  String get manageWalletsTitle => '錢包';

  @override
  String get manageUpdateFailed => '更新失敗';

  @override
  String get manageWalletChanged => '錢包簿已變更，請重新核對刪除清單。';

  @override
  String get manageAdd => '建立或匯入';

  @override
  String get managePlatform => '平台';

  @override
  String get manageAllChains => '全部網路';

  @override
  String get manageAllPlatforms => '全部平台';

  @override
  String get manageNoPlatform => '無平台';

  @override
  String get manageType => '類型';

  @override
  String get manageAllTypes => '全部類型';

  @override
  String get manageSort => '排序';

  @override
  String get manageValueSort => '資產從高到低';

  @override
  String get manageNameSort => '名稱升序';

  @override
  String get manageNewestSort => '最新加入';

  @override
  String get manageMnemonicCategory => '助記詞錢包';

  @override
  String get managePrivateKeyCategory => '獨立私鑰地址';

  @override
  String get manageRevealPhrase => '查看助記詞';

  @override
  String get manageGenerateAddress => '產生地址';

  @override
  String get manageFilters => '篩選與排序';

  @override
  String get manageFiltersActive => '已篩選';

  @override
  String get manageBatchSelect => '批次選取';

  @override
  String get manageSelectionDone => '結束選取';

  @override
  String manageAddressMatches(int count) {
    return '$count 個地址';
  }

  @override
  String manageMatches(int count) {
    return '$count 個錢包';
  }

  @override
  String get manageQueryBalances => '查詢全部餘額';

  @override
  String manageSummaryValued(int valued, int total) {
    return '已估值 $valued / $total';
  }

  @override
  String get manageChainValueScope => '目前估值僅彙總所選網路的資產。';

  @override
  String get manageSelectPage => '選擇本頁';

  @override
  String get manageSelectAll => '選擇全部篩選結果';

  @override
  String manageSelected(int count) {
    return '已選 $count 個';
  }

  @override
  String get manageClear => '清空選擇';

  @override
  String get manageDelete => '刪除';

  @override
  String get manageCurrent => '目前';

  @override
  String manageAccounts(int count) {
    return '$count 個帳戶';
  }

  @override
  String get manageNotQueried => '未查詢';

  @override
  String get manageConfirmDelete => '確認刪除';

  @override
  String get manageCancel => '取消';

  @override
  String manageDeleteCounts(int wallets, int accounts) {
    return '刪除 $wallets 個錢包、$accounts 個帳戶';
  }

  @override
  String get manageDeleteExplanation =>
      '將從目前錢包簿移除所選紀錄和簽章金鑰，同時清理別名及餘額快取。恢復存取需要重新匯入助記詞或私鑰。既有遷移恢復來源繼續保留。';

  @override
  String get manageDeleteActive => '包含目前帳戶。刪除後將選中剩餘帳戶，全部刪空後返回歡迎頁。';

  @override
  String get manageDeleteWallet => '刪除錢包';

  @override
  String get manageDeleteAccount => '刪除帳戶';

  @override
  String get manageUseAccount => '使用此帳戶';

  @override
  String get msgSyncing => '同步中…';

  @override
  String get msgRefreshAssets => '刷新資產';

  @override
  String get msgManageNetworks => '管理網路';

  @override
  String get msgStablecoins => '穩定幣';

  @override
  String get msgOtherCoins => '其他幣種';

  @override
  String get msgAddTokens => '添加幣種';

  @override
  String get msgSearchAssetsOrNetworks => '搜索資產或網路';

  @override
  String get msgNativeCoinsPayNetworkFeesUnsyncedBalancesAppear =>
      '原生幣用於支付網路費用。未同步餘額顯示為 —。';

  @override
  String get msgTokensAreIdentifiedByNetworkAndContractMatching =>
      '按網路與合約區分代幣；同名代幣不會自動合併。';

  @override
  String get msgNoMatchingAssets => '沒有匹配的資產。';

  @override
  String msgAssetDetails(String p0) {
    return '$p0 資產詳情';
  }

  @override
  String get msgSend => '發送';

  @override
  String get msgReceive => '接收';

  @override
  String get msgUseThisNetwork => '設為當前鏈';

  @override
  String get msgRefreshBalance => '刷新餘額';

  @override
  String get msgNetwork => '網路';

  @override
  String get msgWalletAddress => '錢包地址';

  @override
  String get msgRpcUrl => 'RPC 地址';

  @override
  String get msgBlockExplorer => '區塊瀏覽器';

  @override
  String get msgExplorerLinkCopied => '瀏覽器鏈接已複製';

  @override
  String get msgCopyExplorerLink => '複製瀏覽器鏈接';

  @override
  String get msgSystemDefault => '跟隨系統';

  @override
  String get languageSimplifiedChinese => '簡體中文';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get msgLanguage => '語言';

  @override
  String get msgPreferencesCouldNotBeSavedPreviousSettingsMay =>
      '偏好未能保存，重啓後可能恢復舊設置。';

  @override
  String get msgYourKeysYourWallet => '你的密鑰，\n你的錢包。';

  @override
  String get msgManageYourOnchainAssetsCreateAWalletOr =>
      '輕鬆管理你的鏈上資產。\n創建錢包，或導入已有帳戶，即可開始。';

  @override
  String get msgSelfCustodyWallet => '自托管錢包';

  @override
  String get msgTransactionsAreSignedOnThisDeviceYouControl =>
      '交易在本機簽名，密鑰由你掌握。';

  @override
  String get msgSecureDeviceStorage => '系統安全存儲';

  @override
  String get msgRecoveryCredentialsStayInThisDeviceSSecure =>
      '恢復憑證保存在本機系統安全存儲中。';

  @override
  String get msgChooseYourNetworks => '網路由你選擇';

  @override
  String get msgRpcConnectionsStartOnlyAfterYouEnableA => '啓用網路後，才會連接對應的 RPC。';

  @override
  String get msgGetStartedWithWallet => '開始使用星舟錢包';

  @override
  String get msgChooseHowToGetStarted => '選擇適合你的方式';

  @override
  String get msgCreateWallet => '創建新錢包';

  @override
  String get msgImportRecoveryPhrase => '導入助記詞';

  @override
  String get msgImportPrivateKey => '導入私鑰';

  @override
  String get msgImportPrivateKeyFile => '批量導入私鑰表格';

  @override
  String get msgCsvTsvColumnsChainPrivateKey => 'CSV / TSV · 包含「鏈」「私鑰」兩列';

  @override
  String get msgKeepYourRecoveryPhraseAndPrivateKeysSafe =>
      '請妥善保管助記詞與私鑰，它們是恢復錢包的憑證。';

  @override
  String get msgNetworksAndRpc => '網路與 RPC';

  @override
  String get msgNoNetworkSelectedEnableANetworkToQuery => '尚未選擇網路。啓用網路後才會查詢餘額。';

  @override
  String get msgTransactionNetwork => '當前操作鏈';

  @override
  String get msgTestnet => '測試網';

  @override
  String get msgMainnet => '主網';

  @override
  String endpointCount(int p0) {
    return '$p0 個節點 · 失敗自動切換';
  }

  @override
  String get msgActiveEndpoint => '當前可用節點';

  @override
  String get msgSyncingMore => '○ 同步中…';

  @override
  String get msgRpcConnected => '● RPC 已連接';

  @override
  String get msgNotSynced => '○ 尚未同步';

  @override
  String get msgEditRpc => '編輯 RPC';

  @override
  String get msgAddCustomNetwork => '添加自定義鏈';

  @override
  String get msgWalletSecurity => '錢包安全';

  @override
  String get msgAccountSource => '帳戶來源';

  @override
  String get msgDerivationPath => '派生路徑';

  @override
  String get msgPrivateKeyImport => '私鑰導入';

  @override
  String get msgRecoveryPhrasesAndPrivateKeysRemainInSecure =>
      '助記詞與私鑰僅保存在本機安全存儲中，請自行保管恢復憑證。';

  @override
  String get msgWalletManagement => '錢包管理';

  @override
  String walletAndAccountSummary(int p0, int p1) {
    return '$p0 個錢包 · $p1 個帳戶\n創建、導入更多錢包，或在助記詞錢包下繼續添加帳戶。';
  }

  @override
  String get msgManageWalletsAndAccounts => '管理錢包與帳戶';

  @override
  String get msgChooseFileToImport => '選擇表格導入';

  @override
  String get msgBackup => '備份';

  @override
  String get msgIcloudGoogleDriveBackupNotConnected =>
      'iCloud / Google Drive 雲備份（暫未接入）';

  @override
  String get msgKeepYourRecoveryCredentialsInASecureOffline =>
      '請將恢復憑證妥善保存在離線安全位置。';

  @override
  String get msgOnchainAssets => '鏈上資產';

  @override
  String get msgViewAll => '查看全部';

  @override
  String get msgAssets => '資產';

  @override
  String get msgBalance => '餘額';

  @override
  String get msgStatus => '狀態';

  @override
  String get msgSynced => '已同步';

  @override
  String msgNetworksQueried(String p0, int p1) {
    return '$p0/$p1\n鏈已查詢';
  }

  @override
  String get msgQueriedBalanceDistribution => '已查詢餘額分布';

  @override
  String get msgStablecoinOverview => '穩定幣總覽';

  @override
  String get msgRefreshStablecoins => '刷新穩定幣';

  @override
  String msgCurrentAccount(String p0) {
    return '當前帳戶 · $p0';
  }

  @override
  String msgTrackedTotal(String p0) {
    return '已展示 $p0 總量';
  }

  @override
  String get msgQueriedSubtotal => '已查詢合計';

  @override
  String msgNetworksQueriedMore(String p0, int p1, String p2) {
    return '$p0/$p1 條鏈已查詢$p2';
  }

  @override
  String get msgFullySynced => ' · 已完整同步';

  @override
  String get msgCoverageIsIncomplete => ' · 餘額可能尚未完整';

  @override
  String get msgIncludesTrackedUsdtBinancePegVersionsTokenQuantities =>
      '含已展示的 USDT0 / Binance-Peg 版本；僅按代幣數量匯總，不是美元估值。';

  @override
  String get msgOnlyAddedCircleUsdcContractsAreCountedBy =>
      '僅匯總已添加的 Circle USDC 合約，按代幣數量統計。';

  @override
  String get msgViewNetworkDistribution => '查看各鏈分布 →';

  @override
  String msgByNetwork(String p0) {
    return '各鏈 $p0';
  }

  @override
  String get msgEnableQueryNetworks => '啓用查詢網路';

  @override
  String msgNoAddedYet(String p0) {
    return '尚未添加 $p0';
  }

  @override
  String get msgAddTokensToViewTheirNetworkDistribution => '添加幣種後即可查看跨鏈分布。';

  @override
  String get msgEnableStablecoinNetworks => '啓用穩定幣查詢網路';

  @override
  String msgOfQueriedBalances(String p0) {
    return '佔已查詢餘額 $p0%';
  }

  @override
  String get msgZeroBalance => '餘額為 0';

  @override
  String get msgAwaitingOnchainBalance => '等待鏈上餘額';

  @override
  String get msgCopyReceiveAddress => '複製收款地址';

  @override
  String get msgQuerying => '查詢中…';

  @override
  String get msgCurrentAccountReceiveAddress => '當前帳戶收款地址';

  @override
  String msgTokenContractDecimals(int p0) {
    return '合約地址 · $p0 位精度';
  }

  @override
  String get msgCheckTheNetworkAndContractBeforeReceivingToken =>
      '請核對收款網路和合約。此處用於查看與收款，暫不提供代幣轉賬。';

  @override
  String get msgCannotReadThisTokenCheckTheNetworkContract =>
      '無法讀取代幣，請檢查網路、合約與節點。';

  @override
  String get msgAddingATokenChangesItsDisplayOnlyIt => '添加僅改變資產展示，不會發起授權或交易。';

  @override
  String get msgCommonStablecoins => '常用穩定幣';

  @override
  String get msgAddedCustomTokens => '已添加的自定義代幣';

  @override
  String get msgHideToken => '隱藏代幣';

  @override
  String get msgAddCustomToken => '添加自定義代幣';

  @override
  String get msgTokenContractAddress => '代幣合約地址';

  @override
  String get msgProcessing => '處理中…';

  @override
  String get msgReadTokenInfo => '讀取代幣信息';

  @override
  String msgDecimals(String p0, int p1) {
    return '$p0 · $p1 位精度';
  }

  @override
  String get msgCustomTokensWithMatchingTickersAreNotAutomatically =>
      '自定義同名代幣不會自動計入 USDT / USDC 匯總。';

  @override
  String msgMatchesAPresetContractItWillBeIncluded(String p0) {
    return '已匹配預置合約，將計入 $p0 匯總。';
  }

  @override
  String get msgAdded => '已添加';

  @override
  String get msgConfirmAddition => '確認添加';

  @override
  String get msgSwitchTheme => '切換主題';

  @override
  String get msgClose => '關閉';

  @override
  String get msgSelectWallet => '選擇錢包';

  @override
  String get msgRecoveryPhraseWallet => '助記詞錢包';

  @override
  String get msgSwap => '兌換';

  @override
  String get msgMakeSureTheReceivingNetworkMatchesTheNetwork =>
      '請確認接收資產的網路與你選擇的網路一致。';

  @override
  String get msgEnableMultipleNetworksToViewBalancesOnlySelected =>
      '可同時啓用多條鏈查看餘額。只有點擊保存後，選中的網路才會訪問 RPC。';

  @override
  String get msgDisconnectAllNetworks => '斷開所有網路';

  @override
  String get msgSaveNetworkSelection => '保存網路選擇';

  @override
  String get msgTapANetworkNameToUseItFor => '點擊網路名稱可切換當前鏈；勾選框用於同時啓用多條鏈。';

  @override
  String get msgUseForTransactions => '設為當前操作鏈';

  @override
  String get msgRecoveryPhraseVerificationFailedCheckWordsAnd =>
      '助記詞校驗不正確，請重新核對第 2、6、10 個單詞。';

  @override
  String get msgVerifyRecoveryPhrase => '驗證恢復助記詞';

  @override
  String get msgWriteDownRecoveryPhrase => '記錄恢復助記詞';

  @override
  String get msgVerifyAndOpenWallet => '驗證並進入錢包';

  @override
  String get msgIWroteItDownVerify => '我已記錄，繼續驗證';

  @override
  String get msgWrittenVerify => '記錄  ✓     →     ② 驗證';

  @override
  String get msgWriteDownVerify => '① 記錄     →     ② 驗證';

  @override
  String get msgEnterTheRequestedWordsToFinishCreatingYour =>
      '請輸入指定位置的單詞，驗證後完成創建。';

  @override
  String get msgWriteDownTheseWordsInOrderAndKeep => '請按順序記錄以下單詞，保存在離線安全位置。';

  @override
  String msgWord(String p0) {
    return '第 $p0 個單詞';
  }

  @override
  String get msgDoNotScreenshotCopyOrSendYourRecovery =>
      '不要截圖、複製或發送助記詞。校驗在本機完成。';

  @override
  String get msgImportWallet => '導入錢包';

  @override
  String get msgEnterYourExistingRecoveryPhraseSeparatingWordsWith =>
      '輸入已有錢包的助記詞，單詞之間用空格分隔。';

  @override
  String get msgImport => '導入';

  @override
  String get msgEnterYourOrWordRecoveryPhrase => '請輸入 12 或 24 個助記詞單詞';

  @override
  String get msgChooseANetworkToViewAfterImporting => '請選擇導入後要查看的網路。';

  @override
  String get msgPrivateKeyImportFailedPleaseTryAgain => '私鑰導入失敗，請重試。';

  @override
  String get msgRestoreAnAccountWithAnEvmTronHexadecimal =>
      '使用已有的 EVM / TRON 十六進制私鑰恢復帳戶，無需助記詞。';

  @override
  String get msgImporting => '導入中…';

  @override
  String get msgImportAndOpenWallet => '導入並進入錢包';

  @override
  String get msgSelectANetwork => '請選擇網路';

  @override
  String get msgPrivateKey => '私鑰';

  @override
  String get msgHexadecimalCharactersOptionallyPrefixedWithX =>
      '64 位十六進制，可帶 0x 前綴';

  @override
  String get msgShowPrivateKey => '顯示私鑰';

  @override
  String get msgHidePrivateKey => '隱藏私鑰';

  @override
  String get msgPrivateKeysStayInSecureDeviceStorageAfter =>
      '私鑰僅保存在本機系統安全存儲中。導入成功後，將連接所選網路查詢餘額；私鑰不會發送給 RPC。';

  @override
  String get msgImportResults => '導入結果';

  @override
  String get msgDone => '知道了';

  @override
  String msgImportedSkippedOrFailed(String p0, String p1) {
    return '成功 $p0 條 · 跳過或失敗 $p1 條';
  }

  @override
  String msgRow(String p0, String p1) {
    return '第 $p0 條：$p1';
  }

  @override
  String get msgAmountMustBeGreaterThanZero => '金額必須大於 0。';

  @override
  String get msgAmountExceedsTheAvailableBalance => '金額超過當前餘額。';

  @override
  String msgSendMore(String p0) {
    return '發送 $p0';
  }

  @override
  String msgSignedOnThisDevice(String p0, String p1) {
    return '$p0 · $p1 · 在本機完成簽名';
  }

  @override
  String get msgCheckTheTransactionStatusFirst => '請先確認交易狀態';

  @override
  String get msgSignAndBroadcast => '簽名並廣播';

  @override
  String get msgRecipientAddress => '收款地址';

  @override
  String msgAmount(String p0) {
    return '金額（$p0）';
  }

  @override
  String msgAvailable(String p0, String p1, String p2) {
    return '可用餘額：$p0 $p1 · $p2';
  }

  @override
  String get msgInsufficientBandwidthConsumesTrxAnUnactivatedRecipientMay =>
      '帶寬不足時消耗 TRX，接收方未激活可能另收費用';

  @override
  String get msgGasFeesAreChargedSeparately => 'Gas 費另行扣除';

  @override
  String msgTransactionHash(String p0) {
    return '交易哈希：$p0';
  }

  @override
  String get msgSettings => '設置';

  @override
  String get msgYourKeysStayWithYouTransactionsAreSigned => '密鑰由你掌握\n簽名在本機完成';

  @override
  String get msgHome => '首頁';

  @override
  String get msgChooseNetwork => '選擇網路';

  @override
  String get msgChainIdMustBeAValidPositiveInteger => 'Chain ID 必須是有效的正整數。';

  @override
  String get msgThisChainIdAlreadyExistsEditItsRpc =>
      '該 Chain ID 已存在，請編輯現有網路的 RPC。';

  @override
  String get msgConfigureAtLeastOneRpcUrl => '請至少配置一個 RPC 地址。';

  @override
  String get msgTronHttpApiIsAvailableTheMainnetGenesis =>
      'TRON HTTP API 可用，已驗證主網創世區塊。';

  @override
  String get msgRpcIsAvailableAndItsChainIdMatches =>
      'RPC 可用，Chain ID 與網路配置一致。';

  @override
  String get msgConnectionCheckFailedCheckTheRpcUrlNetwork =>
      '檢測失敗，請檢查 RPC 地址、網路或訪問憑證。';

  @override
  String get msgCouldNotSaveNetworkSettingsPleaseTryAgain => '網路配置保存失敗，請重試。';

  @override
  String get msgAddCustomEvmNetwork => '添加自定義 EVM 鏈';

  @override
  String get msgEditNetworkAndRpc => '編輯網路與 RPC';

  @override
  String get msgEnterOneRpcUrlPerLineInPriority =>
      '每行填寫一個 RPC 地址，按順序嘗試；失敗後自動切換，後續優先使用可用節點。';

  @override
  String get msgSaving => '保存中…';

  @override
  String get msgSaveNetworkSettings => '保存網路配置';

  @override
  String get msgNetworkName => '網路名稱';

  @override
  String get msgForExampleBase => '例如：Base';

  @override
  String get msgForExample => '例如：8453';

  @override
  String get msgNativeCurrencySymbol => '原生代幣符號';

  @override
  String get msgForExampleEth => '例如：ETH';

  @override
  String get msgHttpsPrimaryEndpointHttpsBackupEndpoint =>
      'https://第一個節點\nhttps://備用節點';

  @override
  String get msgOneUrlPerLineOrderSetsPriorityDuplicates => '每行一個；順序即優先級，自動去重。';

  @override
  String get msgRestoreBuiltInFreeEndpoints => '恢復內置免費節點';

  @override
  String get msgBlockExplorerUrlOptional => '區塊瀏覽器地址（可選）';

  @override
  String get msgChecking => '檢測中…';

  @override
  String get msgCheckRpcConnection => '檢測 RPC 連接';

  @override
  String get msgOperationFailedPleaseTryAgain => '操作失敗，請重試。';

  @override
  String get msgRenameAccount => '重命名帳戶';

  @override
  String get msgRenameWallet => '重命名錢包';

  @override
  String walletAccountCount(String p0, int p1) {
    return '$p0 · $p1 個帳戶';
  }

  @override
  String get privateKeyBackupTitle => '備份私鑰';

  @override
  String get privateKeyBackupNote => '選擇網路，並妥善備份私鑰。還原這個錢包時需要它。';

  @override
  String get privateKeyBackedUp => '我已備份私鑰';

  @override
  String get privateKeySaveAndOpen => '儲存並開啟錢包';

  @override
  String get privateKeySaveFailed => '無法儲存私鑰錢包，請重試。';

  @override
  String get msgPrivateKeyWallet => '私鑰錢包';

  @override
  String get msgCopyAccountAddress => '複製帳戶地址';

  @override
  String get msgAddAccount => '添加帳戶';

  @override
  String walletAndAccountCount(int p0, int p1) {
    return '$p0 個錢包 · $p1 個帳戶';
  }

  @override
  String get msgARecoveryPhraseWalletCanHaveMultipleAccounts =>
      '一個助記詞錢包可添加多個帳戶；新的助記詞或私鑰會保存為獨立錢包。';

  @override
  String get msgSearchWalletsAccountsOrAddresses => '搜索錢包、帳戶或地址';

  @override
  String get msgNoMatchingWalletsOrAccounts => '沒有匹配的錢包或帳戶';

  @override
  String get msgExistingWalletsAreKeptYouCanSwitchAt => '已有的錢包會保留，可隨時切換。';

  @override
  String get msgRestoreAWalletAndAddDerivedAccounts => '恢復錢包，並繼續添加派生帳戶';

  @override
  String get msgImportOneEvmTronAccount => '導入已有的單個 EVM / TRON 帳戶';

  @override
  String get msgImportMultipleAccountsFromCsvTsv => '從 CSV / TSV 導入多個帳戶';

  @override
  String get msgNamesMustContainCharacters => '名稱需要包含 1 至 64 個字符。';

  @override
  String get msgSaveName => '保存名稱';

  @override
  String get msgName => '名稱';

  @override
  String get msgCustomToken => '自定義代幣';

  @override
  String get msgInvalidTokenInformationReadTheContractAgain =>
      '代幣信息無效，請重新讀取合約。';

  @override
  String get msgTokenSymbolContainsInvalidCharacters => '代幣符號包含無效字符。';

  @override
  String get msgTheTokenContractReturnedAnInvalidValue => '代幣合約返回值無效。';

  @override
  String get msgInvalidTokenSymbol => '代幣符號無效。';

  @override
  String get msgOnlyTokensWithDecimalsAreSupported => '僅支持 0–36 位精度的代幣。';

  @override
  String get msgCannotReadTheTokenSymbol => '無法讀取代幣符號。';

  @override
  String get msgInvalidTokenSymbolEncoding => '代幣符號編碼無效。';

  @override
  String get msgInvalidTokenSymbolLength => '代幣符號長度無效。';

  @override
  String get msgCannotReadTheSavedTokenListExistingRecords =>
      '本機代幣列表無法讀取，未覆蓋原有記錄。';

  @override
  String get msgThisTokenHasAlreadyBeenAddedOnThis => '該鏈上的代幣已添加。';

  @override
  String get msgNetworkDisabled => '未啓用網路';

  @override
  String get msgQueryingMore => '查詢中';

  @override
  String get msgQueryFailed => '查詢失敗';

  @override
  String get msgTronMainnetIdentifierDoesNotMatchTheProtocol =>
      'TRON 主網標識與協議不匹配。';

  @override
  String get msgEnterTheNetworkNameAndNativeCurrencySymbol => '請填寫網路名稱和原生代幣符號。';

  @override
  String get msgEnterAValidHttpHttpsUrl => '請輸入有效的 HTTP / HTTPS 地址。';

  @override
  String get msgCannotAccessKeychainQuitRebuildAndRunThe =>
      '無法訪問系統鑰匙串（-34018）。請退出應用並重新編譯運行；熱重載無法更新原生簽名權限。';

  @override
  String get msgCannotAccessSecureDeviceStorageCheckThatKeychain =>
      '無法訪問本機安全存儲，請檢查系統鑰匙串是否已解鎖及訪問是否被允許。';

  @override
  String get msgCannotReadSavedNetworkSettingsCheckTheStored =>
      '本機網路配置無法讀取，請檢查保存的數據。';

  @override
  String get msgAccountIndexIsOutOfRange => '帳戶序號超出有效範圍。';

  @override
  String get msgInvalidRecoveryPhraseCheckTheWordsAndTheir => '助記詞無效，請檢查單詞和順序。';

  @override
  String get msgCannotDeriveTheEvmPrivateKey => '無法派生 EVM 私鑰。';

  @override
  String get msgInvalidPrivateKeyEnterHexadecimalCharacters =>
      '私鑰無效，應為 64 位十六進制字符串。';

  @override
  String get msgPrivateKeyValueIsOutOfRange => '私鑰無效，數值超出有效範圍。';

  @override
  String get msgInvalidPrivateKeyCannotCreateAnAccount => '私鑰無效，無法創建帳戶。';

  @override
  String get msgBinance => '幣安';

  @override
  String get msgTron => '波場';

  @override
  String msgRpcNetworkMismatchExpectedReceived(String p0, String p1) {
    return 'RPC 鏈不匹配：預期 $p0，實際 $p1。';
  }

  @override
  String msgAllRpcEndpointsAreUnavailableTryAgainLater(int p0) {
    return '全部 $p0 個 RPC 節點均不可用，請稍後重試或編輯節點列表。';
  }

  @override
  String get msgTheTokenAndNetworkDoNotMatch => '代幣與網路不匹配。';

  @override
  String get msgTheRpcReturnedADifferentTransactionHash => 'RPC 返回的交易哈希不匹配。';

  @override
  String get msgBroadcastStatusIsUncertainCheckTheTransactionHash =>
      '無法確認交易是否已廣播。請先按交易哈希查詢確認狀態，避免再次發起轉賬。';

  @override
  String msgEnterAValidAmountWithAtMostDecimal(int p0) {
    return '請輸入有效金額，最多支持 $p0 位小數。';
  }

  @override
  String get msgMainWallet => '主錢包';

  @override
  String get msgNoNetworkSelected => '未選擇網路';

  @override
  String get msgChooseANetworkToView => '請先選擇要查看的鏈';

  @override
  String get msgRpcNotConnected => '未連接 RPC';

  @override
  String get msgNativeAsset => '原生資產';

  @override
  String get msgConnectionFailed => '連接失敗';

  @override
  String get msgAwaitingSync => '待同步';

  @override
  String get msgWallet => '錢包';

  @override
  String get msgRpcRequestTimedOutCheckTheUrlOr => 'RPC 請求超時，請檢查地址或更換節點。';

  @override
  String get msgRpcRequestFailedCheckTheNetworkEndpointOr =>
      'RPC 請求失敗，請檢查網路、節點地址或訪問憑證。';

  @override
  String msgCouldNotConnectToEditRpcSettingsOr(String p0) {
    return '$p0 連接失敗，可在設置中修改 RPC 或重試。';
  }

  @override
  String get msgTheAccountHasChangedReopenThisAsset => '帳戶已切換，請重新打開資產。';

  @override
  String get msgCouldNotSaveNetworkSelectionPleaseTryAgain => '網路選擇保存失敗，請重試。';

  @override
  String get msgPrivateKeyAccountImported => '私鑰帳戶已導入';

  @override
  String get msgTheAccountWasSavedButCouldNotBe => '帳戶已保存，加載失敗，請重新打開錢包。';

  @override
  String get msgCannotReadThisFile => '無法讀取表格文件。';

  @override
  String get msgNoImportableRowsTheHeaderMustContainChain =>
      '表格沒有可導入的數據。首行為：鏈,私鑰';

  @override
  String importedRowSummary(int p0, String p1) {
    return '成功導入 $p0 條$p1。';
  }

  @override
  String msgFailed(String p0) {
    return '，$p0 條失敗';
  }

  @override
  String get msgChain => '鏈';

  @override
  String msgSelectedConnectingToRpc(String p0) {
    return '已選擇 $p0，正在連接 RPC…';
  }

  @override
  String msgNetworkSettingsSaved(String p0) {
    return '$p0 網路配置已保存';
  }

  @override
  String get msgSwapsAreNotConnectedNoOrderOrSignature => '兌換功能尚未接入，沒有創建訂單或簽名。';

  @override
  String get msgUnavailable => '暫不可用';

  @override
  String get msgAddressCopied => '地址已複製';

  @override
  String get msgSelectANetworkBeforeSending => '發送前請先選擇網路。';

  @override
  String msgTransactionBroadcast(String p0) {
    return '交易已廣播：$p0';
  }

  @override
  String get msgWalletOperationFailedPleaseTryAgain => '錢包操作失敗，請重試。';

  @override
  String get msgMostRecentlyBroadcastTransaction => '最近廣播的交易';

  @override
  String get msgEnterAValidTronAddressStartingWithT =>
      '請輸入有效的 TRON 地址（T 開頭，含正確校驗碼）。';

  @override
  String get msgTheTronEndpointReturnedAnErrorTryAnother =>
      'TRON 節點返回錯誤，請更換節點或稍後重試。';

  @override
  String get msgTronNetworkMismatchAMainnetEndpointIsRequired =>
      'TRON 節點網路不匹配：需要 TRON 主網。';

  @override
  String msgAllTronEndpointsAreUnavailableTryAgainLater(int p0) {
    return '全部 $p0 個 TRON 節點均不可用，請稍後重試或編輯節點列表。';
  }

  @override
  String get msgTrcQueryFailedCheckTheContractAndEndpoint =>
      'TRC20 合約查詢失敗，請檢查合約和節點。';

  @override
  String get msgTheTronEndpointReturnedADifferentAccountS =>
      'TRON 節點返回了不同帳戶的餘額。';

  @override
  String get msgTheTronEndpointReturnedAnInvalidBalance => 'TRON 節點返回的餘額無效。';

  @override
  String get msgTrxAmountIsOutOfRange => 'TRX 金額超出有效範圍。';

  @override
  String get msgTronReferenceBlockIsInvalidOrStaleCheck =>
      'TRON 參考區塊無效或已過期，請檢查本機時間和節點。';

  @override
  String get msgTheTronEndpointDidNotConfirmTheBroadcast => 'TRON 節點未確認交易廣播。';

  @override
  String get msgCannotReadTheWalletBookCheckSecureStorage =>
      '本機錢包簿無法讀取，請檢查安全存儲。';

  @override
  String get msgAccount => '帳戶 1';

  @override
  String msgPrivateKeyAccount(String p0) {
    return '私鑰帳戶 $p0';
  }

  @override
  String get msgSavedPrivateKeyAccountDataIsCorrupted => '本機保存的私鑰帳戶數據已損壞。';

  @override
  String msgWalletMore(String p0) {
    return '錢包 $p0';
  }

  @override
  String get msgUnsupportedNetwork => '不支持的鏈。';

  @override
  String get msgDuplicateEntrySkipped => '重復記錄，已跳過。';

  @override
  String get msgOnlyRecoveryPhraseWalletsCanDeriveAdditionalAccounts =>
      '只有助記詞錢包可以派生新帳戶。';

  @override
  String msgAccountMore(String p0) {
    return '帳戶 $p0';
  }

  @override
  String get msgAccountNotFound => '找不到此帳戶。';

  @override
  String get msgWalletNotFound => '找不到此錢包。';

  @override
  String get msgUnexpectedErrorPleaseTryAgain => '未知錯誤，請稍後重試。';

  @override
  String get msgSelfCustodyEvmTron => '自托管 · EVM / TRON';

  @override
  String get portfolioOverview => '地址總覽';

  @override
  String get portfolioByCoin => '按幣種';

  @override
  String get portfolioReferenceValue => '參考資產估值';

  @override
  String get portfolioValuedSubtotal => '已估值合計';

  @override
  String get portfolioAllAddresses => '全部關聯地址';

  @override
  String get portfolioAllNetworks => '全部啟用網路';

  @override
  String get portfolioAllAssets => '全部資產';

  @override
  String get portfolioSimple => '簡潔';

  @override
  String get portfolioDetailed => '詳細';

  @override
  String get portfolioDisplaySettings => '資產顯示';

  @override
  String get portfolioDisplayMode => '顯示模式';

  @override
  String get portfolioInitialCount => '首屏幣種數量';

  @override
  String get portfolioAll => '全部';

  @override
  String get portfolioSort => '資產排序';

  @override
  String get portfolioSortValue => '估值由高至低';

  @override
  String get portfolioStableFirst => '穩定幣優先';

  @override
  String get portfolioSortName => '名稱';

  @override
  String get portfolioHideZero => '隱藏已確認的零餘額';

  @override
  String get portfolioShowSpam => '顯示索引服務標記的疑似垃圾資產';

  @override
  String portfolioExpand(String p0) {
    return '展開全部（$p0）';
  }

  @override
  String get portfolioCollapse => '收起';

  @override
  String get portfolioSelectCoin => '選擇幣種';

  @override
  String get portfolioSearch => '搜尋幣種、合約或網路';

  @override
  String portfolioChainCount(int p0) {
    return '$p0 條鏈';
  }

  @override
  String portfolioCoinCount(int p0) {
    return '$p0 個幣種';
  }

  @override
  String get portfolioInformation => '估值與查詢詳情';

  @override
  String get portfolioValueExplanation =>
      '按 USDT 市價估算，1 USDT≈1 USD；僅包含已啟用網路下已新增和已發現的資產。';

  @override
  String get portfolioVersionExplanation =>
      'USDT0、Binance-Peg 版本使用 USDT 參考價；同名符號不會自動歸併或匹配行情。';

  @override
  String portfolioCoverage(String p0, String p1, String p2) {
    return '$p0/$p1 項持倉已查詢 · $p2 項未定價';
  }

  @override
  String get portfolioPartial => '部分結果';

  @override
  String get portfolioStalePrices => '行情已過期，使用近期快取';

  @override
  String get portfolioNoPrice => '暫無參考價格';

  @override
  String get portfolioNoAssets => '沒有符合條件的資產';

  @override
  String get portfolioShowZero => '查看零餘額資產';

  @override
  String get portfolioRefresh => '重新整理餘額與行情';

  @override
  String get portfolioSourceRpc => '餘額來自 RPC';

  @override
  String get portfolioSourceIndexer => '索引服務發現';

  @override
  String get portfolioPriceSource => '行情：Binance 公開 USDT 交易對';

  @override
  String portfolioUpdated(String p0) {
    return '行情時間：$p0';
  }

  @override
  String get portfolioTestnetExcluded => '測試網資產不計入估值。';

  @override
  String get discoveryServices => '資產索引服務';

  @override
  String get discoveryConfigure => '設定自動發現';

  @override
  String get discoveryNotConfigured => '自動發現未設定';

  @override
  String get discoveryQuerying => '正在發現資產…';

  @override
  String get discoveryPartial => '資產發現尚未完成';

  @override
  String get discoveryUnavailable => '自動發現暫不可用';

  @override
  String get discoveryLoadMore => '繼續載入資產';

  @override
  String discoveryConfigureProvider(String p0) {
    return '設定 $p0';
  }

  @override
  String get discoveryGetKey => '取得 API Key';

  @override
  String get discoveryDocs => '官方文件';

  @override
  String get discoveryPlans => '方案與額度';

  @override
  String get discoveryApiKey => '服務 API Key';

  @override
  String get discoveryKeyHint => '填入自己的服務金鑰，並非錢包私鑰';

  @override
  String get discoveryKeyRequired => '請填寫服務 API Key。';

  @override
  String get discoveryPrivacy => '啟用後，所選服務商會收到對應網路的關聯公開地址。服務金鑰保存在本機安全儲存中。';

  @override
  String get discoveryAssignments => '選擇網路（將取代該網路的現有索引服務）';

  @override
  String get discoveryChooseNetwork => '請至少選擇一個受支援的已啟用網路。';

  @override
  String get discoveryTest => '測試連線';

  @override
  String get discoveryConnected => '連線成功，金鑰與回應有效。';

  @override
  String get discoverySaveEnable => '儲存並啟用';

  @override
  String get discoveryEnabled => '已啟用';

  @override
  String get discoveryDisabled => '已停用';

  @override
  String get discoveryDisable => '停用';

  @override
  String get discoveryDelete => '刪除設定';

  @override
  String get discoveryEdit => '設定';

  @override
  String get discoveryUnauthorized => '服務金鑰無效或權限不足，請檢查金鑰和方案權限。';

  @override
  String get discoveryLimited => '索引服務額度不足或觸發限流，請稍後重試。';

  @override
  String get discoveryResponseInvalid => '索引服務回傳了無效的資產資料。';

  @override
  String get discoveryRequestFailed => '索引服務連線失敗，已關注資產仍可查看。';

  @override
  String get discoverySettingsUnreadable => '無法讀取索引服務設定，原記錄已保留。';

  @override
  String get discoverySaveFailed => '索引服務設定儲存失敗，請重試。';

  @override
  String get discoveryUnsupported => '本應用尚未接入該服務在此網路的資產發現。';

  @override
  String get discoveryWatch => '加入關注';

  @override
  String get discoveryWatched => '已加入關注資產';

  @override
  String get discoveryMoralisGuide =>
      '註冊 Moralis → 取得 Web3 API Key → 選擇 Ethereum、Polygon 或 BNB Chain。額度以方案頁為準。';

  @override
  String get discoveryAlchemyGuide =>
      '建立 Alchemy App → 啟用 Ethereum 或 Polygon → 複製 API Key。本應用使用 Token API。';

  @override
  String get discoveryTronGridGuide =>
      '登入 TronGrid → 建立 API Key → 啟用 TRON 主網。本應用發現 TRC20 持倉。';

  @override
  String get discoveryLinkCopied => '瀏覽器未能開啟，連結已複製。';

  @override
  String get discoveryNoEnabledNetworks => '請先啟用一個受支援網路，再設定自動發現。';

  @override
  String get portfolioAddressDetails => '關聯地址';

  @override
  String get portfolioBalanceStatus => '餘額狀態';

  @override
  String get portfolioSpam => '疑似垃圾資產';

  @override
  String get portfolioNoCoin => '目前篩選下沒有幣種';

  @override
  String get discoveryNotConfiguredShort => '未設定';

  @override
  String get settingsSearch => '搜尋設定';

  @override
  String get settingsSearchHint => '語言、顯示模式、RPC…';

  @override
  String get settingsQuickLinks => '常用設定';

  @override
  String get settingsCategories => '全部設定';

  @override
  String get settingsWallets => '錢包與帳戶';

  @override
  String get settingsWalletsHint => '管理、建立與匯入';

  @override
  String get settingsAssetsHint => '顯示偏好與關注幣種';

  @override
  String get settingsData => '網路與資料';

  @override
  String get settingsDataHint => '網路 RPC 與資產索引服務';

  @override
  String get settingsSecurity => '安全與備份';

  @override
  String get settingsSecurityHint => '帳戶安全資訊與備份說明';

  @override
  String get settingsGeneral => '一般';

  @override
  String get settingsGeneralHint => '語言與外觀主題';

  @override
  String get settingsAppearance => '外觀主題';

  @override
  String get settingsLight => '淺色';

  @override
  String get settingsDark => '深色';

  @override
  String get settingsWatchedTokens => '關注幣種管理';

  @override
  String get settingsNoResults => '找不到相關設定';

  @override
  String get settingsClearSearch => '清除搜尋';

  @override
  String get settingsUnavailable => '暫未接入';

  @override
  String get settingsNetworkDisabled => '未啟用';

  @override
  String get settingsNetworkEnabled => '已啟用';

  @override
  String get settingsNetworkState => '啟用網路';

  @override
  String get settingsBackupHint => '請妥善離線保管復原憑證。雲端備份暫未接入。';

  @override
  String get settingsMatchedOption => '已定位此設定';

  @override
  String get omniImportTitle => '預覽 OmniVault 匯入';

  @override
  String get omniImportResult => 'OmniVault 匯入結果';

  @override
  String omniReading(int count) {
    return '正在驗證，已處理 $count 列…';
  }

  @override
  String get omniConfirm => '確認匯入';

  @override
  String get omniNewWallet => '新錢包';

  @override
  String get omniAliasesAdded => '新增別名';

  @override
  String get omniDuplicates => '重複';

  @override
  String get omniSkipped => '略過';

  @override
  String get omniFailed => '失敗';

  @override
  String get omniAllRows => '全部記錄';

  @override
  String get omniNoRows => '此類別沒有記錄';

  @override
  String omniLine(int line) {
    return '第 $line 列';
  }

  @override
  String get omniPreviousPage => '上一頁';

  @override
  String get omniNextPage => '下一頁';

  @override
  String get omniWalletAliases => '錢包別名';

  @override
  String get omniHeader => 'OmniVault CSV 必須包含七個必要欄位，且表頭不能重複。';

  @override
  String get omniInvalidEncoding => '檔案必須使用 UTF-8 編碼。';

  @override
  String omniMalformedCsv(int line) {
    return '第 $line 列的 CSV 引號格式無效。';
  }

  @override
  String get omniColumnCount => '此列欄位數與表頭不一致。';

  @override
  String get omniInvalidStatus => '無法識別私鑰匯出狀態。';

  @override
  String get omniInvalidIdentity => '平台和 UID 各需 1 至 256 個字元，且不能包含控制字元。';

  @override
  String get omniInvalidAddress => '原地址在該鏈上的格式無效。';

  @override
  String get omniAddressMismatch => '私鑰衍生地址與原地址不一致。';

  @override
  String get omniWalletChanged => '錢包簿已有變更，請重新開啟檔案驗證。';

  @override
  String get omniStorageError => '加密錢包資料庫未能完成此操作。';

  @override
  String get walletUnlockRequired =>
      '開啟錢包需要存取 Mac 的「登入」鑰匙圈。點選「立即解鎖」，在 macOS 系統視窗中授權。';

  @override
  String get walletUnlockNow => '立即解鎖';

  @override
  String get walletStorageMigrationTitle => '移轉舊版錢包資料';

  @override
  String get walletKeychainQuiet => '自動授權提示已暫停。點選「立即解鎖」，現在就能在 macOS 系統視窗中授權。';

  @override
  String get walletLegacyStorageInvalid => '無法讀取舊版錢包記錄。請檢查原本的登入鑰匙圈後再試。';

  @override
  String walletStorageMigrationCount(int count) {
    return '還有 $count 筆舊鑰匙圈記錄需要 macOS 授權。';
  }

  @override
  String get walletStorageMigrationAllow =>
      '點選「繼續移轉」可立即授權一筆舊記錄。選擇「永遠允許」可讓 macOS 記住這筆授權。';

  @override
  String get walletStorageMigrationItems => '查看待移轉記錄';

  @override
  String get walletStorageMigrationContinue => '繼續移轉';

  @override
  String get walletStorageRecheck => '重新檢查';

  @override
  String get walletStorageOmniWaiting =>
      'OmniVault 的裝置或備份資料仍待授權。移轉這些資料後，錢包會恢復已開啟的自動同步。';

  @override
  String get omniRecordTooLarge => 'CSV 中有一筆記錄超過支援的大小。';

  @override
  String get omniSearchHint => '搜尋錢包名稱、平台、UID 或地址前綴';

  @override
  String get omniFileHint => '支援 OmniVault CSV 或包含鏈和私鑰的 CSV/TSV';

  @override
  String get transferChooseAsset => '選擇要發送的資產';

  @override
  String get transferReview => '核對轉帳';

  @override
  String get transferEdit => '修改轉帳';

  @override
  String get transferSender => '轉出地址';

  @override
  String get transferContract => '代幣合約';

  @override
  String get transferFee => '預計網路手續費';

  @override
  String get transferTronFeeNote => 'TRX 手續費會隨可用能量和頻寬變化。';

  @override
  String get transferViewTransaction => '查看鏈上交易';

  @override
  String get transferInvalidRecipient => '請輸入該網路的有效收款地址。';

  @override
  String get transferAmountTooLarge => '金額超過該網路支援的範圍。';

  @override
  String get transferSimulationFailed => '網路未通過轉帳模擬，請檢查金額和收款地址。';

  @override
  String get transferTokenDecimalsChanged => '代幣合約回傳的精度不同，請重新整理代幣資訊後再發送。';

  @override
  String get transferFeeUnavailable => '無法估算手續費，請重試或檢查 RPC 節點。';

  @override
  String get transferInsufficientFee => '原生幣餘額不足，無法支付本次轉帳及其網路手續費。';

  @override
  String get transferReviewExpired => '請重新核對轉帳後再簽名。';

  @override
  String get walletBalancesTitle => '全部錢包餘額';

  @override
  String walletBalancesStarted(String time) {
    return '$time 開始查詢';
  }

  @override
  String get walletBalancesChecking => '查詢中';

  @override
  String get walletBalancesPaused => '已暫停';

  @override
  String get walletBalancesFinished => '查詢完成';

  @override
  String get walletBalancesLoadFailed => '錢包列表讀取失敗';

  @override
  String walletBalancesProgress(String state, int checked, int total) {
    return '$state · $checked / $total 個帳戶';
  }

  @override
  String get walletBalancesScope =>
      '按美元估值從高到低排列。指定鏈的錢包查來源鏈，其餘錢包查已啟用網路。涵蓋原生幣、內建和關注的代幣，以及已設定的代幣探索。測試網資產不計入估值。';

  @override
  String walletBalancesIncompleteCount(int count) {
    return '$count 個帳戶結果不完整';
  }

  @override
  String get walletBalancesPause => '暫停查詢';

  @override
  String get walletBalancesResume => '繼續查詢';

  @override
  String get walletBalancesBackground => '轉到背景查詢';

  @override
  String get walletBalancesNoNetwork => '無可查詢網路';

  @override
  String get walletBalancesQueryIncomplete => '餘額或代幣探索不完整';

  @override
  String get walletBalancesTokenListError => '無法讀取關注代幣';

  @override
  String get walletBalancesMissingPrices => '部分資產缺少報價';

  @override
  String get walletBalancesNoHoldings => '查詢範圍內餘額為零。';

  @override
  String get walletBalancesWaiting => '正在等待首批結果…';

  @override
  String get walletBalancesEmpty => '沒有可查詢的錢包。';

  @override
  String get omniPoolTitle => 'OmniVault 地址庫';

  @override
  String get omniProjectAdd => '新增連線';

  @override
  String get omniProjectName => '連線名稱';

  @override
  String get omniProjectNameError => '請輸入 1–64 個字元的連線名稱。';

  @override
  String get omniProjectRename => '重新命名連線';

  @override
  String get omniProjectArchive => '封存連線';

  @override
  String get omniProjectRestore => '還原連線';

  @override
  String get omniProjectArchiveList => '已封存連線';

  @override
  String get omniProjectActive => '常用連線';

  @override
  String get omniProjectArchived => '連線已封存。';

  @override
  String get omniProjectRestored => '連線已還原。';

  @override
  String get omniProjectExists => '此連線已儲存。';

  @override
  String get omniProjectExistsArchived => '此連線已封存。選擇「還原連線」即可重新加入專案列表。';

  @override
  String get omniProjectSearch => '搜尋連線名稱、主機、平台名稱或代碼';

  @override
  String get omniProjectEmpty => '新增 OmniVault 連線後即可查看授權平台。';

  @override
  String get omniProjectNoResults => '沒有相符的連線或平台。';

  @override
  String get omniProjectUnchecked => '尚未檢查';

  @override
  String get omniProjectConnecting => '連線中';

  @override
  String get omniProjectConnected => '已連線';

  @override
  String get omniProjectPending => '等待授權';

  @override
  String get omniProjectUnavailable => '連線檢查失敗';

  @override
  String omniProjectCheckTime(String time) {
    return '檢查於 $time';
  }

  @override
  String omniProjectCacheTime(String time) {
    return '平台列表核驗於 $time';
  }

  @override
  String omniProjectInventoryTime(String time) {
    return '庫存同步於 $time';
  }

  @override
  String get omniPoolSetupHelp =>
      '在 OmniVault「地址庫 → 庫存與裝置」登記此裝置並授權平台。透過獨立可信管道核對伺服器指紋。';

  @override
  String get omniPoolDevice => '裝置 ID';

  @override
  String get omniPoolFingerprint => 'SHA-256 指紋';

  @override
  String get omniPoolCopyPublicKey => '複製裝置公鑰';

  @override
  String get omniPoolServerKey => '伺服器公鑰（PEM）';

  @override
  String get omniPoolConnect => '連線';

  @override
  String get omniPoolConnection => '連線設定';

  @override
  String get omniPoolNoPlatforms => '此裝置尚未取得平台授權。';

  @override
  String get omniPoolRefreshPlatforms => '重新整理平台';

  @override
  String get omniPoolCreate => '建立平台助記詞';

  @override
  String get omniPoolExportMnemonic => '匯出平台助記詞';

  @override
  String get omniPoolExportHelp => '持有助記詞即可控制它產生的地址，請離線保管。';

  @override
  String get omniPoolSeedLabel => '助記詞';

  @override
  String get omniPoolActiveSeed => '目前';

  @override
  String get omniPoolHistoricalSeed => '歷史';

  @override
  String get omniPoolRevealMnemonic => '驗證身分並顯示';

  @override
  String get omniPoolExportAuthReason => '顯示平台助記詞';

  @override
  String get omniPoolExportAuthFailed => '身分驗證未通過，請重試。';

  @override
  String get omniPoolExportAuthUnavailable => '目前無法進行 macOS 身分驗證。';

  @override
  String get omniPoolCopyMnemonic => '複製助記詞';

  @override
  String get omniPoolSeedCopied => '助記詞已複製';

  @override
  String get omniPoolExportError => '無法讀取平台助記詞。';

  @override
  String get omniPoolCopySeedError => '無法複製助記詞。';

  @override
  String get omniPoolWriteWords => '請離線保存這些助記詞，並填寫第 3 和第 18 個詞。';

  @override
  String omniPoolWord(int index) {
    return '第 $index 個詞';
  }

  @override
  String get omniPoolCount => '數量（1–1,000）';

  @override
  String get omniPoolGenerate => '產生地址';

  @override
  String get omniPoolUpload => '上傳';

  @override
  String get omniPoolUploadPublicHelp => '上傳僅傳送公開地址和入庫所需的識別資料。私鑰和助記詞保留在本機。';

  @override
  String omniPoolUploadAll(int count) {
    return '上傳全部待上傳批次（$count）';
  }

  @override
  String omniPoolUploadProgress(int uploaded, int total) {
    return '正在上傳批次（$uploaded/$total）…';
  }

  @override
  String omniPoolUploadResult(int uploaded, int total) {
    return '已確認上傳 $uploaded/$total 個批次。';
  }

  @override
  String get omniPoolCheckLocalBatch => '檢查本機批次與備份';

  @override
  String get omniPoolCheckRemoteBatch => '查詢批次是否已入庫';

  @override
  String get omniPoolSendBatch => '傳送公開地址並等待入庫回執';

  @override
  String get omniPoolSaveReceipt => '在本機記錄上傳確認';

  @override
  String omniPoolStepFailed(String step) {
    return '失敗步驟 · $step';
  }

  @override
  String get omniPoolRequestTimeout => '等待 OmniVault 回應逾時。';

  @override
  String get omniPoolRequestRejected => 'OmniVault 拒絕了請求。';

  @override
  String get omniPoolRecheckReceipt => '核對原批次是否已入庫';

  @override
  String get omniPoolBatchConflict => 'OmniVault 已有相同的批次 ID，但內容不同。';

  @override
  String get omniPoolAddressReserved => '本批次有地址已被 OmniVault 預留。';

  @override
  String get omniPoolAddressIssued => '本批次有地址已被 OmniVault 分配。';

  @override
  String get omniPoolAddressInInventory => '本批次有地址已存在於 OmniVault 庫存中。';

  @override
  String get omniPoolInvalidBatch => 'OmniVault 拒絕了批次格式，請核對批次 ID、鏈、地址和錢包識別碼。';

  @override
  String get omniPoolReplayError => 'OmniVault 回報請求 ID 重複，或防重放服務暫不可用。';

  @override
  String get omniWireDeviceAuth => 'OmniVault 回傳 HTTP 401。請核對裝置登記、公鑰及本機時間。';

  @override
  String get omniWireEndpoint => '找不到所請求的錢包裝置介面，請核對 HTTPS 位址及伺服器版本。';

  @override
  String get omniWireRedirect => 'OmniVault 回傳重新導向，請填寫最終的 HTTPS 服務位址。';

  @override
  String get omniWireUnavailable => 'OmniVault 或其閘道暫時無法使用。';

  @override
  String get omniWireRefillExpired => '補庫任務的租約已到期。';

  @override
  String get omniWireRefillChanged => '庫存或策略已變更，目前無須完成該補庫任務。';

  @override
  String get omniWireRefillMissing => 'OmniVault 已找不到該補庫任務。';

  @override
  String get omniWireRefillMismatch => '批次的鏈或地址數量與補庫任務不符。';

  @override
  String get omniAutoPending => '待自動補庫';

  @override
  String get omniAutoManaged => '請透過「立即檢查」繼續處理該自動補庫批次。';

  @override
  String get omniPoolReceiptUnconfirmed => '這批地址的入庫結果尚未確認。重試時會先查詢同一批次是否已入庫。';

  @override
  String omniPoolRequestId(String id) {
    return '請求 ID $id';
  }

  @override
  String get omniPoolBackupVerified => '本機加密備份已儲存並驗證。';

  @override
  String omniPoolGenerated(int count, String chain) {
    return '已產生 $count 個 $chain 公開地址。';
  }

  @override
  String get omniPoolViewBatchAddresses => '查看地址';

  @override
  String omniPoolBatchAddressCount(int count) {
    return '$count 個地址';
  }

  @override
  String get omniPoolBatchReadError => '無法讀取此本機批次的公開地址。';

  @override
  String omniPoolBatchId(String id) {
    return '批次 ID $id';
  }

  @override
  String get omniPoolUploaded => '已上傳';

  @override
  String get omniPoolReady => '待上傳';

  @override
  String get omniPoolBatches => '本機批次';

  @override
  String get omniPoolNeedsBackup => '需要已驗證的備份';

  @override
  String get omniPoolBackup => '儲存本機加密備份';

  @override
  String get omniPoolBackupCopy => '另存一份加密備份';

  @override
  String get omniPoolRestore => '從備份檔案還原';

  @override
  String get omniPoolBackupRestored => '已還原平台助記詞和地址批次。';

  @override
  String get omniPoolRestoreHelp =>
      '還原時，請在另一台裝置或空的錢包中開啟同一個 OmniVault 連線與平台，然後選擇「從備份檔案還原」。';

  @override
  String get omniPoolChooseBackupHelp => '選擇此平台的 .akpool 檔案，再輸入建立備份時設定的密碼。';

  @override
  String get omniPoolPassphrase => '備份密碼（至少 12 個字元）';

  @override
  String get omniPoolConfirmPassphrase => '確認備份密碼';

  @override
  String get omniPoolContinue => '繼續';

  @override
  String get omniPoolSync => '同步庫存與地址';

  @override
  String get omniPoolSyncLogs => '同步日誌';

  @override
  String get omniPoolLogEmpty => '此平台尚無同步或上傳日誌。';

  @override
  String get omniPoolLogReadError => '無法讀取本機同步日誌。';

  @override
  String get omniPoolLogSucceeded => '成功';

  @override
  String get omniPoolLogRunning => '進行中';

  @override
  String get omniPoolLogInterrupted => '已中斷';

  @override
  String get omniPoolLogBatchMissing => '查詢時批次尚未入庫';

  @override
  String get omniPoolLogRequest => '請求';

  @override
  String omniPoolLogPage(int page, int count) {
    return '地址第 $page 頁 · $count 個地址';
  }

  @override
  String omniPoolLogSnapshot(int count) {
    return '已儲存本機庫存快照 · $count 個地址';
  }

  @override
  String get omniPoolLogCopy => '複製日誌';

  @override
  String get omniPoolLogCopied => '日誌已複製';

  @override
  String get omniPoolAvailable => '可用';

  @override
  String get omniPoolAllocated => '已分配';

  @override
  String get omniPoolDisabled => '已停用';

  @override
  String get omniPoolThreshold => '警示門檻';

  @override
  String get omniPoolOrder => '訂單';

  @override
  String get omniPoolRetry => '重試';

  @override
  String get omniPoolConnectionError => '請檢查 HTTPS 位址、公鑰與核對後的指紋。';

  @override
  String get omniPoolAccessError => '請在 OmniVault 檢查裝置登記與平台授權。';

  @override
  String get omniPoolNetworkError => '無法連線至 OmniVault，請重試。';

  @override
  String get omniPoolVerificationError => 'OmniVault 資料驗證失敗，已儲存的紀錄仍保留。';

  @override
  String get omniPoolBackupError => '備份驗證失敗，請檢查檔案、密碼與選定的平台。';

  @override
  String get omniPoolInputError => '請檢查助記詞，或輸入 1 至 1,000 的產生數量。';

  @override
  String get omniPoolError => '地址庫操作失敗。請檢查連線或本機儲存後重試。';

  @override
  String get omniPoolPlatform => '平台';

  @override
  String get omniPoolChain => '鏈';

  @override
  String get omniPoolAddresses => '地址';

  @override
  String get omniPoolAllChains => '全部鏈';

  @override
  String get omniDashboardNotSynced => '庫存尚未同步';

  @override
  String get omniDirectoryInventoryTitle => '庫存總覽';

  @override
  String get omniDirectoryRefresh => '重新整理庫存';

  @override
  String get omniDirectoryConnections => '連線';

  @override
  String get omniDirectoryScope => '連線與平台';

  @override
  String get omniDirectoryPlatforms => '個平台';

  @override
  String get omniDirectoryCovered => '已同步';

  @override
  String get omniDirectoryNotSynced => '待同步';

  @override
  String get omniDirectoryCacheFailed => '無法讀取已儲存的庫存。';

  @override
  String get omniDirectoryRefreshFailed => '有平台重新整理失敗，仍顯示最近核驗的庫存。';

  @override
  String get omniDirectoryPlatformFailed => '重新整理失敗';

  @override
  String get omniDashboardAuthorized => '裝置已授權';

  @override
  String get omniDashboardLowStock => '庫存偏低';

  @override
  String get omniDashboardBatchOverview => '批次概覽';

  @override
  String get omniDashboardBatchUnit => '個本機批次';

  @override
  String get omniDashboardNeedsBackup => '待備份';

  @override
  String get omniDashboardBatchActions => '手動產生';

  @override
  String get omniDashboardViewTab => '查看';

  @override
  String get omniDashboardOperationsTab => '操作';

  @override
  String get omniDashboardBackupActions => '備份與助記詞';

  @override
  String get omniBackupDetails => '備份詳情與還原說明';

  @override
  String get omniBackupFilePath => '備份檔案路徑';

  @override
  String get omniBackupS3 => 'S3 備份';

  @override
  String get omniBackupVerified => '已驗證';

  @override
  String get omniBackupReadbackVerified => '已回讀驗證';

  @override
  String get omniBackupPending => '待驗證';

  @override
  String get omniDashboardGoToBackup => '前往備份';

  @override
  String get omniDashboardSyncActions => '同步與上傳';

  @override
  String get omniDashboardSyncComplete => '庫存和地址已同步。';

  @override
  String get omniDashboardOperationStatus => '操作狀態';

  @override
  String get omniDashboardUploadQueue => '逐個上傳批次';

  @override
  String get omniDashboardBatchDetails => '詳細資料';

  @override
  String get omniDashboardCount => '數量';

  @override
  String get omniDashboardBatchId => '批次 ID';

  @override
  String get omniDashboardAddress => '公開地址';

  @override
  String get omniDashboardOwner => '分配給';

  @override
  String get omniDashboardStatus => '狀態';

  @override
  String get omniDashboardActions => '操作';

  @override
  String get omniDashboardCopyAddress => '複製地址';

  @override
  String get omniDashboardClearSearch => '清除搜尋';

  @override
  String omniDashboardRange(int from, int to, int total) {
    return '第 $from–$to 筆，共 $total 筆';
  }

  @override
  String get omniPoolSearchAddress => '搜尋地址、UID、訂單或批次';

  @override
  String get invalidDerivationPath =>
      '請輸入完整路徑，如 m/44\'/60\'/0\'/0/1。每級索引範圍為 0–2147483647，最多 255 級。';

  @override
  String get duplicateDerivationPath => '此錢包已有帳戶使用其中的派生路徑，請為兩條鏈選擇尚未使用的路徑。';

  @override
  String get derivedAccountHint =>
      '可直接修改兩條鏈的完整派生路徑，EVM 網路共用 EVM 路徑。新增帳戶將按這些路徑產生地址並簽名。';

  @override
  String get evmDerivationPath => 'EVM 派生路徑';

  @override
  String get tronDerivationPath => 'TRON 派生路徑';

  @override
  String get legacyAddressMode => 'OmniVault 舊版地址模式（僅檢視）';

  @override
  String get legacyAddressWarning =>
      '重現將 0x04 前綴一起雜湊的舊演算法。產生相同地址不代表恢復了資金控制權。此類帳戶僅支援查看餘額，無法轉帳、請求收款或匯出該地址私鑰。';

  @override
  String get legacyAddressBadge => '舊版雜湊錯誤 · 僅檢視';

  @override
  String get legacyAddressCannotSign =>
      '此地址由舊版錯誤雜湊產生，派生金鑰控制的是另一個標準地址，無法用於此地址的轉帳或收款請求。';

  @override
  String get legacyStandardAddresses => '派生金鑰實際控制的標準地址';

  @override
  String get legacyCheckAddress => '待核對的舊地址（選填）';

  @override
  String get legacyCheck => '核對舊地址與路徑';

  @override
  String get legacyMatchStandard => '符合標準地址。使用符合的路徑並關閉舊版模式，可新增正常帳戶。';

  @override
  String get legacyMatchHash => '符合舊版錯誤雜湊地址，確認了地址產生錯誤，但不代表擁有該地址的控制權。';

  @override
  String get legacyMatchNone => '所填路徑及三個已知歷史分支均不符合，請核對原助記詞與 xPub 的真實路徑。';

  @override
  String get legacyMatchedPath => '符合的路徑';

  @override
  String get legacyUseMatchedPath => '使用符合的路徑';

  @override
  String get recoveryTitle => '地址恢復';

  @override
  String get recoveryIntro => '在本機按順序產生地址并符合目標，支援暫停和斷點續跑。';

  @override
  String get recoveryMnemonic => '助記詞';

  @override
  String get recoveryXpub => 'CHAIN_XPUB（選填，用於核驗）';

  @override
  String get recoveryPassphrase => 'BIP39 附加密語（選填）';

  @override
  String get recoveryTarget => '目標地址（TRON / EVM）';

  @override
  String get recoveryMode => '順序搜尋方式';

  @override
  String get recoveryAccountMode => '帳戶序號遞增';

  @override
  String get recoveryIndexMode => '地址索引遞增';

  @override
  String get recoveryAccountHint => '帳戶序號從起點依次遞增，輪流檢查常見派生分支；末級索引固定。';

  @override
  String get recoveryIndexHint => '基礎路徑固定，末級地址索引從起點依次遞增。';

  @override
  String get recoveryBasePath => '基礎派生路徑';

  @override
  String get recoveryFixedIndex => '固定末級索引';

  @override
  String get recoveryStart => '起始序號';

  @override
  String get recoveryEnd => '结束序號';

  @override
  String get recoveryCpu => '單核計算負載';

  @override
  String get recoveryResources => '單計算執行緒，計算與休息交替進行。記憶體異常增加時自動暫停；任務及進度加密儲存在本機。';

  @override
  String get recoveryStandardOnly => '只在標準地址符合時停止';

  @override
  String get recoveryStartTask => '開始新任務';

  @override
  String get recoveryResume => '繼續已儲存任務';

  @override
  String get recoveryPause => '暫停并儲存';

  @override
  String get recoveryNew => '清空表單';

  @override
  String get recoveryHistory => '本機任務記錄';

  @override
  String get recoveryReady => '等待開始';

  @override
  String get recoveryRunning => '順序搜尋中';

  @override
  String get recoveryPausing => '正在儲存暫停';

  @override
  String get recoveryPaused => '已暫停，可續跑';

  @override
  String get recoveryStandardMatch => '標準地址符合';

  @override
  String get recoveryLegacyMatch => '僅旧版錯誤雜湊符合';

  @override
  String get recoveryExhausted => '設定範圍已遍歷';

  @override
  String get recoveryError => '任務異常，已停止';

  @override
  String get recoveryChecked => '已核驗候选';

  @override
  String get recoveryNext => '下一順序號';

  @override
  String get recoveryCurrentPath => '最近核驗路徑';

  @override
  String get recoverySpeed => '候选 / 秒';

  @override
  String get recoveryStandardAddress => '派生金鑰的標準地址';

  @override
  String get recoveryLegacyAddress => '旧版算法地址';

  @override
  String get recoveryVerification => 'CHAIN_XPUB 核驗';

  @override
  String get recoveryXpubStandard => '設定的 xPub 在所選索引下符合標準目標地址。';

  @override
  String get recoveryXpubLegacy => '設定的 xPub 在所選索引下僅符合旧版錯誤雜湊。';

  @override
  String get recoveryXpubNone => '設定的 xPub 在目前核驗索引下未符合目標。';

  @override
  String get recoveryOriginMismatch => '助記詞在目前基礎分支下與 xPub 不一致；这不是已找回金鑰的證明。';

  @override
  String get recoveryWarning => '旧版錯誤雜湊符合只表示找到原派生金鑰，不代表恢復目標地址的資金控制權。持續搜尋不保證命中。';

  @override
  String get recoveryMatchHint => '標準地址符合後仍需核對链上權限。本工具不會自動轉帳。';

  @override
  String get recoveryShow => '顯示敏感資訊';

  @override
  String get recoveryHide => '隱藏敏感資訊';

  @override
  String get recoveryPrivateKey => '符合的派生私鑰';

  @override
  String get recoveryCopyKey => '複製派生私鑰';

  @override
  String get recoveryExport => '匯出符合结果與私鑰';

  @override
  String get recoveryExported => '符合结果已匯出';

  @override
  String get recoveryStorageError => '无法讀取或儲存加密任務，請檢查本机安全存储。';

  @override
  String get recoveryWorkerError => '搜尋已停止，已保留最近儲存的進度。';

  @override
  String get recoveryInvalidXpub => '請輸入有效的擴展公鑰 xPub，不能填寫 xPrv。';

  @override
  String get recoveryInvalidTarget => '目標地址無效，請檢查完整地址。';

  @override
  String get recoveryInvalidRange => '序號範圍或負載設定無效，索引範圍為 0–2147483647。';

  @override
  String get recoveryInvalidPath => '基礎派生路徑無效，請填寫如 m/44\'/60\'/0\'/0。';

  @override
  String get recoverySavedHint => '暫停後可選擇任務繼續；修改搜尋條件時請開始新任務，原任務和符合结果會保留。';

  @override
  String get omniAutoTitle => '健康檢查與自動補庫';

  @override
  String get omniAutoDescription =>
      '錢包執行時會依 OmniVault 策略產生地址。每批先驗證本機加密備份，再上傳公開地址。';

  @override
  String get omniAutoUpdateBackup => '更新備份';

  @override
  String omniAutoLastBackup(String time) {
    return '上次驗證備份 $time';
  }

  @override
  String get omniAutoReselectDirectory => '重新選擇備份目錄';

  @override
  String get omniAutoDirectoryUnavailable => '無法存取自動備份目錄。重新選擇目錄後即可繼續。';

  @override
  String get omniAutoSeedCreated => '已在本機自動產生平台助記詞。';

  @override
  String get omniAutoBackupVerified => '已寫入並驗證本機加密備份。';

  @override
  String get omniAutoBackupFallback => '目前使用錢包自帶的本機備份目錄。原目錄可寫入時會自動切回。';

  @override
  String get omniAutoSyncPending => '地址清單將於下一輪自動重試更新。';

  @override
  String get omniAutoKeychain =>
      '僅將自動備份的衍生加密金鑰保存在本機安全儲存中，不保存備份密碼。請保留密碼，以便在其他裝置還原備份。';

  @override
  String get omniAutoMonitoring => '僅健康監測';

  @override
  String get omniAutoEnabled => '自動補庫已啟用';

  @override
  String get omniAutoReady => '錢包可用';

  @override
  String get omniAutoUnsupported => '請升級 OmniVault 伺服器以啟用健康與補庫介面。';

  @override
  String get omniAutoFailed => '健康或補庫檢查失敗，請查看同步日誌與備份目錄。';

  @override
  String get omniAutoMonitoringOnly => '目前 OmniVault 伺服器僅支援健康監測。升級伺服器後才能自動補庫。';

  @override
  String get omniAutoPoliciesDisabled => '伺服器的 BSC 和 TRON 自動補庫策略均未啟用。';

  @override
  String get omniAutoHealthScope => '伺服器傳回的健康資料與目前平台不符。';

  @override
  String get omniAutoHealthInventory => '伺服器傳回的庫存資料無效。';

  @override
  String get omniAutoHealthCapability => '伺服器傳回的補庫能力或租約資訊無效。';

  @override
  String get omniAutoHealthPolicy => '伺服器傳回的鏈補庫策略無效。';

  @override
  String get omniAutoHealthHeartbeat => '伺服器傳回的健康回報回執無效。';

  @override
  String get omniAutoChainPolicyDisabled => '伺服器未啟用此鏈的自動補庫策略。';

  @override
  String get omniAutoChainNotRequired => '伺服器已關閉自動補庫，或目前平台無需此鏈。';

  @override
  String get omniAutoLeaseBusy => '另一台裝置正在處理此鏈的補庫任務。';

  @override
  String get omniAutoWalletNotReady => '伺服器判定錢包目前無法領取補庫任務。';

  @override
  String get omniAutoStockHealthy => '可用庫存達到補庫門檻。';

  @override
  String get omniAutoTargetReached => '庫存已達到補庫目標。';

  @override
  String get omniAutoLastCheck => '最近檢查';

  @override
  String get omniAutoDirectory => '自動備份目錄';

  @override
  String get omniAutoConfigure => '啟用自動補庫';

  @override
  String get omniAutoDisable => '關閉自動補庫';

  @override
  String get omniAutoCheck => '立即檢查';

  @override
  String get omniAutoAbandoned => '任務已終止';

  @override
  String fundsText(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'sweepAllSources': '全部歸集',
      'sweepCustomSources': '自訂範圍',
      'sweepOmniPlatforms': 'Omni 平台',
      'sweepImportTags': '匯入標籤',
      'sweepSourceSearch': '搜尋錢包或平台',
      'sweepPlatformPolicyNote': 'Omni 地址沿用平台已啟用的歸集策略。',
      'sweep_sources_required': '請至少勾選一個錢包、平台或匯入標籤。',
      'sweepsHome': '歸集',
      'newSweep': '新增歸集',
      'sweepHistory': '任務歷史',
      'sweepSchedules': '循環方案',
      'recurringSweep': '循環歸集',
      'sweepSchedulePreset': '循環預設',
      'sweep_weekly': '每週歸集',
      'sweep_monthly': '每月歸集',
      'sweep_threshold': '大額觸發',
      'recurringNote': '錢包開啟且解鎖時執行。',
      'thresholdNote': '解鎖期間每 5 分鐘檢查一次。每種幣的可用餘額合計超過各自門檻時，觸發該幣的歸集。',
      'sweepAssets': '選擇幣種（可複選）',
      'sweepThreshold': '餘額門檻',
      'sweepRunFeeCap': '每輪費用上限',
      'reviewSchedule': '確認循環方案',
      'sweepNextRun': '下次檢查',
      'recurringAuthorizationNote':
          '確認後，錢包解鎖期間會依此方案歸集所列幣種。來源固定為本次核對的地址，資金轉至下列收款地址。',
      'noSweepSchedules': '尚無循環歸集方案。',
      'noSweepHistory': '尚無歸集任務。',
      'sweep_assets_required': '請至少選擇一種支援的幣種。',
      'sweep_threshold_required': '請為每個已選幣種填寫大於零的門檻。',
      'recurring_paused': '循環歸集已暫停',
      'recurring_unavailable': '循環歸集需要啟用錢包防護。',
      'monitorSection': '餘額監測',
      'filters': '篩選',
      'filtersActive': '已篩選',
      'automationSection': '自動歸集',
      'oneTimeSweep': '單次歸集',
      'sweepScope': '歸集範圍',
      'allWalletAddresses': '全部錢包地址（含匯入）',
      'selectedWalletAddresses': '已選錢包地址',
      'sweepPreset': '歸集預設',
      'allAssets': '全部支援資產',
      'tokensOnly': '僅歸集代幣',
      'feeCapPerTransfer': '每筆資產歸集的費用上限',
      'oneTimeNote':
          '填寫要歸集的網路對應的收款地址，留空則跳過該網路。全部錢包地址包括本機建立和匯入的地址。預覽會查詢主幣和已知代幣的鏈上餘額，並顯示需要的補費。確認後才會發起交易。',
      'gasWallet': '內部 Gas 錢包',
      'generateGasWallet': '產生 Gas 錢包',
      'replaceGasWallet': '更換 Gas 錢包',
      'generateGasWalletNote': '備份私鑰後確認，即可將這個地址設為該網路的內部 Gas 錢包。',
      'replaceGasWalletNote': '備份私鑰後確認，即可更換該網路的內部 Gas 錢包。新錢包沿用現有補費上限。',
      'saveGasWallet': '儲存並設為 Gas 錢包',
      'gasWalletOff': '未啟用補費',
      'gasWalletNote': '選用同一網路上可在本機簽署的錢包，為代幣歸集補費。單次歸集會跳過這個來源地址。',
      'noGasWalletCandidates': '可以產生或匯入此網路上可在本機簽署的錢包，用於補費。',
      'gasTopUpCap': '每個來源地址的補費上限',
      'invalid_gas_limits': '補費上限必須大於零，每日上限不能低於補費上限。',
      'gas_wallet_changed': '內部 Gas 錢包設定已變更。可還原原設定後繼續任務，或重新產生預覽。',
      'sweep_target_required': '請至少為一個網路填寫收款地址。',
      'no_sweep_wallets': '指定範圍內沒有屬於所選網路的錢包地址。',
      'sweep_fee_wallet': '該地址用於補費或提供鏈上資源。',
      'sweep_native_retained': '有代幣未能歸集，已保留主幣用於後續補費和重試。',
      'sweepAddressCount': '預計轉出的地址數',
      'oneTimeGasWallet': '單次歸集 Gas 錢包',
      'sweep_managed_source': '該地址由 Omni 平台管理，請使用平台歸集。',
      'title': '資金監管',
      'funds': '資金',
      'policies': '歸集策略',
      'tasks': '歸集任務',
      'resources': '手續費與資源',
      'refresh': '重新整理來源',
      'scan': '查詢餘額',
      'selectPage': '選擇本頁',
      'selectAll': '選擇全部篩選結果',
      'clear': '清除選取',
      'classify': '設定歸屬與預留',
      'preview': '預覽歸集',
      'project': '專案',
      'platform': '平台',
      'purpose': '地址用途',
      'chain': '鏈',
      'asset': '幣種',
      'all': '全部',
      'search': '搜尋地址、名稱、歸屬',
      'unknown': '尚未查詢',
      'stale': '資料過期或查詢失敗',
      'signable': '可本機簽名',
      'watchOnly': '僅監測',
      'conflict': '歸屬衝突',
      'empty': '暫無記錄',
      'save': '儲存',
      'cancel': '取消',
      'close': '關閉',
      'add': '新增',
      'edit': '編輯',
      'enabled': '啟用',
      'disabled': '未啟用',
      'name': '名稱',
      'priority': '優先順序（越大越優先）',
      'recipient': '歸集地址',
      'minimum': '最低歸集數量',
      'retain': '保留數量',
      'maximum': '單筆上限（0 為不限制）',
      'feeCap': '本次操作費用上限（主幣）',
      'topUpCap': '單地址補費上限（主幣）',
      'dailyCap': '每日補費和租賃支出上限（主幣）',
      'delegationCap': '單次委託質押份額上限（TRX）',
      'feeAccount': '手續費錢包',
      'resourceAccount': '自有資源錢包',
      'provider': '租賃服務商',
      'resourceOrder': '資源取得順序',
      'any': '不限',
      'frozen': '凍結，禁止轉出',
      'reserved': '預留數量',
      'updateReserve': '更新選取幣種的預留數量',
      'newProject': '新增本機專案',
      'monitor': '啟用應用內週期掃描',
      'interval': '檢查間隔（秒，至少 30）',
      'monitorNote': '退出應用程式後停止監測；餘額變化不代表完整入帳流水。',
      'release': '人工放行本批次的訂單及異常地址',
      'releaseReason': '放行原因',
      'confirm': '確認並執行',
      'skipped': '略過原因',
      'amount': '數量',
      'fee': '預計費用上限',
      'continue': '繼續剩餘任務',
      'pause': '暫停後續操作',
      'cancelTask': '取消未執行操作',
      'hash': '交易雜湊',
      'providerConfig': 'HTTP/JSON 介面設定',
      'apiKey': 'API Key（留空保留原值）',
      'providerNote': '設定報價、下單、查詢介面及欄位對應。金鑰僅存於本機安全儲存；特殊簽章需專用適配。',
      'resourceNote': '自有資源錢包需預先完成 Stake 2.0 質押。歸集後的資源回收會作為獨立步驟記錄。',
      'previewNote': '確認範圍包含補費、資源取得、歸集和自有資源回收；超出核准額度時暫停。',
      'noSteps': '沒有可執行的歸集項目，請查看略過原因。',
      'saved': '已儲存',
      'error': '操作失敗，請檢查設定或節點後重試。',
      'purpose_unclassified': '未分類',
      'purpose_wallet': '一般錢包',
      'purpose_userDeposit': '長期使用者收款',
      'purpose_orderDeposit': '訂單收款',
      'purpose_treasury': '歸集主錢包',
      'purpose_fee': '手續費錢包',
      'purpose_resource': '資源錢包',
      'state_preview': '待確認',
      'state_approved': '已確認',
      'state_ready': '待執行',
      'state_running': '執行中',
      'state_waiting': '等待鏈上或資源確認',
      'state_paused': '已暫停',
      'state_signed': '已簽章',
      'state_pending': '待鏈上確認',
      'state_uncertain': '結果待核實',
      'state_confirmed': '已確認成功',
      'state_completed': '已完成',
      'state_failed': '失敗',
      'state_cancelled': '已取消',
      'kind_transfer': '歸集轉帳',
      'kind_topup': '補手續費',
      'kind_delegate': '委託資源',
      'kind_reclaim': '回收自有資源',
      'kind_rentOrder': '建立租賃訂單',
      'kind_rentalPayment': '支付租賃訂單',
      'kind_rentWait': '等待資源到帳',
      'unclassified': '請先設定專案、平台和用途',
      'binding_conflict': '請先確認地址歸屬',
      'policy_conflict': '多條相同優先順序策略符合',
      'no_policy': '沒有啟用的符合策略',
      'cannot_sign': '本機沒有可用簽章金鑰',
      'key_mismatch': '金鑰與地址不相符',
      'release_required': '需要人工放行並填寫原因',
      'below_minimum': '可用金額低於歸集門檻',
      'source_busy': '地址有待處理交易或歸集任務',
      'invalid_sponsor': '手續費或資源錢包無法使用',
      'sponsor_insufficient': '手續費錢包餘額不足',
      'resource_insufficient': '可用資源不足',
      'resource_unavailable': '無法取得資源參數',
      'fee_wallet_required': '需要設定手續費錢包',
      'fee_cap': '超過費用上限',
      'topup_cap': '超過補費上限',
      'daily_cap': '超過每日支出上限',
      'fee_changed': '費用超過預覽核准上限',
      'balance_changed': '餘額或預留金額已變更',
      'binding_changed': '歸屬、凍結或來源狀態已變更',
      'policy_changed': '策略已變更，請重新預覽',
      'preview_expired': '預覽已過期，請重新產生',
      'provider_unconfigured': '尚未設定租賃介面',
      'provider_unavailable': '租賃介面無法使用，結果需核實',
      'provider_response': '租賃介面回應無效',
      'provider_quote': '報價或付款地址驗證失敗',
      'provider_order_uncertain': '訂單結果不確定，請核實原訂單',
      'provider_order_changed': '訂單金額或付款地址已變更',
      'quote_expired': '租賃報價已過期',
      'resource_not_received': '鏈上資源尚未到帳',
      'delegation_changed': '資源委託記錄已變更',
      'receipt_mismatch': '鏈上轉移結果與計畫不符，需人工核實',
      'self_transfer': '歸集地址與來源相同',
      'project_required': '請填寫專案名稱',
      'invalid_policy': '請檢查策略金額與設定',
      'invalid_provider': '請檢查介面設定與欄位對應',
      'daily_cap_required': '請設定每日支出上限',
      'activation_required': '需要先啟用 TRON 地址',
      'invalid_interval': '檢查間隔應為 30 至 86400 秒',
      'query_failed': '餘額或手續費查詢失敗',
      'operation_failed': '操作失敗，請核對節點與任務',
      'source_missing': '來源帳戶已不存在',
      'busy': '另一項操作正在進行',
      'batch_state': '目前任務狀態不允許執行',
      'journal_corrupt': '任務記錄不完整，請保留資料並檢查',
      'key_header_only': 'API Key 僅能設定於認證標頭',
      'provider_template': '介面範本包含不支援的參數',
      'invalid_resource': '資源類型或份額無效',
      'unsupported_chain': '第一期僅支援 BSC 和 TRON',
      'estimatedFee': '預計消耗',
      'actualFee': '實際手續費',
      'totalFee': '費用上限合計',
      'tronBudgetNote': 'TRON 能量預算包含資源與可能燃燒的 TRX。費用上限按資源失效時的最壞情況計算。',
      'singleTransfer': '單筆轉帳',
      'rebroadcast': '重播原交易',
      'order_own_rental_burn': '自有資源 → 租賃 → TRX 補費',
      'order_rental_own_burn': '租賃 → 自有資源 → TRX 補費',
      'order_own_burn': '自有資源 → TRX 補費',
      'order_rental_burn': '租賃 → TRX 補費',
      'order_own_rental': '自有資源 → 租賃',
      'order_own': '使用自有資源',
      'order_rental': '使用租賃資源',
      'order_burn': '使用 TRX 補費',
      'order_': '不補充資源',
      'rentalOrderId': '服務商訂單號',
      'rentalRequestId': '租賃請求編號',
      'resolveRental': '核實租賃訂單',
      'knownOrder': '填寫已核實的訂單號',
      'verifiedFailure': '已核實此訂單失敗',
      'resolveRentalNote': '填寫服務商核實結果及原因。這僅更新任務記錄；繼續任務時再查詢原訂單或停止後續步驟。',
      'manual_reason_required': '請填寫人工核實原因',
      'manual_failed': '經人工核實，此訂單失敗',
      'omni_source_required': '僅可歸集已驗證的 Omni 原生地址庫地址',
      'autoEnable': '啟用自動歸集',
      'autoDisable': '停用自動歸集',
      'autoEnabled': '自動歸集',
      'autoAmountCap': '每日歸集額度',
      'autoFees': '系統 GAS 帳戶',
      'autoPause': '暫停自動歸集',
      'autoResume': '恢復自動歸集',
      'autoForeground': '未授予 macOS 背景權限時，需保持錢包開啟並解鎖',
      'autoScopeHint': '使用指定 Omni 平台、使用者入帳用途、金額上限和系統 GAS 帳戶的已啟用策略。試算只查詢餘額和費用。',
      'automatic_rule_invalid': '請檢查範圍、金額上限、系統 GAS 帳戶和租賃對帳設定。',
      'automatic_paused': '自動歸集已暫停',
      'background_scope': '背景授權或來源無法使用',
      'background_dedicated_sponsor': '請用獨立私鑰匯入該鏈的專用手續費或資源帳戶',
      'background_owned': '此任務由背景服務執行',
      'background_paused': '背景執行已暫停',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniS3Center => '備份中心';

  @override
  String get omniS3Destination => 'S3 備份位置';

  @override
  String get omniS3SetupHelp =>
      '請使用現有儲存貯體。本機部署可填寫迴路 IP 和 S3 連接埠，其他主機須使用 HTTPS。';

  @override
  String get omniS3Endpoint => 'S3 服務位址';

  @override
  String get omniS3Bucket => '儲存貯體';

  @override
  String get omniS3Prefix => '物件前綴';

  @override
  String get omniS3Region => '簽章區域';

  @override
  String get omniS3AccessKey => '存取金鑰 ID';

  @override
  String get omniS3SecretKey => '存取金鑰 Secret';

  @override
  String get omniS3RecoveryKey => '備份復原金鑰';

  @override
  String get omniS3SaveKey => '請將復原金鑰儲存在此裝置之外，復原 S3 備份時需要使用。';

  @override
  String get omniS3KeySaved => '我已儲存復原金鑰';

  @override
  String get omniS3Connect => '驗證並儲存連線';

  @override
  String get omniS3CreateKey => '建立復原金鑰並啟用備份';

  @override
  String get omniS3RestoreOnly => '僅連線以復原備份';

  @override
  String get omniS3Configure => '修改 S3 連線';

  @override
  String get omniS3Connected => 'S3 連線已驗證';

  @override
  String get omniS3Local => '本機 S3 · 位於此裝置';

  @override
  String get omniS3Remote => '透過 HTTPS 連線的 S3';

  @override
  String get omniS3Automatic => '連接 S3 後，自動補庫會先驗證本機備份檔案和 S3 副本，再上傳公開地址。';

  @override
  String get omniS3Verified => 'S3 備份已回讀驗證';

  @override
  String get omniS3Pending => 'S3 備份待驗證';

  @override
  String get omniS3Restore => '從 S3 復原平台';

  @override
  String get omniS3Platform => '平台';

  @override
  String get omniS3NoPlatforms => '連線 OmniVault 後即可選擇平台。';

  @override
  String get omniS3ExistingWallet => '此平台已有本機錢包。請選擇尚未初始化的平台進行復原。';

  @override
  String get omniS3FindVersions => '尋找備份版本';

  @override
  String get omniS3NoVersions => '此平台暫無已完成的備份。';

  @override
  String get omniS3Restored => '平台已復原。查看復原的批次後，可重新啟用自動補庫。';

  @override
  String get omniS3SettingsError => '請檢查 S3 設定。本機 HTTP 須使用迴路 IP，其他主機須使用 HTTPS。';

  @override
  String get omniS3AccessError => 'S3 拒絕存取。請檢查存取金鑰和儲存貯體權限。';

  @override
  String get omniS3Unavailable => 'S3 未成功回應。請檢查服務位址後重試。';

  @override
  String get omniS3Invalid => 'S3 備份驗證失敗。請檢查備份，或嘗試較早的版本。';

  @override
  String get omniS3RecoveryError => '無法使用此復原金鑰驗證該平台的備份。復原要求本機平台尚未初始化。';

  @override
  String get omniS3Timeout => '等待 S3 回應逾時，備份仍待驗證。';

  @override
  String get omniS3Started => '開始驗證 S3 快照';

  @override
  String get omniS3CiphertextVerified => 'S3 密文已讀回驗證，正在確認完成標記。';

  @override
  String get omniAutoSetLocalBackup => '設定本機備份';

  @override
  String get omniAutoLocalBackupRequired => '請先設定備份密碼並選擇可寫入的本機備份目錄，再啟用自動補庫。';

  @override
  String get omniAutoPausedForLocalBackup => '自動補庫已暫停，待設定本機備份';

  @override
  String get omniConnectionHistoryAccess => '舊備份目錄暫時無法讀取，錢包會自動重試。';

  @override
  String get omniConnectionUseKey => '使用已有復原金鑰';

  @override
  String get omniConnectionManagement => '備份與自動管理';

  @override
  String get omniConnectionScopeHint => '適用於此連線下現有和以後新增的所有平台。';

  @override
  String get omniConnectionSaveEnable => '儲存並啟用自動管理';

  @override
  String get omniConnectionSave => '儲存備份設定';

  @override
  String get omniConnectionPause => '暫停自動管理';

  @override
  String get omniConnectionDefaultFolder => '使用預設目錄';

  @override
  String get omniConnectionLocalFolder => '本機加密備份';

  @override
  String get omniConnectionS3Optional => '新增 S3 備份（選用）';

  @override
  String get omniConnectionLocalPassword => '設定一次備份密碼，換機時用它還原本機檔案。';

  @override
  String get omniConnectionUsesS3Key => '本機檔案也可以用已儲存的 S3 復原金鑰還原。';

  @override
  String get omniConnectionVerified => '已備份';

  @override
  String get omniConnectionPending => '待備份';

  @override
  String get omniConnectionHistory => '歷史備份補傳';

  @override
  String get omniConnectionHistoryFolder => '加入舊備份目錄';

  @override
  String get omniConnectionHistoryPassword => '請使用舊檔案原本的備份密碼解鎖。';

  @override
  String get omniConnectionHistoryConflict => '找到多份不同的歷史，請選擇要還原的備份。';

  @override
  String get omniConnectionUnlock => '解鎖已有 S3 備份';

  @override
  String get omniConnectionNeedsKey => '請在連線設定中輸入已有 S3 備份的復原金鑰。';

  @override
  String get omniConnectionReadOnly => '此 S3 連線僅用於還原，請先啟用 S3 備份。';

  @override
  String get omniConnectionMissingSeed => '本機缺少對應助記詞';

  @override
  String get omniConnectionRestored => '已還原並驗證平台錢包歷史';

  @override
  String get omniConnectionManaged => '自動管理已啟用';

  @override
  String get omniConnectionManualRecovery => '還原指定備份';

  @override
  String get omniConnectionArchiveDone => '已檢查舊備份目錄';

  @override
  String get omniConnectionRecoveryReady => '已驗證備份復原金鑰';

  @override
  String get omniConnectionS3Backfill => '接通 S3 後自動補傳已有的錢包歷史。';

  @override
  String get omniConnectionBackupSource => '舊備份檔案';

  @override
  String get omniConnectionActiveHint => '每批地址先驗證加密備份，再向 OmniVault 上傳公開地址。';

  @override
  String get omniDeviceBusiness => '平台業務';

  @override
  String get omniDevicePlatformInfo => '平台資訊';

  @override
  String get omniDeviceDeposits => '入帳記錄';

  @override
  String get omniDeviceCallbacks => '回呼日誌';

  @override
  String get omniDeviceRetry => '重試回呼';

  @override
  String get omniDeviceResume => '繼續上次請求';

  @override
  String get omniDeviceResumeHint =>
      '錢包會沿用原請求編號。如果 OmniVault 已經處理過這次推送，就會傳回原結果。';

  @override
  String get omniDeviceRetryHint => 'OmniVault 將向這個平台再次推送這筆入帳通知。';

  @override
  String get omniDeviceNoGrants =>
      '在 OmniVault「系統設定 → 外部設備」為這台錢包開通所需的平台業務權限。開通後會自動顯示在這裡。';

  @override
  String get omniDeviceDepositMissing => 'OmniVault 在所選平台中找不到這筆入帳。';

  @override
  String get omniDeviceCallbackConflict => 'OmniVault 提示請求編號已用於其他操作，請核對上游存取日誌。';

  @override
  String get omniDeviceUncertain => '推送結果待確認。可先核對回呼日誌，再沿用原請求編號繼續。';

  @override
  String get omniDeviceAwaitingPreparation =>
      '錢包已就緒，等待 OmniVault 發起備庫。日常自動補庫策略已關閉。';

  @override
  String get omniDeviceTxHash => '交易雜湊';

  @override
  String get omniDeviceFilters => '更多篩選';

  @override
  String get omniDeviceSearch => '查詢';

  @override
  String get omniDeviceAddressMode => '地址模式';

  @override
  String get omniDeviceNoRecords => '沒有符合條件的記錄';

  @override
  String get omniDeviceConfirmations => '確認數';

  @override
  String get omniDeviceCallback => '回呼';

  @override
  String omniDeviceStatus(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'enabled': '已啟用',
      'disabled': '已停用',
      'paused': '業務已暫停',
      'all': '全部狀態',
      'detected': '已偵測',
      'confirming': '確認中',
      'success': '成功',
      'failed': '失敗',
      'delivered': '回呼已送達',
      'pending': '等待中',
      'no_url': '未設定回呼地址',
      'suppressed': '已停止推送',
      'address_pool': '地址庫',
      'legacy_hd': '系統舊錢包',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniPoolCheckPending => '檢查待續傳批次';

  @override
  String omniPoolUploadCheckResult(int confirmed, int ready, int needsBackup) {
    return '已確認入庫 $confirmed 批 · 可續傳 $ready 批 · 待備份 $needsBackup 批';
  }

  @override
  String omniPoolNextIndex(int index) {
    return '下一個衍生索引：$index';
  }

  @override
  String omniPoolIndexRange(int start, int end) {
    return '衍生索引範圍：$start–$end';
  }
}
