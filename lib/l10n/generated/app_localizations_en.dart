// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get securityVerify => 'Verify';

  @override
  String get walletAddressChecked => 'Balance checked';

  @override
  String get walletRevealPrivateKey => 'View private key';

  @override
  String get walletSecretHidden => 'Secret hidden';

  @override
  String get walletShowSecret => 'Show';

  @override
  String get walletHideSecret => 'Hide';

  @override
  String get walletCopyPrivateKey => 'Copy private key';

  @override
  String get walletPrivateKeyCopied => 'Private key copied';

  @override
  String get walletSecretCopyFailed => 'Could not copy. Try again.';

  @override
  String get activityStatus => 'Status';

  @override
  String get securityLegacyCopies =>
      'Some historical keychain items still exist. Unlocking the wallet will retry cleanup.';

  @override
  String get securityPassword => 'Wallet password';

  @override
  String get securityCreatePassword => 'Set wallet password';

  @override
  String get securityConfirmPassword => 'Repeat password';

  @override
  String get securityLocked => 'Wallet locked';

  @override
  String get securityUnlock => 'Unlock';

  @override
  String get securityUnlockHint =>
      'Enter your wallet password to access your accounts.';

  @override
  String get securitySetupHint =>
      'Use 12–256 characters. Keep your recovery phrases, keys and Omni backup credentials offline so you can restore access if you forget this password.';

  @override
  String get securityWrongPassword => 'Incorrect wallet password.';

  @override
  String get securityPasswordLength =>
      'Use 12–256 characters for your wallet password.';

  @override
  String get securityPasswordMismatch => 'The passwords do not match.';

  @override
  String get securityInvalidCode => 'The verification code is invalid.';

  @override
  String get securityUsedCode => 'Wait for a fresh code in your authenticator.';

  @override
  String get securityRetry => 'Too many attempts. Wait a moment and try again.';

  @override
  String get securityStorageError =>
      'Wallet protection could not be saved or read. Check secure storage and try again.';

  @override
  String get securityCode => 'Authenticator code';

  @override
  String get securityNewCode => 'Code from the new authenticator';

  @override
  String get securityScanFactor =>
      'Scan with Google Authenticator or enter the setup key, then verify with its six-digit code.';

  @override
  String get securityBindFactor => 'Set up an authenticator';

  @override
  String get securityReplaceFactor => 'Replace authenticator';

  @override
  String get securityRecoveryCodes => 'Recovery codes';

  @override
  String get securitySaveCodes =>
      'Keep these recovery codes offline. You can use a code with your wallet password to replace a lost authenticator.';

  @override
  String get securityCodesSaved => 'Codes saved';

  @override
  String get securityConfirmSensitive => 'Verify sensitive operation';

  @override
  String get securityConfirmTransfer => 'Authorize transfer';

  @override
  String get securityChangePassword => 'Change wallet password';

  @override
  String get securityAutoLock => 'Auto-lock';

  @override
  String get securityAutoLockHint =>
      'After the selected period of inactivity, enter your wallet password to unlock.';

  @override
  String securityAutoLockMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get securityAutoLockOff => 'Off';

  @override
  String get securityNewPassword => 'New wallet password';

  @override
  String get securityFactorEnabled => 'Authenticator is enabled';

  @override
  String get securityFactorHint =>
      'Required for key export and batch collection';

  @override
  String get securityRecoverFactor => 'Recover access to authenticator';

  @override
  String get securityRecoveryCode => 'Recovery code';

  @override
  String get securityShowPassword => 'Show password';

  @override
  String get securityHidePassword => 'Hide password';

  @override
  String get omniLockSettings => 'Omni on the lock screen';

  @override
  String get omniLockShowStatus => 'Show Omni status while locked';

  @override
  String get omniLockShowHint =>
      'Shows only the status of each job type. The pause controls are always available.';

  @override
  String get omniLockStatusShown => 'Status shown';

  @override
  String get omniLockStatusHidden => 'Status hidden';

  @override
  String get omniLockControls => 'Omni status';

  @override
  String get omniGuideRefillNext =>
      'Select a platform in Omni, then choose Background refill.';

  @override
  String get omniGuideSweepNext =>
      'Choose an enabled rule and click its desktop icon.';

  @override
  String get omniGuideHidden =>
      'To set up background work, unlock the wallet and choose the platform or collection rule.';

  @override
  String get omniGuideApproval => 'Needs macOS permission';

  @override
  String get omniGuideAllowInSettings =>
      'Allow Asterkeel Wallet in Login Items & Extensions.';

  @override
  String get omniGuideOpenSettings => 'System Settings';

  @override
  String get omniGuideUnlockSetup => 'Unlock to set up';

  @override
  String get omniGuideUnlockResume => 'Unlock to resume';

  @override
  String get omniGuideResume => 'Paused. Verify your identity to resume.';

  @override
  String get omniGuideSettingsFailed => 'Could not open System Settings.';

  @override
  String get omniActivityConnection => 'Connection';

  @override
  String get omniActivityCurrentTask => 'Current task';

  @override
  String get omniActivityNoConnectionRecord => 'No connection check recorded';

  @override
  String get omniActivityNoConnections => 'No connection configured';

  @override
  String get omniActivityNotChecked => 'Waiting for the first check';

  @override
  String omniActivityConnected(int connected, int total) {
    return '$connected/$total passed the connection check';
  }

  @override
  String omniActivityLastChecked(String time) {
    return 'Last checked at $time';
  }

  @override
  String omniActivityStarted(String time) {
    return 'Started at $time';
  }

  @override
  String get omniActivityIdle => 'No job running';

  @override
  String get omniActivityUnknown => 'No live task status';

  @override
  String get omniActivityCheckingInventory => 'Checking inventory';

  @override
  String get omniActivitySyncingAddresses => 'Syncing addresses';

  @override
  String get omniActivityRefilling => 'Refilling addresses';

  @override
  String get omniActivityReconciling => 'Reconciling collection records';

  @override
  String get omniActivityCheckingCollection => 'Checking collection rules';

  @override
  String get omniActivityCollecting => 'Executing collection steps';

  @override
  String get omniLockPauseAction => 'Pause';

  @override
  String get omniLockRefill => 'Sync and refill';

  @override
  String get omniLockSweep => 'Automatic collection';

  @override
  String get omniLockOff => 'Off';

  @override
  String get omniLockOnline => 'Ready';

  @override
  String get omniLockWaiting => 'Background service is not responding yet';

  @override
  String get omniLockPaused => 'Paused';

  @override
  String get omniLockUnknown => 'Status unavailable';

  @override
  String get omniLockPauseRefill => 'Pause sync and refill';

  @override
  String get omniLockPauseSweep => 'Pause automatic collection';

  @override
  String get omniLockPauseHint =>
      'Pauses new work. Submitted orders and transfers can still be checked. Unlock to resume in Settings.';

  @override
  String omniLockPauseDone(String job) {
    return 'Paused $job.';
  }

  @override
  String get omniLockPauseFailed => 'Could not pause the job. Try again.';

  @override
  String get omniLockResume => 'Resume all paused Omni jobs';

  @override
  String get omniLockNoPauses => 'No Omni jobs are paused.';

  @override
  String get securityLock => 'Lock wallet';

  @override
  String get activityTitle => 'Activity';

  @override
  String get walletAccountsTitle => 'Accounts';

  @override
  String get walletReceive => 'Receive funds';

  @override
  String get omniCollect => 'Collect funds';

  @override
  String get omniRemoveEnvironment => 'Delete environment';

  @override
  String get omniRemovePlatform => 'Delete platform';

  @override
  String get omniRemoveLocalOnly =>
      'Delete this scope and its local address pool from this wallet. On-chain funds and Omni server records remain.';

  @override
  String omniRemovePlatformCount(int count) {
    return 'Platforms affected: $count';
  }

  @override
  String omniRemoveAssetCount(int addresses, int seeds) {
    return 'This wallet generated $addresses addresses from $seeds recovery phrases.';
  }

  @override
  String get omniRemoveKeepAssets => 'Keep assets with an encrypted backup';

  @override
  String get omniRemoveKeepAssetsHint =>
      'Save a restorable .akpool file for each platform with recovery phrases.';

  @override
  String get omniRemoveNoBackupWarning =>
      'Without a usable backup, deleting the local recovery phrases can make funds at these addresses inaccessible.';

  @override
  String get omniRemoveConfirm => 'Confirm deletion';

  @override
  String get omniRemoveWithBackup => 'Back up and delete';

  @override
  String get omniRemoveWithoutBackup => 'Delete without a backup';

  @override
  String get omniRemoveBackupDestination =>
      'Choose where to save encrypted backups';

  @override
  String get omniRemoveComplete => 'Deleted from this wallet.';

  @override
  String omniRemoveBackupComplete(String path) {
    return 'Deleted from this wallet. Verified backups are in $path';
  }

  @override
  String get omniRemoveChanged =>
      'The address pool or platform scope changed. Review the deletion again.';

  @override
  String get omniRemoveJobs =>
      'Revoke background refill or collection authorization for this scope before deleting.';

  @override
  String get omniRemoveBusy =>
      'These addresses have pending transfers or collection jobs. Delete after those jobs finish.';

  @override
  String get omniRemoveRecoverPlatform => 'Recover a deleted platform';

  @override
  String get omniRemoveRecoverHint =>
      'If you have a .akpool backup for this platform, restore its recovery phrases and addresses before adding the platform again.';

  @override
  String get omniRemoveReaddPlatform => 'Only add platform';

  @override
  String get backgroundPresence => 'Stay online while locked';

  @override
  String get backgroundPresenceHint =>
      'Allow this device to send online heartbeats to this platform while the wallet is locked or closed. Refill and collection require separate authorization.';

  @override
  String get backgroundPresenceSent => 'Heartbeat delivered';

  @override
  String get omniLockPresence => 'Keep connected';

  @override
  String get omniLockPausePresence => 'Pause connection heartbeats';

  @override
  String get omniGuidePresenceNext =>
      'Open the Omni platform details and choose Stay online while locked.';

  @override
  String omniActivityLastHeartbeat(String time) {
    return 'Last heartbeat at $time';
  }

  @override
  String get backgroundRefill => 'Background refill';

  @override
  String get backgroundSweep => 'Background collection';

  @override
  String get backgroundRefillHint =>
      'Allow this device to derive and back up addresses for this platform using its existing Omni wallet while the interface is locked or closed.';

  @override
  String get backgroundSweepHint =>
      'Allow this Mac to execute the approved collection rule while the interface is locked or closed. Only explicitly selected dedicated fee and resource keys may be used.';

  @override
  String get backgroundEnabled => 'Background service is enabled';

  @override
  String get backgroundApproval =>
      'Allow the background item in macOS System Settings.';

  @override
  String get backgroundOff => 'Background item is off';

  @override
  String get backgroundUnavailable => 'Requires macOS 13 or later';

  @override
  String get backgroundMissing =>
      'The bundled background item is missing. Reinstall the wallet.';

  @override
  String get backgroundInstallFailed =>
      'The background service could not start. Please retry.';

  @override
  String get backgroundInstallRetry => 'Retry starting service';

  @override
  String get backgroundSettings => 'Open Login Items setting';

  @override
  String get backgroundRevoke => 'Revoke background grant';

  @override
  String get backgroundAuthorize => 'Authorize background job';

  @override
  String get appName => 'Asterkeel Wallet';

  @override
  String get manageWalletsTitle => 'Wallets';

  @override
  String get manageUpdateFailed => 'Update failed';

  @override
  String get manageWalletChanged =>
      'The wallet book changed. Review the deletion list again.';

  @override
  String get manageAdd => 'Create or import';

  @override
  String get managePlatform => 'Platform';

  @override
  String get manageAllChains => 'All networks';

  @override
  String get manageAllPlatforms => 'All platforms';

  @override
  String get manageNoPlatform => 'No platform';

  @override
  String get manageType => 'Type';

  @override
  String get manageAllTypes => 'All types';

  @override
  String get manageSort => 'Sort';

  @override
  String get manageValueSort => 'Value descending';

  @override
  String get manageNameSort => 'Name A–Z';

  @override
  String get manageNewestSort => 'Newest first';

  @override
  String get manageMnemonicCategory => 'Recovery phrase wallets';

  @override
  String get managePrivateKeyCategory => 'Standalone private keys';

  @override
  String get manageRevealPhrase => 'View recovery phrase';

  @override
  String get manageGenerateAddress => 'Generate address';

  @override
  String get manageFilters => 'Filter and sort';

  @override
  String get manageFiltersActive => 'Filtered';

  @override
  String get manageBatchSelect => 'Select wallets';

  @override
  String get manageSelectionDone => 'Done selecting';

  @override
  String manageAddressMatches(int count) {
    return '$count addresses';
  }

  @override
  String manageMatches(int count) {
    return '$count wallets';
  }

  @override
  String get manageQueryBalances => 'Query all balances';

  @override
  String manageSummaryValued(int valued, int total) {
    return '$valued of $total valued';
  }

  @override
  String get manageChainValueScope =>
      'Values are scoped to the selected network.';

  @override
  String get manageSelectPage => 'Select page';

  @override
  String get manageSelectAll => 'Select all matches';

  @override
  String manageSelected(int count) {
    return '$count selected';
  }

  @override
  String get manageClear => 'Clear';

  @override
  String get manageDelete => 'Delete';

  @override
  String get manageCurrent => 'Current';

  @override
  String manageAccounts(int count) {
    return '$count accounts';
  }

  @override
  String get manageNotQueried => 'Not queried';

  @override
  String get manageConfirmDelete => 'Confirm deletion';

  @override
  String get manageCancel => 'Cancel';

  @override
  String manageDeleteCounts(int wallets, int accounts) {
    return 'Delete $wallets wallets and $accounts accounts';
  }

  @override
  String get manageDeleteExplanation =>
      'This removes the selected records and signing keys from the current wallet book, including aliases and cached balances. To restore access, import your recovery phrase or private key again. Existing migration recovery sources are retained.';

  @override
  String get manageDeleteActive =>
      'The current account is included. A remaining account will be selected, or the welcome page will open when the wallet book is empty.';

  @override
  String get manageDeleteWallet => 'Delete wallet';

  @override
  String get manageDeleteAccount => 'Delete account';

  @override
  String get manageUseAccount => 'Use this account';

  @override
  String get msgSyncing => 'Syncing…';

  @override
  String get msgRefreshAssets => 'Refresh assets';

  @override
  String get msgManageNetworks => 'Manage networks';

  @override
  String get msgStablecoins => 'Stablecoins';

  @override
  String get msgOtherCoins => 'Other coins';

  @override
  String get msgAddTokens => 'Add tokens';

  @override
  String get msgSearchAssetsOrNetworks => 'Search assets or networks';

  @override
  String get msgNativeCoinsPayNetworkFeesUnsyncedBalancesAppear =>
      'Native coins pay network fees. Unsynced balances appear as —.';

  @override
  String get msgTokensAreIdentifiedByNetworkAndContractMatching =>
      'Tokens are identified by network and contract. Matching tickers are not automatically combined.';

  @override
  String get msgNoMatchingAssets => 'No matching assets.';

  @override
  String msgAssetDetails(String p0) {
    return '$p0 asset details';
  }

  @override
  String get msgSend => 'Send';

  @override
  String get msgReceive => 'Receive';

  @override
  String get msgUseThisNetwork => 'Use this network';

  @override
  String get msgRefreshBalance => 'Refresh balance';

  @override
  String get msgNetwork => 'Network';

  @override
  String get msgWalletAddress => 'Wallet address';

  @override
  String get msgRpcUrl => 'RPC URL';

  @override
  String get msgBlockExplorer => 'Block explorer';

  @override
  String get msgExplorerLinkCopied => 'Explorer link copied';

  @override
  String get msgCopyExplorerLink => 'Copy explorer link';

  @override
  String get msgSystemDefault => 'System default';

  @override
  String get languageSimplifiedChinese => '简体中文';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get msgLanguage => 'Language';

  @override
  String get msgPreferencesCouldNotBeSavedPreviousSettingsMay =>
      'Preferences could not be saved. Previous settings may return after restarting.';

  @override
  String get msgYourKeysYourWallet => 'Your keys,\nyour wallet.';

  @override
  String get msgManageYourOnchainAssetsCreateAWalletOr =>
      'Manage your onchain assets.\nCreate a wallet or import an existing account to start.';

  @override
  String get msgSelfCustodyWallet => 'Self-custody wallet';

  @override
  String get msgTransactionsAreSignedOnThisDeviceYouControl =>
      'Transactions are signed on this device. You control your keys.';

  @override
  String get msgSecureDeviceStorage => 'Secure device storage';

  @override
  String get msgRecoveryCredentialsStayInThisDeviceSSecure =>
      'Recovery credentials stay in this device’s secure storage.';

  @override
  String get msgChooseYourNetworks => 'Choose your networks';

  @override
  String get msgRpcConnectionsStartOnlyAfterYouEnableA =>
      'RPC connections start only after you enable a network.';

  @override
  String get msgGetStartedWithWallet => 'Get started with Asterkeel Wallet';

  @override
  String get msgChooseHowToGetStarted => 'Choose how to get started';

  @override
  String get msgCreateWallet => 'Create wallet';

  @override
  String get msgImportRecoveryPhrase => 'Import recovery phrase';

  @override
  String get msgImportPrivateKey => 'Import private key';

  @override
  String get msgImportPrivateKeyFile => 'Import private-key file';

  @override
  String get msgCsvTsvColumnsChainPrivateKey =>
      'CSV / TSV · Columns: chain, private key';

  @override
  String get msgKeepYourRecoveryPhraseAndPrivateKeysSafe =>
      'Keep your recovery phrase and private keys safe. They restore access to your wallet.';

  @override
  String get msgNetworksAndRpc => 'Networks and RPC';

  @override
  String get msgNoNetworkSelectedEnableANetworkToQuery =>
      'No network selected. Enable a network to query balances.';

  @override
  String get msgTransactionNetwork => 'Transaction network';

  @override
  String get msgTestnet => 'Testnet';

  @override
  String get msgMainnet => 'Mainnet';

  @override
  String endpointCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 endpoints · Automatic failover',
      one: '$p0 endpoint · Automatic failover',
    );
    return '$_temp0';
  }

  @override
  String get msgActiveEndpoint => 'Active endpoint';

  @override
  String get msgSyncingMore => '○ Syncing…';

  @override
  String get msgRpcConnected => '● RPC connected';

  @override
  String get msgNotSynced => '○ Not synced';

  @override
  String get msgEditRpc => 'Edit RPC';

  @override
  String get msgAddCustomNetwork => 'Add custom network';

  @override
  String get msgWalletSecurity => 'Wallet security';

  @override
  String get msgAccountSource => 'Account source';

  @override
  String get msgDerivationPath => 'Derivation path';

  @override
  String get msgPrivateKeyImport => 'Private-key import';

  @override
  String get msgRecoveryPhrasesAndPrivateKeysRemainInSecure =>
      'Recovery phrases and private keys remain in secure device storage. Keep an offline backup.';

  @override
  String get msgWalletManagement => 'Wallet management';

  @override
  String walletAndAccountSummary(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 wallets',
      one: '$p0 wallet',
    );
    String _temp1 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 accounts',
      one: '$p1 account',
    );
    return '$_temp0 · $_temp1\nCreate or import wallets, or add accounts to a recovery-phrase wallet.';
  }

  @override
  String get msgManageWalletsAndAccounts => 'Manage wallets and accounts';

  @override
  String get msgChooseFileToImport => 'Choose file to import';

  @override
  String get msgBackup => 'Backup';

  @override
  String get msgIcloudGoogleDriveBackupNotConnected =>
      'iCloud / Google Drive backup (not connected)';

  @override
  String get msgKeepYourRecoveryCredentialsInASecureOffline =>
      'Keep your recovery credentials in a secure offline location.';

  @override
  String get msgOnchainAssets => 'Onchain assets';

  @override
  String get msgViewAll => 'View all';

  @override
  String get msgAssets => 'Assets';

  @override
  String get msgBalance => 'Balance';

  @override
  String get msgStatus => 'Status';

  @override
  String get msgSynced => 'Synced';

  @override
  String msgNetworksQueried(String p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: 'networks queried',
      one: 'network queried',
    );
    return '$p0/$p1\n$_temp0';
  }

  @override
  String get msgQueriedBalanceDistribution => 'Queried balance distribution';

  @override
  String get msgStablecoinOverview => 'Stablecoin overview';

  @override
  String get msgRefreshStablecoins => 'Refresh stablecoins';

  @override
  String msgCurrentAccount(String p0) {
    return 'Current account · $p0';
  }

  @override
  String msgTrackedTotal(String p0) {
    return 'Tracked $p0 total';
  }

  @override
  String get msgQueriedSubtotal => 'Queried subtotal';

  @override
  String msgNetworksQueriedMore(String p0, int p1, String p2) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: 'networks queried',
      one: 'network queried',
    );
    return '$p0/$p1 $_temp0$p2';
  }

  @override
  String get msgFullySynced => ' · Fully synced';

  @override
  String get msgCoverageIsIncomplete => ' · Coverage is incomplete';

  @override
  String get msgIncludesTrackedUsdtBinancePegVersionsTokenQuantities =>
      'Includes tracked USDT0 / Binance-Peg versions. Token quantities only, not a USD valuation.';

  @override
  String get msgOnlyAddedCircleUsdcContractsAreCountedBy =>
      'Only added Circle USDC contracts are counted, by token quantity.';

  @override
  String get msgViewNetworkDistribution => 'View network distribution →';

  @override
  String msgByNetwork(String p0) {
    return '$p0 by network';
  }

  @override
  String get msgEnableQueryNetworks => 'Enable query networks';

  @override
  String msgNoAddedYet(String p0) {
    return 'No $p0 added yet';
  }

  @override
  String get msgAddTokensToViewTheirNetworkDistribution =>
      'Add tokens to view their network distribution.';

  @override
  String get msgEnableStablecoinNetworks => 'Enable stablecoin networks';

  @override
  String msgOfQueriedBalances(String p0) {
    return '$p0% of queried balances';
  }

  @override
  String get msgZeroBalance => 'Zero balance';

  @override
  String get msgAwaitingOnchainBalance => 'Awaiting onchain balance';

  @override
  String get msgCopyReceiveAddress => 'Copy receive address';

  @override
  String get msgQuerying => 'Querying…';

  @override
  String get msgCurrentAccountReceiveAddress =>
      'Current account receive address';

  @override
  String msgTokenContractDecimals(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 decimals',
      one: '$p0 decimal',
    );
    return 'Token contract · $_temp0';
  }

  @override
  String get msgCheckTheNetworkAndContractBeforeReceivingToken =>
      'Check the network and contract before receiving. Token transfers are not available here yet.';

  @override
  String get msgCannotReadThisTokenCheckTheNetworkContract =>
      'Cannot read this token. Check the network, contract and endpoint.';

  @override
  String get msgAddingATokenChangesItsDisplayOnlyIt =>
      'Adding a token changes its display only. It does not approve or send a transaction.';

  @override
  String get msgCommonStablecoins => 'Common stablecoins';

  @override
  String get msgAddedCustomTokens => 'Added custom tokens';

  @override
  String get msgHideToken => 'Hide token';

  @override
  String get msgAddCustomToken => 'Add custom token';

  @override
  String get msgTokenContractAddress => 'Token contract address';

  @override
  String get msgProcessing => 'Processing…';

  @override
  String get msgReadTokenInfo => 'Read token info';

  @override
  String msgDecimals(String p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 decimals',
      one: '$p1 decimal',
    );
    return '$p0 · $_temp0';
  }

  @override
  String get msgCustomTokensWithMatchingTickersAreNotAutomatically =>
      'Custom tokens with matching tickers are not automatically included in USDT / USDC totals.';

  @override
  String msgMatchesAPresetContractItWillBeIncluded(String p0) {
    return 'Matches a preset contract. It will be included in the $p0 total.';
  }

  @override
  String get msgAdded => 'Added';

  @override
  String get msgConfirmAddition => 'Confirm addition';

  @override
  String get msgSwitchTheme => 'Switch theme';

  @override
  String get msgClose => 'Close';

  @override
  String get msgSelectWallet => 'Select wallet';

  @override
  String get msgRecoveryPhraseWallet => 'Recovery-phrase wallet';

  @override
  String get msgSwap => 'Swap';

  @override
  String get msgMakeSureTheReceivingNetworkMatchesTheNetwork =>
      'Make sure the receiving network matches the network you selected.';

  @override
  String get msgEnableMultipleNetworksToViewBalancesOnlySelected =>
      'Enable multiple networks to view balances. Only selected networks connect to RPC after you save.';

  @override
  String get msgDisconnectAllNetworks => 'Disconnect all networks';

  @override
  String get msgSaveNetworkSelection => 'Save network selection';

  @override
  String get msgTapANetworkNameToUseItFor =>
      'Tap a network name to use it for transactions. Checkboxes enable additional networks for balance queries.';

  @override
  String get msgUseForTransactions => 'Use for transactions';

  @override
  String get msgRecoveryPhraseVerificationFailedCheckWordsAnd =>
      'Recovery phrase verification failed. Check words 2, 6 and 10.';

  @override
  String get msgVerifyRecoveryPhrase => 'Verify recovery phrase';

  @override
  String get msgWriteDownRecoveryPhrase => 'Write down recovery phrase';

  @override
  String get msgVerifyAndOpenWallet => 'Verify and open wallet';

  @override
  String get msgIWroteItDownVerify => 'I wrote it down — verify';

  @override
  String get msgWrittenVerify => 'Written ✓     →     ② Verify';

  @override
  String get msgWriteDownVerify => '① Write down     →     ② Verify';

  @override
  String get msgEnterTheRequestedWordsToFinishCreatingYour =>
      'Enter the requested words to finish creating your wallet.';

  @override
  String get msgWriteDownTheseWordsInOrderAndKeep =>
      'Write down these words in order and keep them in a secure offline location.';

  @override
  String msgWord(String p0) {
    return 'Word $p0';
  }

  @override
  String get msgDoNotScreenshotCopyOrSendYourRecovery =>
      'Do not screenshot, copy or send your recovery phrase. Verification happens on this device.';

  @override
  String get msgImportWallet => 'Import wallet';

  @override
  String get msgEnterYourExistingRecoveryPhraseSeparatingWordsWith =>
      'Enter your existing recovery phrase, separating words with spaces.';

  @override
  String get msgImport => 'Import';

  @override
  String get msgEnterYourOrWordRecoveryPhrase =>
      'Enter your 12- or 24-word recovery phrase';

  @override
  String get msgChooseANetworkToViewAfterImporting =>
      'Choose a network to view after importing.';

  @override
  String get msgPrivateKeyImportFailedPleaseTryAgain =>
      'Private-key import failed. Please try again.';

  @override
  String get msgRestoreAnAccountWithAnEvmTronHexadecimal =>
      'Restore an account with an EVM / TRON hexadecimal private key. No recovery phrase is required.';

  @override
  String get msgImporting => 'Importing…';

  @override
  String get msgImportAndOpenWallet => 'Import and open wallet';

  @override
  String get msgSelectANetwork => 'Select a network';

  @override
  String get msgPrivateKey => 'Private key';

  @override
  String get msgHexadecimalCharactersOptionallyPrefixedWithX =>
      '64 hexadecimal characters, optionally prefixed with 0x';

  @override
  String get msgShowPrivateKey => 'Show private key';

  @override
  String get msgHidePrivateKey => 'Hide private key';

  @override
  String get msgPrivateKeysStayInSecureDeviceStorageAfter =>
      'Private keys stay in secure device storage. After import, the selected network is queried for balances. Private keys are never sent to RPC.';

  @override
  String get msgImportResults => 'Import results';

  @override
  String get msgDone => 'Done';

  @override
  String msgImportedSkippedOrFailed(String p0, String p1) {
    return '$p0 imported · $p1 skipped or failed';
  }

  @override
  String msgRow(String p0, String p1) {
    return 'Row $p0: $p1';
  }

  @override
  String get msgAmountMustBeGreaterThanZero =>
      'Amount must be greater than zero.';

  @override
  String get msgAmountExceedsTheAvailableBalance =>
      'Amount exceeds the available balance.';

  @override
  String msgSendMore(String p0) {
    return 'Send $p0';
  }

  @override
  String msgSignedOnThisDevice(String p0, String p1) {
    return '$p0 · $p1 · Signed on this device';
  }

  @override
  String get msgCheckTheTransactionStatusFirst =>
      'Check the transaction status first';

  @override
  String get msgSignAndBroadcast => 'Sign and broadcast';

  @override
  String get msgRecipientAddress => 'Recipient address';

  @override
  String msgAmount(String p0) {
    return 'Amount ($p0)';
  }

  @override
  String msgAvailable(String p0, String p1, String p2) {
    return 'Available: $p0 $p1 · $p2';
  }

  @override
  String get msgInsufficientBandwidthConsumesTrxAnUnactivatedRecipientMay =>
      'Insufficient bandwidth consumes TRX. An unactivated recipient may incur extra fees.';

  @override
  String get msgGasFeesAreChargedSeparately =>
      'Gas fees are charged separately';

  @override
  String msgTransactionHash(String p0) {
    return 'Transaction hash: $p0';
  }

  @override
  String get msgSettings => 'Settings';

  @override
  String get msgYourKeysStayWithYouTransactionsAreSigned =>
      'Your keys stay with you\nTransactions are signed on this device';

  @override
  String get msgHome => 'Home';

  @override
  String get msgChooseNetwork => 'Choose network';

  @override
  String get msgChainIdMustBeAValidPositiveInteger =>
      'Chain ID must be a valid positive integer.';

  @override
  String get msgThisChainIdAlreadyExistsEditItsRpc =>
      'This Chain ID already exists. Edit its RPC settings instead.';

  @override
  String get msgConfigureAtLeastOneRpcUrl => 'Configure at least one RPC URL.';

  @override
  String get msgTronHttpApiIsAvailableTheMainnetGenesis =>
      'TRON HTTP API is available. The mainnet genesis block was verified.';

  @override
  String get msgRpcIsAvailableAndItsChainIdMatches =>
      'RPC is available and its Chain ID matches the network.';

  @override
  String get msgConnectionCheckFailedCheckTheRpcUrlNetwork =>
      'Connection check failed. Check the RPC URL, network or credentials.';

  @override
  String get msgCouldNotSaveNetworkSettingsPleaseTryAgain =>
      'Could not save network settings. Please try again.';

  @override
  String get msgAddCustomEvmNetwork => 'Add custom EVM network';

  @override
  String get msgEditNetworkAndRpc => 'Edit network and RPC';

  @override
  String get msgEnterOneRpcUrlPerLineInPriority =>
      'Enter one RPC URL per line in priority order. Failed endpoints are skipped and working ones are preferred.';

  @override
  String get msgSaving => 'Saving…';

  @override
  String get msgSaveNetworkSettings => 'Save network settings';

  @override
  String get msgNetworkName => 'Network name';

  @override
  String get msgForExampleBase => 'For example: Base';

  @override
  String get msgForExample => 'For example: 8453';

  @override
  String get msgNativeCurrencySymbol => 'Native currency symbol';

  @override
  String get msgForExampleEth => 'For example: ETH';

  @override
  String get msgHttpsPrimaryEndpointHttpsBackupEndpoint =>
      'https://primary-endpoint\nhttps://backup-endpoint';

  @override
  String get msgOneUrlPerLineOrderSetsPriorityDuplicates =>
      'One URL per line. Order sets priority. Duplicates are removed.';

  @override
  String get msgRestoreBuiltInFreeEndpoints =>
      'Restore built-in free endpoints';

  @override
  String get msgBlockExplorerUrlOptional => 'Block explorer URL (optional)';

  @override
  String get msgChecking => 'Checking…';

  @override
  String get msgCheckRpcConnection => 'Check RPC connection';

  @override
  String get msgOperationFailedPleaseTryAgain =>
      'Operation failed. Please try again.';

  @override
  String get msgRenameAccount => 'Rename account';

  @override
  String get msgRenameWallet => 'Rename wallet';

  @override
  String walletAccountCount(String p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 accounts',
      one: '$p1 account',
    );
    return '$p0 · $_temp0';
  }

  @override
  String get privateKeyBackupTitle => 'Back up your private key';

  @override
  String get privateKeyBackupNote =>
      'Choose a network and keep a secure copy of the private key. You will need it to restore this wallet.';

  @override
  String get privateKeyBackedUp => 'I backed up my private key';

  @override
  String get privateKeySaveAndOpen => 'Save and open wallet';

  @override
  String get privateKeySaveFailed =>
      'Could not save the private-key wallet. Please try again.';

  @override
  String get msgPrivateKeyWallet => 'Private-key wallet';

  @override
  String get msgCopyAccountAddress => 'Copy account address';

  @override
  String get msgAddAccount => 'Add account';

  @override
  String walletAndAccountCount(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 wallets',
      one: '$p0 wallet',
    );
    String _temp1 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 accounts',
      one: '$p1 account',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get msgARecoveryPhraseWalletCanHaveMultipleAccounts =>
      'A recovery-phrase wallet can have multiple accounts. A different recovery phrase or private key creates a separate wallet.';

  @override
  String get msgSearchWalletsAccountsOrAddresses =>
      'Search wallets, accounts or addresses';

  @override
  String get msgNoMatchingWalletsOrAccounts =>
      'No matching wallets or accounts';

  @override
  String get msgExistingWalletsAreKeptYouCanSwitchAt =>
      'Existing wallets are kept. You can switch at any time.';

  @override
  String get msgRestoreAWalletAndAddDerivedAccounts =>
      'Restore a wallet and add derived accounts';

  @override
  String get msgImportOneEvmTronAccount => 'Import one EVM / TRON account';

  @override
  String get msgImportMultipleAccountsFromCsvTsv =>
      'Import multiple accounts from CSV / TSV';

  @override
  String get msgNamesMustContainCharacters =>
      'Names must contain 1–64 characters.';

  @override
  String get msgSaveName => 'Save name';

  @override
  String get msgName => 'Name';

  @override
  String get msgCustomToken => 'Custom token';

  @override
  String get msgInvalidTokenInformationReadTheContractAgain =>
      'Invalid token information. Read the contract again.';

  @override
  String get msgTokenSymbolContainsInvalidCharacters =>
      'Token symbol contains invalid characters.';

  @override
  String get msgTheTokenContractReturnedAnInvalidValue =>
      'The token contract returned an invalid value.';

  @override
  String get msgInvalidTokenSymbol => 'Invalid token symbol.';

  @override
  String get msgOnlyTokensWithDecimalsAreSupported =>
      'Only tokens with 0–36 decimals are supported.';

  @override
  String get msgCannotReadTheTokenSymbol => 'Cannot read the token symbol.';

  @override
  String get msgInvalidTokenSymbolEncoding => 'Invalid token symbol encoding.';

  @override
  String get msgInvalidTokenSymbolLength => 'Invalid token symbol length.';

  @override
  String get msgCannotReadTheSavedTokenListExistingRecords =>
      'Cannot read the saved token list. Existing records were not overwritten.';

  @override
  String get msgThisTokenHasAlreadyBeenAddedOnThis =>
      'This token has already been added on this network.';

  @override
  String get msgNetworkDisabled => 'Network disabled';

  @override
  String get msgQueryingMore => 'Querying';

  @override
  String get msgQueryFailed => 'Query failed';

  @override
  String get msgTronMainnetIdentifierDoesNotMatchTheProtocol =>
      'TRON mainnet identifier does not match the protocol.';

  @override
  String get msgEnterTheNetworkNameAndNativeCurrencySymbol =>
      'Enter the network name and native currency symbol.';

  @override
  String get msgEnterAValidHttpHttpsUrl => 'Enter a valid HTTP / HTTPS URL.';

  @override
  String get msgCannotAccessKeychainQuitRebuildAndRunThe =>
      'Cannot access Keychain (-34018). Quit, rebuild and run the app. Hot reload cannot update native signing permissions.';

  @override
  String get msgCannotAccessSecureDeviceStorageCheckThatKeychain =>
      'Cannot access secure device storage. Check that Keychain is unlocked and access is allowed.';

  @override
  String get msgCannotReadSavedNetworkSettingsCheckTheStored =>
      'Cannot read saved network settings. Check the stored configuration.';

  @override
  String get msgAccountIndexIsOutOfRange => 'Account index is out of range.';

  @override
  String get msgInvalidRecoveryPhraseCheckTheWordsAndTheir =>
      'Invalid recovery phrase. Check the words and their order.';

  @override
  String get msgCannotDeriveTheEvmPrivateKey =>
      'Cannot derive the EVM private key.';

  @override
  String get msgInvalidPrivateKeyEnterHexadecimalCharacters =>
      'Invalid private key. Enter 64 hexadecimal characters.';

  @override
  String get msgPrivateKeyValueIsOutOfRange =>
      'Private key value is out of range.';

  @override
  String get msgInvalidPrivateKeyCannotCreateAnAccount =>
      'Invalid private key. Cannot create an account.';

  @override
  String get msgBinance => 'Binance';

  @override
  String get msgTron => 'TRON';

  @override
  String msgRpcNetworkMismatchExpectedReceived(String p0, String p1) {
    return 'RPC network mismatch: expected $p0, received $p1.';
  }

  @override
  String msgAllRpcEndpointsAreUnavailableTryAgainLater(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'All $p0 RPC endpoints are unavailable.',
      one: 'The RPC endpoint is unavailable.',
    );
    return '$_temp0 Try again later or edit the endpoint list.';
  }

  @override
  String get msgTheTokenAndNetworkDoNotMatch =>
      'The token and network do not match.';

  @override
  String get msgTheRpcReturnedADifferentTransactionHash =>
      'The RPC returned a different transaction hash.';

  @override
  String get msgBroadcastStatusIsUncertainCheckTheTransactionHash =>
      'Broadcast status is uncertain. Check the transaction hash before trying again to avoid duplicate transfers.';

  @override
  String msgEnterAValidAmountWithAtMostDecimal(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 decimal places',
      one: '$p0 decimal place',
    );
    return 'Enter a valid amount with at most $_temp0.';
  }

  @override
  String get msgMainWallet => 'Main wallet';

  @override
  String get msgNoNetworkSelected => 'No network selected';

  @override
  String get msgChooseANetworkToView => 'Choose a network to view';

  @override
  String get msgRpcNotConnected => 'RPC not connected';

  @override
  String get msgNativeAsset => 'Native asset';

  @override
  String get msgConnectionFailed => 'Connection failed';

  @override
  String get msgAwaitingSync => 'Awaiting sync';

  @override
  String get msgWallet => 'Wallet';

  @override
  String get msgRpcRequestTimedOutCheckTheUrlOr =>
      'RPC request timed out. Check the URL or try another endpoint.';

  @override
  String get msgRpcRequestFailedCheckTheNetworkEndpointOr =>
      'RPC request failed. Check the network, endpoint or credentials.';

  @override
  String msgCouldNotConnectToEditRpcSettingsOr(String p0) {
    return 'Could not connect to $p0. Edit RPC settings or retry.';
  }

  @override
  String get msgTheAccountHasChangedReopenThisAsset =>
      'The account has changed. Reopen this asset.';

  @override
  String get msgCouldNotSaveNetworkSelectionPleaseTryAgain =>
      'Could not save network selection. Please try again.';

  @override
  String get msgPrivateKeyAccountImported => 'Private-key account imported';

  @override
  String get msgTheAccountWasSavedButCouldNotBe =>
      'The account was saved but could not be loaded. Reopen the wallet.';

  @override
  String get msgCannotReadThisFile => 'Cannot read this file.';

  @override
  String get msgNoImportableRowsTheHeaderMustContainChain =>
      'No importable rows. The header must contain chain and private key columns.';

  @override
  String importedRowSummary(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 rows',
      one: '$p0 row',
    );
    return 'Imported $_temp0$p1.';
  }

  @override
  String msgFailed(String p0) {
    return '; $p0 failed';
  }

  @override
  String get msgChain => 'Chain';

  @override
  String msgSelectedConnectingToRpc(String p0) {
    return 'Selected $p0. Connecting to RPC…';
  }

  @override
  String msgNetworkSettingsSaved(String p0) {
    return '$p0 network settings saved';
  }

  @override
  String get msgSwapsAreNotConnectedNoOrderOrSignature =>
      'Swaps are not connected. No order or signature was created.';

  @override
  String get msgUnavailable => 'Unavailable';

  @override
  String get msgAddressCopied => 'Address copied';

  @override
  String get msgSelectANetworkBeforeSending =>
      'Select a network before sending.';

  @override
  String msgTransactionBroadcast(String p0) {
    return 'Transaction broadcast: $p0';
  }

  @override
  String get msgWalletOperationFailedPleaseTryAgain =>
      'Wallet operation failed. Please try again.';

  @override
  String get msgMostRecentlyBroadcastTransaction =>
      'Most recently broadcast transaction';

  @override
  String get msgEnterAValidTronAddressStartingWithT =>
      'Enter a valid TRON address starting with T and a correct checksum.';

  @override
  String get msgTheTronEndpointReturnedAnErrorTryAnother =>
      'The TRON endpoint returned an error. Try another endpoint or retry later.';

  @override
  String get msgTronNetworkMismatchAMainnetEndpointIsRequired =>
      'TRON network mismatch. A mainnet endpoint is required.';

  @override
  String msgAllTronEndpointsAreUnavailableTryAgainLater(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'All $p0 TRON endpoints are unavailable.',
      one: 'The TRON endpoint is unavailable.',
    );
    return '$_temp0 Try again later or edit the endpoint list.';
  }

  @override
  String get msgTrcQueryFailedCheckTheContractAndEndpoint =>
      'TRC20 query failed. Check the contract and endpoint.';

  @override
  String get msgTheTronEndpointReturnedADifferentAccountS =>
      'The TRON endpoint returned a different account’s balance.';

  @override
  String get msgTheTronEndpointReturnedAnInvalidBalance =>
      'The TRON endpoint returned an invalid balance.';

  @override
  String get msgTrxAmountIsOutOfRange => 'TRX amount is out of range.';

  @override
  String get msgTronReferenceBlockIsInvalidOrStaleCheck =>
      'TRON reference block is invalid or stale. Check your clock and endpoint.';

  @override
  String get msgTheTronEndpointDidNotConfirmTheBroadcast =>
      'The TRON endpoint did not confirm the broadcast.';

  @override
  String get msgCannotReadTheWalletBookCheckSecureStorage =>
      'Cannot read the wallet book. Check secure storage.';

  @override
  String get msgAccount => 'Account 1';

  @override
  String msgPrivateKeyAccount(String p0) {
    return 'Private-key account $p0';
  }

  @override
  String get msgSavedPrivateKeyAccountDataIsCorrupted =>
      'Saved private-key account data is corrupted.';

  @override
  String msgWalletMore(String p0) {
    return 'Wallet $p0';
  }

  @override
  String get msgUnsupportedNetwork => 'Unsupported network.';

  @override
  String get msgDuplicateEntrySkipped => 'Duplicate entry skipped.';

  @override
  String get msgOnlyRecoveryPhraseWalletsCanDeriveAdditionalAccounts =>
      'Only recovery-phrase wallets can derive additional accounts.';

  @override
  String msgAccountMore(String p0) {
    return 'Account $p0';
  }

  @override
  String get msgAccountNotFound => 'Account not found.';

  @override
  String get msgWalletNotFound => 'Wallet not found.';

  @override
  String get msgUnexpectedErrorPleaseTryAgain =>
      'Unexpected error. Please try again.';

  @override
  String get msgSelfCustodyEvmTron => 'Self-custody · EVM / TRON';

  @override
  String get portfolioOverview => 'Address overview';

  @override
  String get portfolioByCoin => 'By coin';

  @override
  String get portfolioReferenceValue => 'Reference value';

  @override
  String get portfolioValuedSubtotal => 'Valued subtotal';

  @override
  String get portfolioAllAddresses => 'All linked addresses';

  @override
  String get portfolioAllNetworks => 'All enabled networks';

  @override
  String get portfolioAllAssets => 'All assets';

  @override
  String get portfolioSimple => 'Simple';

  @override
  String get portfolioDetailed => 'Detailed';

  @override
  String get portfolioDisplaySettings => 'Asset display';

  @override
  String get portfolioDisplayMode => 'Display mode';

  @override
  String get portfolioInitialCount => 'Initial coin count';

  @override
  String get portfolioAll => 'All';

  @override
  String get portfolioSort => 'Sort assets';

  @override
  String get portfolioSortValue => 'Value: high to low';

  @override
  String get portfolioStableFirst => 'Stablecoins first';

  @override
  String get portfolioSortName => 'Name';

  @override
  String get portfolioHideZero => 'Hide confirmed zero balances';

  @override
  String get portfolioShowSpam => 'Show suspected spam from indexers';

  @override
  String portfolioExpand(String p0) {
    return 'Show all ($p0)';
  }

  @override
  String get portfolioCollapse => 'Show fewer';

  @override
  String get portfolioSelectCoin => 'Select a coin';

  @override
  String get portfolioSearch => 'Search coins, contracts or networks';

  @override
  String portfolioChainCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 chains',
      one: '$p0 chain',
    );
    return '$_temp0';
  }

  @override
  String portfolioCoinCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 coins',
      one: '$p0 coin',
    );
    return '$_temp0';
  }

  @override
  String get portfolioInformation => 'Value and query details';

  @override
  String get portfolioValueExplanation =>
      'USDT market prices, using 1 USDT ≈ 1 USD. Includes watched and discovered assets on enabled networks only.';

  @override
  String get portfolioVersionExplanation =>
      'USDT0 and Binance-Peg versions use the USDT reference price. Matching tickers alone never identify an asset.';

  @override
  String portfolioCoverage(String p0, String p1, String p2) {
    return '$p0/$p1 holdings queried · $p2 without a price';
  }

  @override
  String get portfolioPartial => 'Partial';

  @override
  String get portfolioStalePrices => 'Cached prices · update failed';

  @override
  String get portfolioNoPrice => 'Price unavailable';

  @override
  String get portfolioNoAssets => 'No matching assets';

  @override
  String get portfolioShowZero => 'Show zero balances';

  @override
  String get portfolioRefresh => 'Refresh balances and prices';

  @override
  String get portfolioSourceRpc => 'Balance from RPC';

  @override
  String get portfolioSourceIndexer => 'Discovered by indexer';

  @override
  String get portfolioPriceSource => 'Prices: Binance public USDT markets';

  @override
  String portfolioUpdated(String p0) {
    return 'Price time: $p0';
  }

  @override
  String get portfolioTestnetExcluded =>
      'Testnet balances are excluded from the value.';

  @override
  String get discoveryServices => 'Asset indexers';

  @override
  String get discoveryConfigure => 'Configure auto-discovery';

  @override
  String get discoveryNotConfigured => 'Auto-discovery not configured';

  @override
  String get discoveryQuerying => 'Discovering assets…';

  @override
  String get discoveryPartial => 'Discovery is incomplete';

  @override
  String get discoveryUnavailable => 'Auto-discovery unavailable';

  @override
  String get discoveryLoadMore => 'Continue discovery';

  @override
  String discoveryConfigureProvider(String p0) {
    return 'Configure $p0';
  }

  @override
  String get discoveryGetKey => 'Get an API key';

  @override
  String get discoveryDocs => 'Official guide';

  @override
  String get discoveryPlans => 'Plans and quotas';

  @override
  String get discoveryApiKey => 'Service API key';

  @override
  String get discoveryKeyHint =>
      'Use your own service key, not a wallet private key';

  @override
  String get discoveryKeyRequired => 'Enter a service API key.';

  @override
  String get discoveryPrivacy =>
      'When enabled, this service receives the linked public address on selected networks. Keys stay in this device’s secure storage.';

  @override
  String get discoveryAssignments =>
      'Choose networks (replaces their current indexer)';

  @override
  String get discoveryChooseNetwork =>
      'Choose at least one supported enabled network.';

  @override
  String get discoveryTest => 'Test connection';

  @override
  String get discoveryConnected =>
      'Connected. Credentials and response are valid.';

  @override
  String get discoverySaveEnable => 'Save and enable';

  @override
  String get discoveryEnabled => 'Enabled';

  @override
  String get discoveryDisabled => 'Disabled';

  @override
  String get discoveryDisable => 'Disable';

  @override
  String get discoveryDelete => 'Delete configuration';

  @override
  String get discoveryEdit => 'Configure';

  @override
  String get discoveryUnauthorized =>
      'Service key rejected. Check the key and plan permissions.';

  @override
  String get discoveryLimited =>
      'Indexer quota or rate limit reached. Retry later.';

  @override
  String get discoveryResponseInvalid =>
      'The indexer returned invalid asset data.';

  @override
  String get discoveryRequestFailed =>
      'Could not connect to the indexer. Watched assets remain available.';

  @override
  String get discoverySettingsUnreadable =>
      'Could not read indexer settings. Existing records have been kept.';

  @override
  String get discoverySaveFailed =>
      'Could not save indexer settings. Please retry.';

  @override
  String get discoveryUnsupported =>
      'This indexer does not support the selected network in this app.';

  @override
  String get discoveryWatch => 'Watch this token';

  @override
  String get discoveryWatched => 'Token added to watched assets';

  @override
  String get discoveryMoralisGuide =>
      'Create a Moralis account → copy the Web3 API key → choose Ethereum, Polygon or BNB Chain. View current quotas on the plans page.';

  @override
  String get discoveryAlchemyGuide =>
      'Create an Alchemy app → enable Ethereum or Polygon → copy its API key. This app uses the Token API.';

  @override
  String get discoveryTronGridGuide =>
      'Sign in to TronGrid → create an API key → enable TRON Mainnet. This app discovers TRC20 holdings.';

  @override
  String get discoveryLinkCopied =>
      'Could not open the browser. The link has been copied.';

  @override
  String get discoveryNoEnabledNetworks =>
      'Enable a supported network before configuring discovery.';

  @override
  String get portfolioAddressDetails => 'Linked addresses';

  @override
  String get portfolioBalanceStatus => 'Balance status';

  @override
  String get portfolioSpam => 'Suspected spam';

  @override
  String get portfolioNoCoin => 'No coins in this selection';

  @override
  String get discoveryNotConfiguredShort => 'Not configured';

  @override
  String get settingsSearch => 'Search settings';

  @override
  String get settingsSearchHint => 'Language, display mode, RPC…';

  @override
  String get settingsQuickLinks => 'Quick settings';

  @override
  String get settingsCategories => 'All settings';

  @override
  String get settingsWallets => 'Wallets and accounts';

  @override
  String get settingsWalletsHint => 'Manage, create and import';

  @override
  String get settingsAssetsHint => 'Display preferences and watched tokens';

  @override
  String get settingsData => 'Networks and data';

  @override
  String get settingsDataHint => 'Network RPC and asset indexers';

  @override
  String get settingsSecurity => 'Security and backup';

  @override
  String get settingsSecurityHint => 'Account security and backup guidance';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsGeneralHint => 'Language and appearance';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLight => 'Light';

  @override
  String get settingsDark => 'Dark';

  @override
  String get settingsWatchedTokens => 'Watched tokens';

  @override
  String get settingsNoResults => 'No matching settings';

  @override
  String get settingsClearSearch => 'Clear search';

  @override
  String get settingsUnavailable => 'Not available yet';

  @override
  String get settingsNetworkDisabled => 'Not enabled';

  @override
  String get settingsNetworkEnabled => 'Enabled';

  @override
  String get settingsNetworkState => 'Enable network';

  @override
  String get settingsBackupHint =>
      'Keep recovery credentials safely offline. Cloud backup is not available yet.';

  @override
  String get settingsMatchedOption => 'Setting located';

  @override
  String get omniImportTitle => 'Preview OmniVault import';

  @override
  String get omniImportResult => 'OmniVault import results';

  @override
  String omniReading(int count) {
    return 'Checking $count rows…';
  }

  @override
  String get omniConfirm => 'Confirm import';

  @override
  String get omniNewWallet => 'New wallets';

  @override
  String get omniAliasesAdded => 'New aliases';

  @override
  String get omniDuplicates => 'Duplicates';

  @override
  String get omniSkipped => 'Skipped';

  @override
  String get omniFailed => 'Failed';

  @override
  String get omniAllRows => 'All rows';

  @override
  String get omniNoRows => 'No rows in this category';

  @override
  String omniLine(int line) {
    return 'Line $line';
  }

  @override
  String get omniPreviousPage => 'Previous page';

  @override
  String get omniNextPage => 'Next page';

  @override
  String get omniWalletAliases => 'Wallet aliases';

  @override
  String get omniHeader =>
      'The OmniVault CSV must include all seven required columns without duplicate headers.';

  @override
  String get omniInvalidEncoding => 'The file must use UTF-8 encoding.';

  @override
  String omniMalformedCsv(int line) {
    return 'Invalid CSV quoting at line $line.';
  }

  @override
  String get omniColumnCount =>
      'The number of columns does not match the header.';

  @override
  String get omniInvalidStatus => 'Unrecognized private-key export status.';

  @override
  String get omniInvalidIdentity =>
      'Platform and UID must each contain 1–256 characters without control characters.';

  @override
  String get omniInvalidAddress =>
      'The source address is invalid for this chain.';

  @override
  String get omniAddressMismatch =>
      'The private key derives a different address.';

  @override
  String get omniWalletChanged =>
      'The wallet book changed. Reopen the file and check it again.';

  @override
  String get omniStorageError =>
      'The encrypted wallet database could not complete this operation.';

  @override
  String get walletUnlockRequired =>
      'The wallet needs access to your Mac login keychain. Choose Unlock now to approve access in the macOS dialog.';

  @override
  String get walletUnlockNow => 'Unlock now';

  @override
  String get walletStorageMigrationTitle => 'Import previous wallet data';

  @override
  String get walletKeychainQuiet =>
      'Automatic keychain prompts are paused. Choose Unlock now to approve access in the macOS dialog.';

  @override
  String get walletLegacyStorageInvalid =>
      'A previous wallet record could not be read. Check the original login keychain and try again.';

  @override
  String walletStorageMigrationCount(int count) {
    return 'macOS still requires access to $count previous keychain items.';
  }

  @override
  String get walletStorageMigrationAllow =>
      'Choose Continue import to authorize one previous item now. Choose Always Allow if you want macOS to remember your approval for that item.';

  @override
  String get walletStorageMigrationItems => 'View items';

  @override
  String get walletStorageMigrationContinue => 'Continue import';

  @override
  String get walletStorageRecheck => 'Check again';

  @override
  String get walletStorageOmniWaiting =>
      'OmniVault device or backup data still needs approval. Enabled automatic sync will resume when those records are available.';

  @override
  String get omniRecordTooLarge => 'A CSV record exceeds the supported size.';

  @override
  String get omniSearchHint =>
      'Search wallet, platform, UID, or address prefix';

  @override
  String get omniFileHint => 'OmniVault CSV or a chain and private key CSV/TSV';

  @override
  String get transferChooseAsset => 'Choose an asset to send';

  @override
  String get transferReview => 'Review transfer';

  @override
  String get transferEdit => 'Edit transfer';

  @override
  String get transferSender => 'From address';

  @override
  String get transferContract => 'Token contract';

  @override
  String get transferFee => 'Estimated network fee';

  @override
  String get transferTronFeeNote =>
      'The TRX cost may change with available Energy and Bandwidth.';

  @override
  String get transferViewTransaction => 'View transaction';

  @override
  String get transferInvalidRecipient =>
      'Enter a valid recipient address for this network.';

  @override
  String get transferAmountTooLarge =>
      'The amount is too large for this network.';

  @override
  String get transferSimulationFailed =>
      'The network rejected the transfer simulation. Check the amount and recipient.';

  @override
  String get transferTokenDecimalsChanged =>
      'The token contract reports a different precision. Refresh its details before sending.';

  @override
  String get transferFeeUnavailable =>
      'The network fee could not be estimated. Try again or check the RPC endpoint.';

  @override
  String get transferInsufficientFee =>
      'The native balance is too low to cover this transfer and its network fee.';

  @override
  String get transferReviewExpired =>
      'Review the transfer again before signing.';

  @override
  String get walletBalancesTitle => 'All wallet balances';

  @override
  String walletBalancesStarted(String time) {
    return 'Scan started $time';
  }

  @override
  String get walletBalancesChecking => 'Checking';

  @override
  String get walletBalancesPaused => 'Paused';

  @override
  String get walletBalancesFinished => 'Complete';

  @override
  String get walletBalancesLoadFailed => 'Wallet list could not be loaded';

  @override
  String walletBalancesProgress(String state, int checked, int total) {
    return '$state · $checked / $total accounts';
  }

  @override
  String get walletBalancesScope =>
      'Ranked by estimated USD value. Chain-specific wallets use their source chain. Other wallets use enabled networks. Checks native coins, built-in and watched tokens, and configured token discovery. Testnet assets are excluded from USD totals.';

  @override
  String walletBalancesIncompleteCount(int count) {
    return '$count accounts with incomplete results';
  }

  @override
  String get walletBalancesPause => 'Pause';

  @override
  String get walletBalancesResume => 'Resume';

  @override
  String get walletBalancesBackground => 'Continue in background';

  @override
  String get walletBalancesNoNetwork => 'No networks to check';

  @override
  String get walletBalancesQueryIncomplete =>
      'Balance or token discovery incomplete';

  @override
  String get walletBalancesTokenListError => 'Saved token list unavailable';

  @override
  String get walletBalancesMissingPrices => 'Prices missing';

  @override
  String get walletBalancesNoHoldings => 'No balances in the checked assets.';

  @override
  String get walletBalancesWaiting => 'Waiting for the first result…';

  @override
  String get walletBalancesEmpty => 'No wallets to check.';

  @override
  String get omniPoolTitle => 'OmniVault address pools';

  @override
  String get omniProjectAdd => 'Add connection';

  @override
  String get omniProjectName => 'Connection name';

  @override
  String get omniProjectNameError => 'Enter a name of 1–64 characters.';

  @override
  String get omniProjectRename => 'Rename connection';

  @override
  String get omniProjectArchive => 'Archive connection';

  @override
  String get omniProjectRestore => 'Restore connection';

  @override
  String get omniProjectArchiveList => 'Archived connections';

  @override
  String get omniProjectActive => 'Active connections';

  @override
  String get omniProjectArchived => 'Connection archived.';

  @override
  String get omniProjectRestored => 'Connection restored.';

  @override
  String get omniProjectExists => 'This connection is already saved.';

  @override
  String get omniProjectExistsArchived =>
      'This connection is archived. Use Restore connection to show it in the project list.';

  @override
  String get omniProjectSearch =>
      'Search by connection, host, platform name or code';

  @override
  String get omniProjectEmpty =>
      'Add an OmniVault connection to view its platforms.';

  @override
  String get omniProjectNoResults => 'No matching connections or platforms.';

  @override
  String get omniProjectUnchecked => 'Not checked';

  @override
  String get omniProjectConnecting => 'Connecting';

  @override
  String get omniProjectConnected => 'Connected';

  @override
  String get omniProjectPending => 'Awaiting authorization';

  @override
  String get omniProjectUnavailable => 'Connection check failed';

  @override
  String omniProjectCheckTime(String time) {
    return 'Checked $time';
  }

  @override
  String omniProjectCacheTime(String time) {
    return 'Platform list verified $time';
  }

  @override
  String omniProjectInventoryTime(String time) {
    return 'Inventory synced $time';
  }

  @override
  String get omniPoolSetupHelp =>
      'Register this device in OmniVault under Address pools → Inventory and devices, then grant access to its platforms. Check the server fingerprint through a separate trusted channel.';

  @override
  String get omniPoolDevice => 'Device ID';

  @override
  String get omniPoolFingerprint => 'SHA-256 fingerprint';

  @override
  String get omniPoolCopyPublicKey => 'Copy device public key';

  @override
  String get omniPoolServerKey => 'Server public key (PEM)';

  @override
  String get omniPoolConnect => 'Connect';

  @override
  String get omniPoolConnection => 'Connection settings';

  @override
  String get omniPoolNoPlatforms => 'This device has no platform grants.';

  @override
  String get omniPoolRefreshPlatforms => 'Refresh platforms';

  @override
  String get omniPoolCreate => 'Create platform recovery phrase';

  @override
  String get omniPoolExportMnemonic => 'Export platform recovery phrase';

  @override
  String get omniPoolExportHelp =>
      'Anyone with this phrase can control the addresses it generated. Keep it offline.';

  @override
  String get omniPoolSeedLabel => 'Recovery phrase';

  @override
  String get omniPoolActiveSeed => 'Active';

  @override
  String get omniPoolHistoricalSeed => 'Historical';

  @override
  String get omniPoolRevealMnemonic => 'Verify and show phrase';

  @override
  String get omniPoolExportAuthReason => 'Show the platform recovery phrase';

  @override
  String get omniPoolExportAuthFailed =>
      'Identity verification failed. Try again.';

  @override
  String get omniPoolExportAuthUnavailable =>
      'macOS identity verification is currently unavailable.';

  @override
  String get omniPoolCopyMnemonic => 'Copy recovery phrase';

  @override
  String get omniPoolSeedCopied => 'Recovery phrase copied';

  @override
  String get omniPoolExportError =>
      'Could not read the platform recovery phrase.';

  @override
  String get omniPoolCopySeedError => 'Could not copy the recovery phrase.';

  @override
  String get omniPoolWriteWords =>
      'Keep these words offline and enter words 3 and 18 to continue.';

  @override
  String omniPoolWord(int index) {
    return 'Word $index';
  }

  @override
  String get omniPoolCount => 'Count (1–1,000)';

  @override
  String get omniPoolGenerate => 'Generate addresses';

  @override
  String get omniPoolUpload => 'Upload';

  @override
  String get omniPoolUploadPublicHelp =>
      'Upload sends only public addresses and their inventory identifiers. Your private keys and recovery phrases stay on this device.';

  @override
  String omniPoolUploadAll(int count) {
    return 'Upload all ready batches ($count)';
  }

  @override
  String omniPoolUploadProgress(int uploaded, int total) {
    return 'Uploading batches ($uploaded/$total)…';
  }

  @override
  String omniPoolUploadResult(int uploaded, int total) {
    return 'Upload confirmed for $uploaded of $total batches.';
  }

  @override
  String get omniPoolCheckLocalBatch => 'Check local batch and backup';

  @override
  String get omniPoolCheckRemoteBatch =>
      'Check whether OmniVault already has the batch';

  @override
  String get omniPoolSendBatch =>
      'Send public addresses and wait for confirmation';

  @override
  String get omniPoolSaveReceipt => 'Save the upload confirmation locally';

  @override
  String omniPoolStepFailed(String step) {
    return 'Failed step · $step';
  }

  @override
  String get omniPoolRequestTimeout =>
      'Timed out waiting for a response from OmniVault.';

  @override
  String get omniPoolRequestRejected => 'OmniVault rejected the request.';

  @override
  String get omniPoolRecheckReceipt =>
      'Check whether OmniVault received the batch';

  @override
  String get omniPoolBatchConflict =>
      'OmniVault already has a batch with this ID and different contents.';

  @override
  String get omniPoolAddressReserved =>
      'An address in this batch is already reserved by OmniVault.';

  @override
  String get omniPoolAddressIssued =>
      'An address in this batch has already been issued by OmniVault.';

  @override
  String get omniPoolAddressInInventory =>
      'An address in this batch is already in OmniVault inventory.';

  @override
  String get omniPoolInvalidBatch =>
      'OmniVault rejected the batch format. Check the batch ID, chain, addresses and wallet identifiers.';

  @override
  String get omniPoolReplayError =>
      'OmniVault reported a duplicate request ID or unavailable replay protection.';

  @override
  String get omniWireDeviceAuth =>
      'OmniVault returned HTTP 401. Check device registration, the device public key and this device’s clock.';

  @override
  String get omniWireEndpoint =>
      'The requested wallet device endpoint is unavailable. Check the HTTPS address and server version.';

  @override
  String get omniWireRedirect =>
      'OmniVault returned a redirect. Use the final HTTPS server address.';

  @override
  String get omniWireUnavailable =>
      'OmniVault or its gateway is temporarily unavailable.';

  @override
  String get omniWireRefillExpired => 'The refill lease has expired.';

  @override
  String get omniWireRefillChanged =>
      'The refill is no longer needed under the current inventory or policy.';

  @override
  String get omniWireRefillMissing =>
      'OmniVault no longer has this refill job.';

  @override
  String get omniWireRefillMismatch =>
      'The batch chain or address count does not match the refill job.';

  @override
  String get omniAutoPending => 'Automatic refill pending';

  @override
  String get omniAutoManaged =>
      'Use Check now to resume this automatic refill batch.';

  @override
  String get omniPoolReceiptUnconfirmed =>
      'Batch receipt unconfirmed. Retrying checks whether this batch is already in inventory first.';

  @override
  String omniPoolRequestId(String id) {
    return 'Request ID $id';
  }

  @override
  String get omniPoolBackupVerified =>
      'The local encrypted backup was saved and verified.';

  @override
  String omniPoolGenerated(int count, String chain) {
    return 'Generated $count public addresses on $chain.';
  }

  @override
  String get omniPoolViewBatchAddresses => 'View addresses';

  @override
  String omniPoolBatchAddressCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count addresses',
      one: '1 address',
    );
    return '$_temp0';
  }

  @override
  String get omniPoolBatchReadError =>
      'Could not read the public addresses in this local batch.';

  @override
  String omniPoolBatchId(String id) {
    return 'Batch ID $id';
  }

  @override
  String get omniPoolUploaded => 'Uploaded';

  @override
  String get omniPoolReady => 'Ready to upload';

  @override
  String get omniPoolBatches => 'Local batches';

  @override
  String get omniPoolNeedsBackup => 'Verified backup required';

  @override
  String get omniPoolBackup => 'Save local encrypted backup';

  @override
  String get omniPoolBackupCopy => 'Save a separate backup';

  @override
  String get omniPoolRestore => 'Restore from backup file';

  @override
  String get omniPoolBackupRestored =>
      'Platform recovery phrases and address batches restored.';

  @override
  String get omniPoolRestoreHelp =>
      'To recover this platform, open the same OmniVault connection and platform in a wallet with no local platform wallet, then choose Restore from backup file.';

  @override
  String get omniPoolChooseBackupHelp =>
      'Choose the platform’s .akpool file and enter the password used to create the backup.';

  @override
  String get omniPoolPassphrase => 'Backup passphrase (12+ characters)';

  @override
  String get omniPoolConfirmPassphrase => 'Confirm backup passphrase';

  @override
  String get omniPoolContinue => 'Continue';

  @override
  String get omniPoolSync => 'Sync inventory and addresses';

  @override
  String get omniPoolSyncLogs => 'Sync logs';

  @override
  String get omniPoolLogEmpty =>
      'No sync or upload logs for this platform yet.';

  @override
  String get omniPoolLogReadError => 'Could not read the local sync log.';

  @override
  String get omniPoolLogSucceeded => 'Succeeded';

  @override
  String get omniPoolLogRunning => 'In progress';

  @override
  String get omniPoolLogInterrupted => 'Interrupted';

  @override
  String get omniPoolLogBatchMissing => 'Batch was not yet in inventory';

  @override
  String get omniPoolLogRequest => 'Request';

  @override
  String omniPoolLogPage(int page, int count) {
    return 'Address page $page · $count addresses';
  }

  @override
  String omniPoolLogSnapshot(int count) {
    return 'Saved local inventory snapshot · $count addresses';
  }

  @override
  String get omniPoolLogCopy => 'Copy log';

  @override
  String get omniPoolLogCopied => 'Log copied';

  @override
  String get omniPoolAvailable => 'Available';

  @override
  String get omniPoolAllocated => 'Allocated';

  @override
  String get omniPoolDisabled => 'Disabled';

  @override
  String get omniPoolThreshold => 'Alert threshold';

  @override
  String get omniPoolOrder => 'Order';

  @override
  String get omniPoolRetry => 'Retry';

  @override
  String get omniPoolConnectionError =>
      'Check the HTTPS address, public key and verified fingerprint.';

  @override
  String get omniPoolAccessError =>
      'Check the device registration and platform grant in OmniVault.';

  @override
  String get omniPoolNetworkError =>
      'OmniVault could not be reached. Try again.';

  @override
  String get omniPoolVerificationError =>
      'OmniVault data could not be verified. The saved records are intact.';

  @override
  String get omniPoolBackupError =>
      'Backup verification failed. Check the file, passphrase and selected platform.';

  @override
  String get omniPoolInputError =>
      'Check the recovery phrase or enter a count from 1 to 1,000.';

  @override
  String get omniPoolError =>
      'The address pool operation failed. Check the connection or local storage and retry.';

  @override
  String get omniPoolPlatform => 'Platform';

  @override
  String get omniPoolChain => 'Chain';

  @override
  String get omniPoolAddresses => 'Addresses';

  @override
  String get omniPoolAllChains => 'All chains';

  @override
  String get omniDashboardNotSynced => 'Inventory not synced yet';

  @override
  String get omniDirectoryInventoryTitle => 'Inventory overview';

  @override
  String get omniDirectoryRefresh => 'Refresh inventory';

  @override
  String get omniDirectoryConnections => 'Connections';

  @override
  String get omniDirectoryScope => 'Connections and platforms';

  @override
  String get omniDirectoryPlatforms => 'Platforms';

  @override
  String get omniDirectoryCovered => 'reporting';

  @override
  String get omniDirectoryNotSynced => 'Awaiting sync';

  @override
  String get omniDirectoryCacheFailed => 'Could not read the saved inventory.';

  @override
  String get omniDirectoryRefreshFailed =>
      'Some platforms could not refresh. Their last verified inventory is shown when available.';

  @override
  String get omniDirectoryPlatformFailed => 'Refresh failed';

  @override
  String get omniDashboardAuthorized => 'Device authorized';

  @override
  String get omniDashboardLowStock => 'Low inventory';

  @override
  String get omniDashboardBatchOverview => 'Batch overview';

  @override
  String get omniDashboardBatchUnit => 'Local batches';

  @override
  String get omniDashboardNeedsBackup => 'Awaiting backup';

  @override
  String get omniDashboardBatchActions => 'Manual generation';

  @override
  String get omniDashboardViewTab => 'View';

  @override
  String get omniDashboardOperationsTab => 'Operations';

  @override
  String get omniDashboardBackupActions => 'Backup and recovery phrases';

  @override
  String get omniBackupDetails => 'Backup details and recovery instructions';

  @override
  String get omniBackupFilePath => 'Backup file path';

  @override
  String get omniBackupS3 => 'S3 backup';

  @override
  String get omniBackupVerified => 'Verified';

  @override
  String get omniBackupReadbackVerified => 'Read-back verified';

  @override
  String get omniBackupPending => 'Awaiting verification';

  @override
  String get omniDashboardGoToBackup => 'Go to backup';

  @override
  String get omniDashboardSyncActions => 'Sync and upload';

  @override
  String get omniDashboardSyncComplete => 'Inventory and addresses synced.';

  @override
  String get omniDashboardOperationStatus => 'Operation status';

  @override
  String get omniDashboardUploadQueue => 'Upload individual batches';

  @override
  String get omniDashboardBatchDetails => 'Details';

  @override
  String get omniDashboardCount => 'Quantity';

  @override
  String get omniDashboardBatchId => 'Batch ID';

  @override
  String get omniDashboardAddress => 'Public address';

  @override
  String get omniDashboardOwner => 'Assigned to';

  @override
  String get omniDashboardStatus => 'Status';

  @override
  String get omniDashboardActions => 'Actions';

  @override
  String get omniDashboardCopyAddress => 'Copy address';

  @override
  String get omniDashboardClearSearch => 'Clear search';

  @override
  String omniDashboardRange(int from, int to, int total) {
    return '$from–$to of $total';
  }

  @override
  String get omniPoolSearchAddress => 'Search address, UID, order or batch';

  @override
  String get invalidDerivationPath =>
      'Enter a full path such as m/44\'/60\'/0\'/0/1. Each index must be between 0 and 2147483647, with at most 255 levels.';

  @override
  String get duplicateDerivationPath =>
      'An account in this wallet already uses one of these derivation paths. Choose unused paths for both chains.';

  @override
  String get derivedAccountHint =>
      'Enter the full derivation path for each chain. EVM networks share the EVM path. The new account will use these paths to derive addresses and sign transactions.';

  @override
  String get evmDerivationPath => 'EVM derivation path';

  @override
  String get tronDerivationPath => 'TRON derivation path';

  @override
  String get legacyAddressMode => 'OmniVault legacy address mode (view only)';

  @override
  String get legacyAddressWarning =>
      'Reproduces the old address hash that included 0x04. Matching an old address does not recover control of its funds. These accounts can only display balances; sending, receiving requests and key export are unavailable.';

  @override
  String get legacyAddressBadge => 'Legacy hash error · view only';

  @override
  String get legacyAddressCannotSign =>
      'This address uses the old incorrect hash. The derived key controls a different standard address. Transfers and payment requests are unavailable.';

  @override
  String get legacyStandardAddresses =>
      'Standard addresses controlled by the derived keys';

  @override
  String get legacyCheckAddress => 'Old address to check (optional)';

  @override
  String get legacyCheck => 'Check old address and paths';

  @override
  String get legacyMatchStandard =>
      'A standard address matches. Use the matched path with legacy mode off to add the normal account.';

  @override
  String get legacyMatchHash =>
      'The old hash matches. This confirms the address-generation bug, not control of this address.';

  @override
  String get legacyMatchNone =>
      'No match in the supplied path or the three known historical branches. Verify the original phrase and xPub path.';

  @override
  String get legacyMatchedPath => 'Matched path';

  @override
  String get legacyUseMatchedPath => 'Use matched path';

  @override
  String get recoveryTitle => 'Address recovery';

  @override
  String get recoveryIntro =>
      'Generate and match addresses sequentially on this device, with pause and resume.';

  @override
  String get recoveryMnemonic => 'Recovery phrase';

  @override
  String get recoveryXpub => 'CHAIN_XPUB (optional, for verification)';

  @override
  String get recoveryPassphrase => 'BIP39 passphrase (optional)';

  @override
  String get recoveryTarget => 'Target address (TRON / EVM)';

  @override
  String get recoveryMode => 'Sequential search mode';

  @override
  String get recoveryAccountMode => 'Increment account number';

  @override
  String get recoveryIndexMode => 'Increment address index';

  @override
  String get recoveryAccountHint =>
      'Increment the account number from the start, checking common branches in order. The final index stays fixed.';

  @override
  String get recoveryIndexHint =>
      'Keep the base path fixed and increment the final address index from the start.';

  @override
  String get recoveryBasePath => 'Base derivation path';

  @override
  String get recoveryFixedIndex => 'Fixed final index';

  @override
  String get recoveryStart => 'Start number';

  @override
  String get recoveryEnd => 'End number';

  @override
  String get recoveryCpu => 'Compute load on one core';

  @override
  String get recoveryResources =>
      'One compute worker alternates work and rest. Unexpected memory growth pauses the search. Tasks and progress are encrypted on this device.';

  @override
  String get recoveryStandardOnly => 'Stop only on a standard address match';

  @override
  String get recoveryStartTask => 'Start new task';

  @override
  String get recoveryResume => 'Resume saved task';

  @override
  String get recoveryPause => 'Pause and save';

  @override
  String get recoveryNew => 'Clear form';

  @override
  String get recoveryHistory => 'Local task history';

  @override
  String get recoveryReady => 'Ready';

  @override
  String get recoveryRunning => 'Searching sequentially';

  @override
  String get recoveryPausing => 'Saving and pausing';

  @override
  String get recoveryPaused => 'Paused, ready to resume';

  @override
  String get recoveryStandardMatch => 'Standard address match';

  @override
  String get recoveryLegacyMatch => 'Legacy hash match only';

  @override
  String get recoveryExhausted => 'Configured range exhausted';

  @override
  String get recoveryError => 'Task stopped with an error';

  @override
  String get recoveryChecked => 'Candidates checked';

  @override
  String get recoveryNext => 'Next sequential number';

  @override
  String get recoveryCurrentPath => 'Last checked path';

  @override
  String get recoverySpeed => 'Candidates / second';

  @override
  String get recoveryStandardAddress => 'Standard address of the derived key';

  @override
  String get recoveryLegacyAddress => 'Legacy algorithm address';

  @override
  String get recoveryVerification => 'CHAIN_XPUB verification';

  @override
  String get recoveryXpubStandard =>
      'The configured xPub matches the standard target address at the verification index.';

  @override
  String get recoveryXpubLegacy =>
      'The configured xPub matches only the legacy incorrect hash at the verification index.';

  @override
  String get recoveryXpubNone =>
      'The configured xPub does not match the target at the current verification index.';

  @override
  String get recoveryOriginMismatch =>
      'The phrase does not match the xPub at the current base branch. This is not proof of a recovered key.';

  @override
  String get recoveryWarning =>
      'A legacy hash match identifies the original derived key, not control of the target address. Continued searching does not guarantee a match.';

  @override
  String get recoveryMatchHint =>
      'A standard match still requires checking on-chain permissions. This tool does not transfer funds automatically.';

  @override
  String get recoveryShow => 'Show sensitive information';

  @override
  String get recoveryHide => 'Hide sensitive information';

  @override
  String get recoveryPrivateKey => 'Matched derived private key';

  @override
  String get recoveryCopyKey => 'Copy derived private key';

  @override
  String get recoveryExport => 'Export matches and private keys';

  @override
  String get recoveryExported => 'Matches exported';

  @override
  String get recoveryStorageError =>
      'Cannot read or save encrypted tasks. Check secure storage on this device.';

  @override
  String get recoveryWorkerError =>
      'Search stopped. The most recently saved progress is retained.';

  @override
  String get recoveryInvalidXpub =>
      'Enter a valid extended public key (xPub), not an xPrv.';

  @override
  String get recoveryInvalidTarget =>
      'Invalid target address. Check the full address.';

  @override
  String get recoveryInvalidRange =>
      'Invalid range or load setting. Indices must be between 0 and 2147483647.';

  @override
  String get recoveryInvalidPath =>
      'Invalid base path. Use a full path such as m/44\'/60\'/0\'/0.';

  @override
  String get recoverySavedHint =>
      'Select a paused task to resume. Start a new task when changing search inputs; previous tasks and matches are retained.';

  @override
  String get omniAutoTitle => 'Health checks and automatic refill';

  @override
  String get omniAutoDescription =>
      'While the wallet is running, OmniVault policies determine when addresses are generated. The wallet verifies the local encrypted backup before uploading public addresses.';

  @override
  String get omniAutoUpdateBackup => 'Update backup';

  @override
  String omniAutoLastBackup(String time) {
    return 'Last verified backup $time';
  }

  @override
  String get omniAutoReselectDirectory => 'Reselect backup folder';

  @override
  String get omniAutoDirectoryUnavailable =>
      'The automatic backup folder is unavailable. Select it again to resume.';

  @override
  String get omniAutoSeedCreated =>
      'Generated the platform recovery phrase on this device.';

  @override
  String get omniAutoBackupVerified => 'Encrypted backup written and verified.';

  @override
  String get omniAutoBackupFallback =>
      'Using the wallet’s local backup folder. Backups will return to the selected folder when it becomes writable.';

  @override
  String get omniAutoSyncPending => 'Address refresh will retry automatically.';

  @override
  String get omniAutoKeychain =>
      'Only a derived backup encryption key is kept in this device’s secure storage. Your backup password is not saved. Keep the password to restore backups on another device.';

  @override
  String get omniAutoMonitoring => 'Health monitoring only';

  @override
  String get omniAutoEnabled => 'Automatic refill enabled';

  @override
  String get omniAutoReady => 'Wallet ready';

  @override
  String get omniAutoUnsupported =>
      'Update OmniVault to enable health and refill APIs.';

  @override
  String get omniAutoFailed =>
      'Health/refill check failed. Review the sync logs and backup folder.';

  @override
  String get omniAutoMonitoringOnly =>
      'This OmniVault server supports health monitoring only. Update the server to enable automatic refill.';

  @override
  String get omniAutoPoliciesDisabled =>
      'Automatic refill policies are disabled on the server for both chains.';

  @override
  String get omniAutoHealthScope =>
      'The health response belongs to another platform.';

  @override
  String get omniAutoHealthInventory =>
      'The server returned invalid inventory counts.';

  @override
  String get omniAutoHealthCapability =>
      'The server returned invalid refill capability or lease information.';

  @override
  String get omniAutoHealthPolicy =>
      'The server returned an invalid chain refill policy.';

  @override
  String get omniAutoHealthHeartbeat =>
      'The server returned an invalid health acknowledgement.';

  @override
  String get omniAutoChainPolicyDisabled =>
      'The server\'s refill policy for this chain is disabled.';

  @override
  String get omniAutoChainNotRequired =>
      'Automatic refill is disabled or this platform does not require this chain.';

  @override
  String get omniAutoLeaseBusy => 'Another device holds the refill lease.';

  @override
  String get omniAutoWalletNotReady =>
      'The server considers the wallet unavailable for refill.';

  @override
  String get omniAutoStockHealthy =>
      'Available inventory meets the refill threshold.';

  @override
  String get omniAutoTargetReached => 'Inventory reached the refill target.';

  @override
  String get omniAutoLastCheck => 'Last check';

  @override
  String get omniAutoDirectory => 'Automatic backup folder';

  @override
  String get omniAutoConfigure => 'Enable automatic refill';

  @override
  String get omniAutoDisable => 'Disable automatic refill';

  @override
  String get omniAutoCheck => 'Check now';

  @override
  String get omniAutoAbandoned => 'Task ended';

  @override
  String fundsText(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'sweepAllSources': 'All sources',
      'sweepCustomSources': 'Custom scope',
      'sweepOmniPlatforms': 'Omni platforms',
      'sweepImportTags': 'Import labels',
      'sweepSourceSearch': 'Search wallets or platforms',
      'sweepPlatformPolicyNote':
          'Omni addresses follow their enabled collection policies.',
      'sweep_sources_required':
          'Select at least one wallet, platform, or import label.',
      'sweepsHome': 'Sweeps',
      'newSweep': 'New sweep',
      'sweepHistory': 'Task history',
      'sweepSchedules': 'Recurring schedules',
      'recurringSweep': 'Recurring sweep',
      'sweepSchedulePreset': 'Schedule preset',
      'sweep_weekly': 'Weekly',
      'sweep_monthly': 'Monthly',
      'sweep_threshold': 'Balance threshold',
      'recurringNote':
          'The schedule runs while the wallet is open and unlocked.',
      'thresholdNote':
          'Checks every five minutes while unlocked. Each selected asset triggers when its combined available balance crosses its threshold.',
      'sweepAssets': 'Select currencies',
      'sweepThreshold': 'Balance threshold',
      'sweepRunFeeCap': 'Fee limit per run',
      'reviewSchedule': 'Review recurring sweep',
      'sweepNextRun': 'Next check',
      'recurringAuthorizationNote':
          'This authorizes future runs for the listed currencies, recipient addresses and current source accounts while the wallet is unlocked.',
      'noSweepSchedules': 'No recurring schedules yet.',
      'noSweepHistory': 'No sweep tasks yet.',
      'sweep_assets_required': 'Select at least one supported currency.',
      'sweep_threshold_required':
          'Enter a positive threshold for each selected currency.',
      'recurring_paused': 'Recurring sweep paused',
      'recurring_unavailable': 'Recurring sweeps require wallet protection.',
      'monitorSection': 'Balance monitoring',
      'filters': 'Filters',
      'filtersActive': 'Filters active',
      'automationSection': 'Automatic sweeps',
      'oneTimeSweep': 'One-time sweep',
      'sweepScope': 'Source addresses',
      'allWalletAddresses': 'All wallet addresses (including imports)',
      'selectedWalletAddresses': 'Selected wallet addresses',
      'sweepPreset': 'Sweep preset',
      'allAssets': 'All supported assets',
      'tokensOnly': 'Tokens only',
      'feeCapPerTransfer': 'Fee limit per asset transfer',
      'oneTimeNote':
          'Enter a destination for each network you want to sweep. Leave a destination blank to omit that network. All wallet addresses includes wallets created on this device and imported wallets. The preview checks native coins and known tokens on-chain and shows planned gas top-ups. Transfers require your confirmation.',
      'gasWallet': 'Internal gas wallet',
      'generateGasWallet': 'Generate gas wallet',
      'replaceGasWallet': 'Replace gas wallet',
      'generateGasWalletNote':
          'Back up the private key, then confirm to use this address as the internal gas wallet for this network.',
      'replaceGasWalletNote':
          'Back up the private key, then confirm to replace the internal gas wallet for this network. The new wallet uses the existing top-up limits.',
      'saveGasWallet': 'Save and set as gas wallet',
      'gasWalletOff': 'Gas top-ups off',
      'gasWalletNote':
          'Choose a locally signable wallet on this network to fund token sweeps. One-time sweeps skip it as a source address.',
      'noGasWalletCandidates':
          'Generate or import a wallet you can sign with on this network to use it for gas top-ups.',
      'gasTopUpCap': 'Top-up limit per source address',
      'invalid_gas_limits':
          'Enter a positive top-up limit and a daily limit at least as large.',
      'gas_wallet_changed':
          'The internal gas wallet settings changed. Restore the settings to resume this task, or create a new preview.',
      'sweep_target_required': 'Enter a destination for at least one network.',
      'no_sweep_wallets':
          'There are no wallet addresses in this scope for the selected networks.',
      'sweep_fee_wallet': 'Reserved for gas or network resources.',
      'sweep_native_retained':
          'Native funds are kept for tokens that could not be swept.',
      'sweepAddressCount': 'Addresses with transfers',
      'oneTimeGasWallet': 'Gas wallets for one-time sweeps',
      'sweep_managed_source': 'Use the platform sweep for this Omni address.',
      'title': 'Fund supervision',
      'funds': 'Funds',
      'policies': 'Sweep policies',
      'tasks': 'Sweep tasks',
      'resources': 'Fees and resources',
      'refresh': 'Refresh sources',
      'scan': 'Scan balances',
      'selectPage': 'Select page',
      'selectAll': 'Select filtered results',
      'clear': 'Clear selection',
      'classify': 'Classify and reserve',
      'preview': 'Preview sweep',
      'project': 'Project',
      'platform': 'Platform',
      'purpose': 'Address purpose',
      'chain': 'Chain',
      'asset': 'Asset',
      'all': 'All',
      'search': 'Search address, name, ownership',
      'unknown': 'Not queried',
      'stale': 'Stale or failed query',
      'signable': 'Local signing available',
      'watchOnly': 'Monitoring only',
      'conflict': 'Conflicting ownership',
      'empty': 'No records',
      'save': 'Save',
      'cancel': 'Cancel',
      'close': 'Close',
      'add': 'Add',
      'edit': 'Edit',
      'enabled': 'Enabled',
      'disabled': 'Disabled',
      'name': 'Name',
      'priority': 'Priority (higher wins)',
      'recipient': 'Sweep destination',
      'minimum': 'Minimum amount',
      'retain': 'Retained amount',
      'maximum': 'Per-transfer cap (0 for no cap)',
      'feeCap': 'Operation cost cap (native coin)',
      'topUpCap': 'Top-up cap per address (native coin)',
      'dailyCap': 'Daily top-up and rental cap (native coin)',
      'delegationCap': 'Delegated stake cap (TRX)',
      'feeAccount': 'Fee wallet',
      'resourceAccount': 'Resource wallet',
      'provider': 'Rental provider',
      'resourceOrder': 'Resource preference',
      'any': 'Any',
      'frozen': 'Frozen, outgoing transfers blocked',
      'reserved': 'Reserved amount',
      'updateReserve': 'Update reserves for selected assets',
      'newProject': 'New local project',
      'monitor': 'Enable scanning while app is running',
      'interval': 'Scan interval (seconds, minimum 30)',
      'monitorNote':
          'Monitoring stops when the app exits. Balance changes are not a full transaction ledger.',
      'release': 'Release order and exceptional addresses for this batch',
      'releaseReason': 'Release reason',
      'confirm': 'Confirm and execute',
      'skipped': 'Skipped reason',
      'amount': 'Amount',
      'fee': 'Estimated fee cap',
      'continue': 'Continue remaining steps',
      'pause': 'Pause subsequent steps',
      'cancelTask': 'Cancel unstarted steps',
      'hash': 'Transaction hash',
      'providerConfig': 'HTTP/JSON configuration',
      'apiKey': 'API key (blank keeps existing)',
      'providerNote':
          'Configure quote, create and query mappings. Keys stay in local secure storage. Special signing protocols require a dedicated adapter.',
      'resourceNote':
          'Resource wallets need an existing Stake 2.0 stake. Reclamation is tracked as a separate step.',
      'previewNote':
          'Approval covers top-ups, resources, sweeps and reclamation. Steps pause if approved caps are exceeded.',
      'noSteps': 'No executable steps. Review the skipped reasons.',
      'saved': 'Saved',
      'error': 'Operation failed. Check configuration or RPC and retry.',
      'purpose_unclassified': 'Unclassified',
      'purpose_wallet': 'Personal wallet',
      'purpose_userDeposit': 'User deposit',
      'purpose_orderDeposit': 'Order deposit',
      'purpose_treasury': 'Treasury',
      'purpose_fee': 'Fee wallet',
      'purpose_resource': 'Resource wallet',
      'state_preview': 'Preview',
      'state_approved': 'Approved',
      'state_ready': 'Ready',
      'state_running': 'Running',
      'state_waiting': 'Waiting for confirmation',
      'state_paused': 'Paused',
      'state_signed': 'Signed',
      'state_pending': 'Pending confirmation',
      'state_uncertain': 'Outcome uncertain',
      'state_confirmed': 'Confirmed',
      'state_completed': 'Completed',
      'state_failed': 'Failed',
      'state_cancelled': 'Cancelled',
      'kind_transfer': 'Sweep transfer',
      'kind_topup': 'Fee top-up',
      'kind_delegate': 'Delegate resources',
      'kind_reclaim': 'Reclaim resources',
      'kind_rentOrder': 'Create rental order',
      'kind_rentalPayment': 'Pay rental order',
      'kind_rentWait': 'Wait for resources',
      'unclassified': 'Set project, platform and purpose first',
      'binding_conflict': 'Resolve ownership first',
      'policy_conflict': 'Matching policies have equal priority',
      'no_policy': 'No enabled matching policy',
      'cannot_sign': 'No local signing key available',
      'key_mismatch': 'Key does not match address',
      'release_required': 'Manual release and reason required',
      'below_minimum': 'Available amount is below threshold',
      'source_busy': 'Address has a pending transaction or batch',
      'invalid_sponsor': 'Fee or resource wallet is unavailable',
      'sponsor_insufficient': 'Sponsor balance is insufficient',
      'resource_insufficient': 'Insufficient resources',
      'resource_unavailable': 'Resource parameters unavailable',
      'fee_wallet_required': 'Configure a fee wallet',
      'fee_cap': 'Cost cap exceeded',
      'topup_cap': 'Top-up cap exceeded',
      'daily_cap': 'Daily spending cap exceeded',
      'fee_changed': 'Fee exceeds approved cap',
      'balance_changed': 'Balance or reserves changed',
      'binding_changed': 'Ownership, freeze or source changed',
      'policy_changed': 'Policy changed. Create a new preview',
      'preview_expired': 'Preview expired. Create it again',
      'provider_unconfigured': 'Rental provider is not configured',
      'provider_unavailable': 'Rental API unavailable; verify the outcome',
      'provider_response': 'Invalid rental response',
      'provider_quote': 'Quote or payment address validation failed',
      'provider_order_uncertain': 'Order uncertain. Verify the original order',
      'provider_order_changed': 'Order price or payment address changed',
      'quote_expired': 'Rental quote expired',
      'resource_not_received': 'Resources not yet available on chain',
      'delegation_changed': 'Delegation changed',
      'receipt_mismatch':
          'On-chain transfer does not match the plan; review required',
      'self_transfer': 'Destination equals source',
      'project_required': 'Project name is required',
      'invalid_policy': 'Check policy amounts and configuration',
      'invalid_provider': 'Check provider configuration and mappings',
      'daily_cap_required': 'Set a daily spending cap',
      'activation_required': 'Activate the TRON account first',
      'invalid_interval': 'Interval must be 30–86400 seconds',
      'query_failed': 'Balance or fee query failed',
      'operation_failed': 'Operation failed. Check RPC and task',
      'source_missing': 'Source account no longer exists',
      'busy': 'Another operation is in progress',
      'batch_state': 'This task cannot execute in its current state',
      'journal_corrupt':
          'Task journal is incomplete. Preserve data and investigate',
      'key_header_only': 'API key must be configured in request headers',
      'provider_template': 'Unsupported API template parameter',
      'invalid_resource': 'Invalid resource type or stake amount',
      'unsupported_chain': 'This release supports BSC and TRON',
      'estimatedFee': 'Estimated consumption',
      'actualFee': 'Confirmed fee',
      'totalFee': 'Total cost cap',
      'tronBudgetNote':
          'TRON Energy limits include delegated resources and possible TRX burn. Cost caps cover the worst case if resources become unavailable.',
      'singleTransfer': 'Single transfer',
      'rebroadcast': 'Rebroadcast original transaction',
      'order_own_rental_burn': 'Own resources → rental → TRX',
      'order_rental_own_burn': 'Rental → own resources → TRX',
      'order_own_burn': 'Own resources → TRX',
      'order_rental_burn': 'Rental → TRX',
      'order_own_rental': 'Own resources → rental',
      'order_own': 'Use own resources',
      'order_rental': 'Use rented resources',
      'order_burn': 'Use TRX',
      'order_': 'Do not acquire resources',
      'rentalOrderId': 'Provider order ID',
      'rentalRequestId': 'Rental request ID',
      'resolveRental': 'Resolve rental order',
      'knownOrder': 'Use a verified order ID',
      'verifiedFailure': 'Verified that the order failed',
      'resolveRentalNote':
          'Record the provider result and a reason. This updates the task only. Continue the task separately to query the order or stop its dependent steps.',
      'manual_reason_required': 'Record the reason for the manual decision',
      'manual_failed': 'Order marked failed after manual verification',
      'omni_source_required':
          'Only verified native Omni address-pool records can be collected',
      'autoEnable': 'Enable automatic collection',
      'autoDisable': 'Disable automatic collection',
      'autoEnabled': 'Automatic collection',
      'autoAmountCap': 'Daily collection cap',
      'autoFees': 'System GAS account',
      'autoPause': 'Pause automatic collection',
      'autoResume': 'Resume automatic collection',
      'autoForeground':
          'Requires a running unlocked wallet unless this rule has a macOS background grant',
      'autoScopeHint':
          'Use an enabled Omni user-deposit policy with a fixed platform, amount caps and the system GAS account. Preview is read-only.',
      'automatic_rule_invalid':
          'Check the scope, amount caps, system GAS account and rental reconciliation settings.',
      'automatic_paused': 'Automatic collection paused',
      'background_scope': 'Background authorization or source is unavailable',
      'background_dedicated_sponsor':
          'Configure a separately keyed, chain-specific fee or resource wallet',
      'background_owned': 'The background service owns this job',
      'background_paused': 'Background execution is paused',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniS3Center => 'Backup Center';

  @override
  String get omniS3Destination => 'S3 backup destination';

  @override
  String get omniS3SetupHelp =>
      'Use an existing bucket. For a local S3 service, enter the loopback IP and S3 port. Other hosts require HTTPS.';

  @override
  String get omniS3Endpoint => 'S3 endpoint';

  @override
  String get omniS3Bucket => 'Bucket';

  @override
  String get omniS3Prefix => 'Object prefix';

  @override
  String get omniS3Region => 'Signing region';

  @override
  String get omniS3AccessKey => 'Access key ID';

  @override
  String get omniS3SecretKey => 'Secret access key';

  @override
  String get omniS3RecoveryKey => 'Backup recovery key';

  @override
  String get omniS3SaveKey =>
      'Save this recovery key outside this device. You will need it to restore S3 backups.';

  @override
  String get omniS3KeySaved => 'I saved the recovery key';

  @override
  String get omniS3Connect => 'Verify and save connection';

  @override
  String get omniS3CreateKey => 'Create recovery key and enable backup';

  @override
  String get omniS3RestoreOnly => 'Connect for recovery only';

  @override
  String get omniS3Configure => 'Edit S3 connection';

  @override
  String get omniS3Connected => 'S3 connection verified';

  @override
  String get omniS3Local => 'Local S3 on this device';

  @override
  String get omniS3Remote => 'S3 over HTTPS';

  @override
  String get omniS3Automatic =>
      'With S3 connected, automatic replenishment verifies both the local backup file and its additional S3 copy before uploading public addresses.';

  @override
  String get omniS3Verified => 'S3 backup read back and verified';

  @override
  String get omniS3Pending => 'S3 backup awaiting verification';

  @override
  String get omniS3Restore => 'Restore platform from S3';

  @override
  String get omniS3Platform => 'Platform';

  @override
  String get omniS3NoPlatforms =>
      'Connect to OmniVault to load the platform list.';

  @override
  String get omniS3ExistingWallet =>
      'This platform already has a local wallet. Choose an empty platform to restore.';

  @override
  String get omniS3FindVersions => 'Find backup versions';

  @override
  String get omniS3NoVersions =>
      'No completed backup was found for this platform.';

  @override
  String get omniS3Restored =>
      'Platform restored. Review the restored batches and enable automatic replenishment when ready.';

  @override
  String get omniS3SettingsError =>
      'Check the S3 connection settings. Use HTTPS or a loopback IP for local HTTP.';

  @override
  String get omniS3AccessError =>
      'S3 denied access. Check the credentials and bucket permissions.';

  @override
  String get omniS3Unavailable =>
      'S3 did not respond successfully. Check the endpoint and retry.';

  @override
  String get omniS3Invalid =>
      'S3 backup verification failed. Check the backup or try an earlier version.';

  @override
  String get omniS3RecoveryError =>
      'No backup matches this recovery key and platform. Only empty platforms can be restored.';

  @override
  String get omniS3Timeout =>
      'S3 did not respond in time. The backup is still pending.';

  @override
  String get omniS3Started => 'Started S3 snapshot verification';

  @override
  String get omniS3CiphertextVerified =>
      'S3 ciphertext verified. Checking the completion marker.';

  @override
  String get omniAutoSetLocalBackup => 'Set up local backup';

  @override
  String get omniAutoLocalBackupRequired =>
      'Set a password and a writable local backup folder before enabling automatic replenishment.';

  @override
  String get omniAutoPausedForLocalBackup =>
      'Automatic replenishment paused pending local backup setup';

  @override
  String get omniConnectionHistoryAccess =>
      'The old backup folder cannot be read yet. The wallet will retry automatically.';

  @override
  String get omniConnectionUseKey => 'Use an existing recovery key';

  @override
  String get omniConnectionManagement => 'Backup and automation';

  @override
  String get omniConnectionScopeHint =>
      'Applies to every current and future platform on this connection.';

  @override
  String get omniConnectionSaveEnable => 'Save and enable automation';

  @override
  String get omniConnectionSave => 'Save backup settings';

  @override
  String get omniConnectionPause => 'Pause automation';

  @override
  String get omniConnectionDefaultFolder => 'Use default folder';

  @override
  String get omniConnectionLocalFolder => 'Local encrypted backups';

  @override
  String get omniConnectionS3Optional => 'Add S3 backup (optional)';

  @override
  String get omniConnectionLocalPassword =>
      'Set a backup password once to restore these files on another device.';

  @override
  String get omniConnectionUsesS3Key =>
      'Use your saved S3 recovery key to restore these local files.';

  @override
  String get omniConnectionVerified => 'Backed up';

  @override
  String get omniConnectionPending => 'Pending backup';

  @override
  String get omniConnectionHistory => 'Back up existing data';

  @override
  String get omniConnectionHistoryFolder => 'Add an old backup folder';

  @override
  String get omniConnectionHistoryPassword =>
      'Unlock old files with their original backup password.';

  @override
  String get omniConnectionHistoryConflict =>
      'Multiple backup histories exist. Select the one to restore.';

  @override
  String get omniConnectionUnlock => 'Unlock existing S3 backups';

  @override
  String get omniConnectionNeedsKey =>
      'Enter the original S3 recovery key for this connection.';

  @override
  String get omniConnectionReadOnly =>
      'Enable writes to S3 to use it for automatic backup.';

  @override
  String get omniConnectionMissingSeed => 'No matching local mnemonic';

  @override
  String get omniConnectionRestored => 'Restored verified wallet history';

  @override
  String get omniConnectionManaged => 'Automation enabled';

  @override
  String get omniConnectionManualRecovery => 'Restore a specific backup';

  @override
  String get omniConnectionArchiveDone => 'Backup folder checked';

  @override
  String get omniConnectionRecoveryReady => 'Backup keys verified';

  @override
  String get omniConnectionS3Backfill =>
      'Existing wallet history is copied automatically after S3 connects.';

  @override
  String get omniConnectionBackupSource => 'Old backup files';

  @override
  String get omniConnectionActiveHint =>
      'Verified backups protect each batch before public addresses are uploaded.';

  @override
  String get omniDeviceBusiness => 'Platform operations';

  @override
  String get omniDevicePlatformInfo => 'Platform details';

  @override
  String get omniDeviceDeposits => 'Deposits';

  @override
  String get omniDeviceCallbacks => 'Callback logs';

  @override
  String get omniDeviceRetry => 'Resend callback';

  @override
  String get omniDeviceResume => 'Continue previous request';

  @override
  String get omniDeviceResumeHint =>
      'The wallet will use the original request key. OmniVault returns the previous result if it already processed this request.';

  @override
  String get omniDeviceRetryHint =>
      'OmniVault will send the deposit notification to this platform again.';

  @override
  String get omniDeviceNoGrants =>
      'Enable the required permissions for this wallet in OmniVault under System settings → External devices. They appear here automatically.';

  @override
  String get omniDeviceDepositMissing =>
      'OmniVault could not find this deposit for the selected platform.';

  @override
  String get omniDeviceCallbackConflict =>
      'OmniVault reported that this request key belongs to another operation. Check the upstream access log.';

  @override
  String get omniDeviceUncertain =>
      'Delivery is unconfirmed. Check the callback logs. Continuing this request reuses its original key.';

  @override
  String get omniDeviceAwaitingPreparation =>
      'Ready for a preparation request from OmniVault. Scheduled replenishment is off.';

  @override
  String get omniDeviceTxHash => 'Transaction hash';

  @override
  String get omniDeviceFilters => 'More filters';

  @override
  String get omniDeviceSearch => 'Search';

  @override
  String get omniDeviceAddressMode => 'Address mode';

  @override
  String get omniDeviceNoRecords => 'No matching records';

  @override
  String get omniDeviceConfirmations => 'Confirmations';

  @override
  String get omniDeviceCallback => 'Callback';

  @override
  String omniDeviceStatus(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'enabled': 'Enabled',
      'disabled': 'Disabled',
      'paused': 'Business paused',
      'all': 'All statuses',
      'detected': 'Detected',
      'confirming': 'Confirming',
      'success': 'Success',
      'failed': 'Failed',
      'delivered': 'Callback delivered',
      'pending': 'Pending',
      'no_url': 'No callback URL',
      'suppressed': 'Suppressed',
      'address_pool': 'Address pool',
      'legacy_hd': 'Legacy wallet',
      'other': '—',
    });
    return '$_temp0';
  }

  @override
  String get omniPoolCheckPending => 'Check pending uploads';

  @override
  String omniPoolUploadCheckResult(int confirmed, int ready, int needsBackup) {
    return 'Confirmed: $confirmed · Ready to upload: $ready · Needs backup: $needsBackup';
  }

  @override
  String omniPoolNextIndex(int index) {
    return 'Next derivation index: $index';
  }

  @override
  String omniPoolIndexRange(int start, int end) {
    return 'Derivation indices: $start–$end';
  }
}
