import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @securityVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get securityVerify;

  /// No description provided for @walletAddressChecked.
  ///
  /// In en, this message translates to:
  /// **'Balance checked'**
  String get walletAddressChecked;

  /// No description provided for @walletRevealPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'View private key'**
  String get walletRevealPrivateKey;

  /// No description provided for @walletSecretHidden.
  ///
  /// In en, this message translates to:
  /// **'Secret hidden'**
  String get walletSecretHidden;

  /// No description provided for @walletShowSecret.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get walletShowSecret;

  /// No description provided for @walletHideSecret.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get walletHideSecret;

  /// No description provided for @walletCopyPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Copy private key'**
  String get walletCopyPrivateKey;

  /// No description provided for @walletPrivateKeyCopied.
  ///
  /// In en, this message translates to:
  /// **'Private key copied'**
  String get walletPrivateKeyCopied;

  /// No description provided for @walletSecretCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy. Try again.'**
  String get walletSecretCopyFailed;

  /// No description provided for @activityStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get activityStatus;

  /// No description provided for @securityLegacyCopies.
  ///
  /// In en, this message translates to:
  /// **'Some historical keychain items still exist. Unlocking the wallet will retry cleanup.'**
  String get securityLegacyCopies;

  /// No description provided for @securityPassword.
  ///
  /// In en, this message translates to:
  /// **'Wallet password'**
  String get securityPassword;

  /// No description provided for @securityCreatePassword.
  ///
  /// In en, this message translates to:
  /// **'Set wallet password'**
  String get securityCreatePassword;

  /// No description provided for @securityConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get securityConfirmPassword;

  /// No description provided for @securityLocked.
  ///
  /// In en, this message translates to:
  /// **'Wallet locked'**
  String get securityLocked;

  /// No description provided for @securityUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get securityUnlock;

  /// No description provided for @securityUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your wallet password to access your accounts.'**
  String get securityUnlockHint;

  /// No description provided for @securitySetupHint.
  ///
  /// In en, this message translates to:
  /// **'Use 12–256 characters. Keep your recovery phrases, keys and Omni backup credentials offline so you can restore access if you forget this password.'**
  String get securitySetupHint;

  /// No description provided for @securityWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect wallet password.'**
  String get securityWrongPassword;

  /// No description provided for @securityPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Use 12–256 characters for your wallet password.'**
  String get securityPasswordLength;

  /// No description provided for @securityPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get securityPasswordMismatch;

  /// No description provided for @securityInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The verification code is invalid.'**
  String get securityInvalidCode;

  /// No description provided for @securityUsedCode.
  ///
  /// In en, this message translates to:
  /// **'Wait for a fresh code in your authenticator.'**
  String get securityUsedCode;

  /// No description provided for @securityRetry.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get securityRetry;

  /// No description provided for @securityStorageError.
  ///
  /// In en, this message translates to:
  /// **'Wallet protection could not be saved or read. Check secure storage and try again.'**
  String get securityStorageError;

  /// No description provided for @securityCode.
  ///
  /// In en, this message translates to:
  /// **'Authenticator code'**
  String get securityCode;

  /// No description provided for @securityNewCode.
  ///
  /// In en, this message translates to:
  /// **'Code from the new authenticator'**
  String get securityNewCode;

  /// No description provided for @securityScanFactor.
  ///
  /// In en, this message translates to:
  /// **'Scan with Google Authenticator or enter the setup key, then verify with its six-digit code.'**
  String get securityScanFactor;

  /// No description provided for @securityBindFactor.
  ///
  /// In en, this message translates to:
  /// **'Set up an authenticator'**
  String get securityBindFactor;

  /// No description provided for @securityReplaceFactor.
  ///
  /// In en, this message translates to:
  /// **'Replace authenticator'**
  String get securityReplaceFactor;

  /// No description provided for @securityRecoveryCodes.
  ///
  /// In en, this message translates to:
  /// **'Recovery codes'**
  String get securityRecoveryCodes;

  /// No description provided for @securitySaveCodes.
  ///
  /// In en, this message translates to:
  /// **'Keep these recovery codes offline. You can use a code with your wallet password to replace a lost authenticator.'**
  String get securitySaveCodes;

  /// No description provided for @securityCodesSaved.
  ///
  /// In en, this message translates to:
  /// **'Codes saved'**
  String get securityCodesSaved;

  /// No description provided for @securityConfirmSensitive.
  ///
  /// In en, this message translates to:
  /// **'Verify sensitive operation'**
  String get securityConfirmSensitive;

  /// No description provided for @securityConfirmTransfer.
  ///
  /// In en, this message translates to:
  /// **'Authorize transfer'**
  String get securityConfirmTransfer;

  /// No description provided for @securityChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change wallet password'**
  String get securityChangePassword;

  /// No description provided for @securityAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock'**
  String get securityAutoLock;

  /// No description provided for @securityAutoLockHint.
  ///
  /// In en, this message translates to:
  /// **'After the selected period of inactivity, enter your wallet password to unlock.'**
  String get securityAutoLockHint;

  /// No description provided for @securityAutoLockMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, one{1 minute} other{{minutes} minutes}}'**
  String securityAutoLockMinutes(int minutes);

  /// No description provided for @securityAutoLockOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get securityAutoLockOff;

  /// No description provided for @securityNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New wallet password'**
  String get securityNewPassword;

  /// No description provided for @securityFactorEnabled.
  ///
  /// In en, this message translates to:
  /// **'Authenticator is enabled'**
  String get securityFactorEnabled;

  /// No description provided for @securityFactorHint.
  ///
  /// In en, this message translates to:
  /// **'Required for key export and batch collection'**
  String get securityFactorHint;

  /// No description provided for @securityRecoverFactor.
  ///
  /// In en, this message translates to:
  /// **'Recover access to authenticator'**
  String get securityRecoverFactor;

  /// No description provided for @securityRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get securityRecoveryCode;

  /// No description provided for @securityShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get securityShowPassword;

  /// No description provided for @securityHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get securityHidePassword;

  /// No description provided for @omniLockSettings.
  ///
  /// In en, this message translates to:
  /// **'Omni on the lock screen'**
  String get omniLockSettings;

  /// No description provided for @omniLockShowStatus.
  ///
  /// In en, this message translates to:
  /// **'Show Omni status while locked'**
  String get omniLockShowStatus;

  /// No description provided for @omniLockShowHint.
  ///
  /// In en, this message translates to:
  /// **'Shows only the status of each job type. The pause controls are always available.'**
  String get omniLockShowHint;

  /// No description provided for @omniLockStatusShown.
  ///
  /// In en, this message translates to:
  /// **'Status shown'**
  String get omniLockStatusShown;

  /// No description provided for @omniLockStatusHidden.
  ///
  /// In en, this message translates to:
  /// **'Status hidden'**
  String get omniLockStatusHidden;

  /// No description provided for @omniLockControls.
  ///
  /// In en, this message translates to:
  /// **'Omni status'**
  String get omniLockControls;

  /// No description provided for @omniGuideRefillNext.
  ///
  /// In en, this message translates to:
  /// **'Select a platform in Omni, then choose Background refill.'**
  String get omniGuideRefillNext;

  /// No description provided for @omniGuideSweepNext.
  ///
  /// In en, this message translates to:
  /// **'Choose an enabled rule and click its desktop icon.'**
  String get omniGuideSweepNext;

  /// No description provided for @omniGuideHidden.
  ///
  /// In en, this message translates to:
  /// **'To set up background work, unlock the wallet and choose the platform or collection rule.'**
  String get omniGuideHidden;

  /// No description provided for @omniGuideApproval.
  ///
  /// In en, this message translates to:
  /// **'Needs macOS permission'**
  String get omniGuideApproval;

  /// No description provided for @omniGuideAllowInSettings.
  ///
  /// In en, this message translates to:
  /// **'Allow Asterkeel Wallet in Login Items & Extensions.'**
  String get omniGuideAllowInSettings;

  /// No description provided for @omniGuideOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'System Settings'**
  String get omniGuideOpenSettings;

  /// No description provided for @omniGuideUnlockSetup.
  ///
  /// In en, this message translates to:
  /// **'Unlock to set up'**
  String get omniGuideUnlockSetup;

  /// No description provided for @omniGuideUnlockResume.
  ///
  /// In en, this message translates to:
  /// **'Unlock to resume'**
  String get omniGuideUnlockResume;

  /// No description provided for @omniGuideResume.
  ///
  /// In en, this message translates to:
  /// **'Paused. Verify your identity to resume.'**
  String get omniGuideResume;

  /// No description provided for @omniGuideSettingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open System Settings.'**
  String get omniGuideSettingsFailed;

  /// No description provided for @omniActivityConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get omniActivityConnection;

  /// No description provided for @omniActivityCurrentTask.
  ///
  /// In en, this message translates to:
  /// **'Current task'**
  String get omniActivityCurrentTask;

  /// No description provided for @omniActivityNoConnectionRecord.
  ///
  /// In en, this message translates to:
  /// **'No connection check recorded'**
  String get omniActivityNoConnectionRecord;

  /// No description provided for @omniActivityNoConnections.
  ///
  /// In en, this message translates to:
  /// **'No connection configured'**
  String get omniActivityNoConnections;

  /// No description provided for @omniActivityNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first check'**
  String get omniActivityNotChecked;

  /// No description provided for @omniActivityConnected.
  ///
  /// In en, this message translates to:
  /// **'{connected}/{total} passed the connection check'**
  String omniActivityConnected(int connected, int total);

  /// No description provided for @omniActivityLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked at {time}'**
  String omniActivityLastChecked(String time);

  /// No description provided for @omniActivityStarted.
  ///
  /// In en, this message translates to:
  /// **'Started at {time}'**
  String omniActivityStarted(String time);

  /// No description provided for @omniActivityIdle.
  ///
  /// In en, this message translates to:
  /// **'No job running'**
  String get omniActivityIdle;

  /// No description provided for @omniActivityUnknown.
  ///
  /// In en, this message translates to:
  /// **'No live task status'**
  String get omniActivityUnknown;

  /// No description provided for @omniActivityCheckingInventory.
  ///
  /// In en, this message translates to:
  /// **'Checking inventory'**
  String get omniActivityCheckingInventory;

  /// No description provided for @omniActivitySyncingAddresses.
  ///
  /// In en, this message translates to:
  /// **'Syncing addresses'**
  String get omniActivitySyncingAddresses;

  /// No description provided for @omniActivityRefilling.
  ///
  /// In en, this message translates to:
  /// **'Refilling addresses'**
  String get omniActivityRefilling;

  /// No description provided for @omniActivityReconciling.
  ///
  /// In en, this message translates to:
  /// **'Reconciling collection records'**
  String get omniActivityReconciling;

  /// No description provided for @omniActivityCheckingCollection.
  ///
  /// In en, this message translates to:
  /// **'Checking collection rules'**
  String get omniActivityCheckingCollection;

  /// No description provided for @omniActivityCollecting.
  ///
  /// In en, this message translates to:
  /// **'Executing collection steps'**
  String get omniActivityCollecting;

  /// No description provided for @omniLockPauseAction.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get omniLockPauseAction;

  /// No description provided for @omniLockRefill.
  ///
  /// In en, this message translates to:
  /// **'Sync and refill'**
  String get omniLockRefill;

  /// No description provided for @omniLockSweep.
  ///
  /// In en, this message translates to:
  /// **'Automatic collection'**
  String get omniLockSweep;

  /// No description provided for @omniLockOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get omniLockOff;

  /// No description provided for @omniLockOnline.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get omniLockOnline;

  /// No description provided for @omniLockWaiting.
  ///
  /// In en, this message translates to:
  /// **'Background service is not responding yet'**
  String get omniLockWaiting;

  /// No description provided for @omniLockPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get omniLockPaused;

  /// No description provided for @omniLockUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unavailable'**
  String get omniLockUnknown;

  /// No description provided for @omniLockPauseRefill.
  ///
  /// In en, this message translates to:
  /// **'Pause sync and refill'**
  String get omniLockPauseRefill;

  /// No description provided for @omniLockPauseSweep.
  ///
  /// In en, this message translates to:
  /// **'Pause automatic collection'**
  String get omniLockPauseSweep;

  /// No description provided for @omniLockPauseHint.
  ///
  /// In en, this message translates to:
  /// **'Pauses new work. Submitted orders and transfers can still be checked. Unlock to resume in Settings.'**
  String get omniLockPauseHint;

  /// No description provided for @omniLockPauseDone.
  ///
  /// In en, this message translates to:
  /// **'Paused {job}.'**
  String omniLockPauseDone(String job);

  /// No description provided for @omniLockPauseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pause the job. Try again.'**
  String get omniLockPauseFailed;

  /// No description provided for @omniLockResume.
  ///
  /// In en, this message translates to:
  /// **'Resume all paused Omni jobs'**
  String get omniLockResume;

  /// No description provided for @omniLockNoPauses.
  ///
  /// In en, this message translates to:
  /// **'No Omni jobs are paused.'**
  String get omniLockNoPauses;

  /// No description provided for @securityLock.
  ///
  /// In en, this message translates to:
  /// **'Lock wallet'**
  String get securityLock;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @walletAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get walletAccountsTitle;

  /// No description provided for @walletReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive funds'**
  String get walletReceive;

  /// No description provided for @omniCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect funds'**
  String get omniCollect;

  /// No description provided for @omniRemoveEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Delete environment'**
  String get omniRemoveEnvironment;

  /// No description provided for @omniRemovePlatform.
  ///
  /// In en, this message translates to:
  /// **'Delete platform'**
  String get omniRemovePlatform;

  /// No description provided for @omniRemoveLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Delete this scope and its local address pool from this wallet. On-chain funds and Omni server records remain.'**
  String get omniRemoveLocalOnly;

  /// No description provided for @omniRemovePlatformCount.
  ///
  /// In en, this message translates to:
  /// **'Platforms affected: {count}'**
  String omniRemovePlatformCount(int count);

  /// No description provided for @omniRemoveAssetCount.
  ///
  /// In en, this message translates to:
  /// **'This wallet generated {addresses} addresses from {seeds} recovery phrases.'**
  String omniRemoveAssetCount(int addresses, int seeds);

  /// No description provided for @omniRemoveKeepAssets.
  ///
  /// In en, this message translates to:
  /// **'Keep assets with an encrypted backup'**
  String get omniRemoveKeepAssets;

  /// No description provided for @omniRemoveKeepAssetsHint.
  ///
  /// In en, this message translates to:
  /// **'Save a restorable .akpool file for each platform with recovery phrases.'**
  String get omniRemoveKeepAssetsHint;

  /// No description provided for @omniRemoveNoBackupWarning.
  ///
  /// In en, this message translates to:
  /// **'Without a usable backup, deleting the local recovery phrases can make funds at these addresses inaccessible.'**
  String get omniRemoveNoBackupWarning;

  /// No description provided for @omniRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get omniRemoveConfirm;

  /// No description provided for @omniRemoveWithBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up and delete'**
  String get omniRemoveWithBackup;

  /// No description provided for @omniRemoveWithoutBackup.
  ///
  /// In en, this message translates to:
  /// **'Delete without a backup'**
  String get omniRemoveWithoutBackup;

  /// No description provided for @omniRemoveBackupDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose where to save encrypted backups'**
  String get omniRemoveBackupDestination;

  /// No description provided for @omniRemoveComplete.
  ///
  /// In en, this message translates to:
  /// **'Deleted from this wallet.'**
  String get omniRemoveComplete;

  /// No description provided for @omniRemoveBackupComplete.
  ///
  /// In en, this message translates to:
  /// **'Deleted from this wallet. Verified backups are in {path}'**
  String omniRemoveBackupComplete(String path);

  /// No description provided for @omniRemoveChanged.
  ///
  /// In en, this message translates to:
  /// **'The address pool or platform scope changed. Review the deletion again.'**
  String get omniRemoveChanged;

  /// No description provided for @omniRemoveJobs.
  ///
  /// In en, this message translates to:
  /// **'Revoke background refill or collection authorization for this scope before deleting.'**
  String get omniRemoveJobs;

  /// No description provided for @omniRemoveBusy.
  ///
  /// In en, this message translates to:
  /// **'These addresses have pending transfers or collection jobs. Delete after those jobs finish.'**
  String get omniRemoveBusy;

  /// No description provided for @omniRemoveRecoverPlatform.
  ///
  /// In en, this message translates to:
  /// **'Recover a deleted platform'**
  String get omniRemoveRecoverPlatform;

  /// No description provided for @omniRemoveRecoverHint.
  ///
  /// In en, this message translates to:
  /// **'If you have a .akpool backup for this platform, restore its recovery phrases and addresses before adding the platform again.'**
  String get omniRemoveRecoverHint;

  /// No description provided for @omniRemoveReaddPlatform.
  ///
  /// In en, this message translates to:
  /// **'Only add platform'**
  String get omniRemoveReaddPlatform;

  /// No description provided for @backgroundPresence.
  ///
  /// In en, this message translates to:
  /// **'Stay online while locked'**
  String get backgroundPresence;

  /// No description provided for @backgroundPresenceHint.
  ///
  /// In en, this message translates to:
  /// **'Allow this device to send online heartbeats to this platform while the wallet is locked or closed. Refill and collection require separate authorization.'**
  String get backgroundPresenceHint;

  /// No description provided for @backgroundPresenceSent.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat delivered'**
  String get backgroundPresenceSent;

  /// No description provided for @omniLockPresence.
  ///
  /// In en, this message translates to:
  /// **'Keep connected'**
  String get omniLockPresence;

  /// No description provided for @omniLockPausePresence.
  ///
  /// In en, this message translates to:
  /// **'Pause connection heartbeats'**
  String get omniLockPausePresence;

  /// No description provided for @omniGuidePresenceNext.
  ///
  /// In en, this message translates to:
  /// **'Open the Omni platform details and choose Stay online while locked.'**
  String get omniGuidePresenceNext;

  /// No description provided for @omniActivityLastHeartbeat.
  ///
  /// In en, this message translates to:
  /// **'Last heartbeat at {time}'**
  String omniActivityLastHeartbeat(String time);

  /// No description provided for @backgroundRefill.
  ///
  /// In en, this message translates to:
  /// **'Background refill'**
  String get backgroundRefill;

  /// No description provided for @backgroundSweep.
  ///
  /// In en, this message translates to:
  /// **'Background collection'**
  String get backgroundSweep;

  /// No description provided for @backgroundRefillHint.
  ///
  /// In en, this message translates to:
  /// **'Allow this device to derive and back up addresses for this platform using its existing Omni wallet while the interface is locked or closed.'**
  String get backgroundRefillHint;

  /// No description provided for @backgroundSweepHint.
  ///
  /// In en, this message translates to:
  /// **'Allow this Mac to execute the approved collection rule while the interface is locked or closed. Only explicitly selected dedicated fee and resource keys may be used.'**
  String get backgroundSweepHint;

  /// No description provided for @backgroundEnabled.
  ///
  /// In en, this message translates to:
  /// **'Background service is enabled'**
  String get backgroundEnabled;

  /// No description provided for @backgroundApproval.
  ///
  /// In en, this message translates to:
  /// **'Allow the background item in macOS System Settings.'**
  String get backgroundApproval;

  /// No description provided for @backgroundOff.
  ///
  /// In en, this message translates to:
  /// **'Background item is off'**
  String get backgroundOff;

  /// No description provided for @backgroundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Requires macOS 13 or later'**
  String get backgroundUnavailable;

  /// No description provided for @backgroundMissing.
  ///
  /// In en, this message translates to:
  /// **'The bundled background item is missing. Reinstall the wallet.'**
  String get backgroundMissing;

  /// No description provided for @backgroundInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'The background service could not start. Please retry.'**
  String get backgroundInstallFailed;

  /// No description provided for @backgroundInstallRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry starting service'**
  String get backgroundInstallRetry;

  /// No description provided for @backgroundSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Login Items setting'**
  String get backgroundSettings;

  /// No description provided for @backgroundRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke background grant'**
  String get backgroundRevoke;

  /// No description provided for @backgroundAuthorize.
  ///
  /// In en, this message translates to:
  /// **'Authorize background job'**
  String get backgroundAuthorize;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Asterkeel Wallet'**
  String get appName;

  /// No description provided for @manageWalletsTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get manageWalletsTitle;

  /// No description provided for @manageUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get manageUpdateFailed;

  /// No description provided for @manageWalletChanged.
  ///
  /// In en, this message translates to:
  /// **'The wallet book changed. Review the deletion list again.'**
  String get manageWalletChanged;

  /// No description provided for @manageAdd.
  ///
  /// In en, this message translates to:
  /// **'Create or import'**
  String get manageAdd;

  /// No description provided for @managePlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get managePlatform;

  /// No description provided for @manageAllChains.
  ///
  /// In en, this message translates to:
  /// **'All networks'**
  String get manageAllChains;

  /// No description provided for @manageAllPlatforms.
  ///
  /// In en, this message translates to:
  /// **'All platforms'**
  String get manageAllPlatforms;

  /// No description provided for @manageNoPlatform.
  ///
  /// In en, this message translates to:
  /// **'No platform'**
  String get manageNoPlatform;

  /// No description provided for @manageType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get manageType;

  /// No description provided for @manageAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get manageAllTypes;

  /// No description provided for @manageSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get manageSort;

  /// No description provided for @manageValueSort.
  ///
  /// In en, this message translates to:
  /// **'Value descending'**
  String get manageValueSort;

  /// No description provided for @manageNameSort.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get manageNameSort;

  /// No description provided for @manageNewestSort.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get manageNewestSort;

  /// No description provided for @manageMnemonicCategory.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase wallets'**
  String get manageMnemonicCategory;

  /// No description provided for @managePrivateKeyCategory.
  ///
  /// In en, this message translates to:
  /// **'Standalone private keys'**
  String get managePrivateKeyCategory;

  /// No description provided for @manageRevealPhrase.
  ///
  /// In en, this message translates to:
  /// **'View recovery phrase'**
  String get manageRevealPhrase;

  /// No description provided for @manageGenerateAddress.
  ///
  /// In en, this message translates to:
  /// **'Generate address'**
  String get manageGenerateAddress;

  /// No description provided for @manageFilters.
  ///
  /// In en, this message translates to:
  /// **'Filter and sort'**
  String get manageFilters;

  /// No description provided for @manageFiltersActive.
  ///
  /// In en, this message translates to:
  /// **'Filtered'**
  String get manageFiltersActive;

  /// No description provided for @manageBatchSelect.
  ///
  /// In en, this message translates to:
  /// **'Select wallets'**
  String get manageBatchSelect;

  /// No description provided for @manageSelectionDone.
  ///
  /// In en, this message translates to:
  /// **'Done selecting'**
  String get manageSelectionDone;

  /// No description provided for @manageAddressMatches.
  ///
  /// In en, this message translates to:
  /// **'{count} addresses'**
  String manageAddressMatches(int count);

  /// No description provided for @manageMatches.
  ///
  /// In en, this message translates to:
  /// **'{count} wallets'**
  String manageMatches(int count);

  /// No description provided for @manageQueryBalances.
  ///
  /// In en, this message translates to:
  /// **'Query all balances'**
  String get manageQueryBalances;

  /// No description provided for @manageSummaryValued.
  ///
  /// In en, this message translates to:
  /// **'{valued} of {total} valued'**
  String manageSummaryValued(int valued, int total);

  /// No description provided for @manageChainValueScope.
  ///
  /// In en, this message translates to:
  /// **'Values are scoped to the selected network.'**
  String get manageChainValueScope;

  /// No description provided for @manageSelectPage.
  ///
  /// In en, this message translates to:
  /// **'Select page'**
  String get manageSelectPage;

  /// No description provided for @manageSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all matches'**
  String get manageSelectAll;

  /// No description provided for @manageSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String manageSelected(int count);

  /// No description provided for @manageClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get manageClear;

  /// No description provided for @manageDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get manageDelete;

  /// No description provided for @manageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get manageCurrent;

  /// No description provided for @manageAccounts.
  ///
  /// In en, this message translates to:
  /// **'{count} accounts'**
  String manageAccounts(int count);

  /// No description provided for @manageNotQueried.
  ///
  /// In en, this message translates to:
  /// **'Not queried'**
  String get manageNotQueried;

  /// No description provided for @manageConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get manageConfirmDelete;

  /// No description provided for @manageCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get manageCancel;

  /// No description provided for @manageDeleteCounts.
  ///
  /// In en, this message translates to:
  /// **'Delete {wallets} wallets and {accounts} accounts'**
  String manageDeleteCounts(int wallets, int accounts);

  /// No description provided for @manageDeleteExplanation.
  ///
  /// In en, this message translates to:
  /// **'This removes the selected records and signing keys from the current wallet book, including aliases and cached balances. To restore access, import your recovery phrase or private key again. Existing migration recovery sources are retained.'**
  String get manageDeleteExplanation;

  /// No description provided for @manageDeleteActive.
  ///
  /// In en, this message translates to:
  /// **'The current account is included. A remaining account will be selected, or the welcome page will open when the wallet book is empty.'**
  String get manageDeleteActive;

  /// No description provided for @manageDeleteWallet.
  ///
  /// In en, this message translates to:
  /// **'Delete wallet'**
  String get manageDeleteWallet;

  /// No description provided for @manageDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get manageDeleteAccount;

  /// No description provided for @manageUseAccount.
  ///
  /// In en, this message translates to:
  /// **'Use this account'**
  String get manageUseAccount;

  /// No description provided for @msgSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get msgSyncing;

  /// No description provided for @msgRefreshAssets.
  ///
  /// In en, this message translates to:
  /// **'Refresh assets'**
  String get msgRefreshAssets;

  /// No description provided for @msgManageNetworks.
  ///
  /// In en, this message translates to:
  /// **'Manage networks'**
  String get msgManageNetworks;

  /// No description provided for @msgStablecoins.
  ///
  /// In en, this message translates to:
  /// **'Stablecoins'**
  String get msgStablecoins;

  /// No description provided for @msgOtherCoins.
  ///
  /// In en, this message translates to:
  /// **'Other coins'**
  String get msgOtherCoins;

  /// No description provided for @msgAddTokens.
  ///
  /// In en, this message translates to:
  /// **'Add tokens'**
  String get msgAddTokens;

  /// No description provided for @msgSearchAssetsOrNetworks.
  ///
  /// In en, this message translates to:
  /// **'Search assets or networks'**
  String get msgSearchAssetsOrNetworks;

  /// No description provided for @msgNativeCoinsPayNetworkFeesUnsyncedBalancesAppear.
  ///
  /// In en, this message translates to:
  /// **'Native coins pay network fees. Unsynced balances appear as —.'**
  String get msgNativeCoinsPayNetworkFeesUnsyncedBalancesAppear;

  /// No description provided for @msgTokensAreIdentifiedByNetworkAndContractMatching.
  ///
  /// In en, this message translates to:
  /// **'Tokens are identified by network and contract. Matching tickers are not automatically combined.'**
  String get msgTokensAreIdentifiedByNetworkAndContractMatching;

  /// No description provided for @msgNoMatchingAssets.
  ///
  /// In en, this message translates to:
  /// **'No matching assets.'**
  String get msgNoMatchingAssets;

  /// {p0} 资产详情
  ///
  /// In en, this message translates to:
  /// **'{p0} asset details'**
  String msgAssetDetails(String p0);

  /// No description provided for @msgSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get msgSend;

  /// No description provided for @msgReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get msgReceive;

  /// No description provided for @msgUseThisNetwork.
  ///
  /// In en, this message translates to:
  /// **'Use this network'**
  String get msgUseThisNetwork;

  /// No description provided for @msgRefreshBalance.
  ///
  /// In en, this message translates to:
  /// **'Refresh balance'**
  String get msgRefreshBalance;

  /// No description provided for @msgNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get msgNetwork;

  /// No description provided for @msgWalletAddress.
  ///
  /// In en, this message translates to:
  /// **'Wallet address'**
  String get msgWalletAddress;

  /// No description provided for @msgRpcUrl.
  ///
  /// In en, this message translates to:
  /// **'RPC URL'**
  String get msgRpcUrl;

  /// No description provided for @msgBlockExplorer.
  ///
  /// In en, this message translates to:
  /// **'Block explorer'**
  String get msgBlockExplorer;

  /// No description provided for @msgExplorerLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Explorer link copied'**
  String get msgExplorerLinkCopied;

  /// No description provided for @msgCopyExplorerLink.
  ///
  /// In en, this message translates to:
  /// **'Copy explorer link'**
  String get msgCopyExplorerLink;

  /// No description provided for @msgSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get msgSystemDefault;

  /// No description provided for @languageSimplifiedChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get languageSimplifiedChinese;

  /// No description provided for @languageTraditionalChinese.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get languageTraditionalChinese;

  /// No description provided for @msgLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get msgLanguage;

  /// No description provided for @msgPreferencesCouldNotBeSavedPreviousSettingsMay.
  ///
  /// In en, this message translates to:
  /// **'Preferences could not be saved. Previous settings may return after restarting.'**
  String get msgPreferencesCouldNotBeSavedPreviousSettingsMay;

  /// No description provided for @msgYourKeysYourWallet.
  ///
  /// In en, this message translates to:
  /// **'Your keys,\nyour wallet.'**
  String get msgYourKeysYourWallet;

  /// No description provided for @msgManageYourOnchainAssetsCreateAWalletOr.
  ///
  /// In en, this message translates to:
  /// **'Manage your onchain assets.\nCreate a wallet or import an existing account to start.'**
  String get msgManageYourOnchainAssetsCreateAWalletOr;

  /// No description provided for @msgSelfCustodyWallet.
  ///
  /// In en, this message translates to:
  /// **'Self-custody wallet'**
  String get msgSelfCustodyWallet;

  /// No description provided for @msgTransactionsAreSignedOnThisDeviceYouControl.
  ///
  /// In en, this message translates to:
  /// **'Transactions are signed on this device. You control your keys.'**
  String get msgTransactionsAreSignedOnThisDeviceYouControl;

  /// No description provided for @msgSecureDeviceStorage.
  ///
  /// In en, this message translates to:
  /// **'Secure device storage'**
  String get msgSecureDeviceStorage;

  /// No description provided for @msgRecoveryCredentialsStayInThisDeviceSSecure.
  ///
  /// In en, this message translates to:
  /// **'Recovery credentials stay in this device’s secure storage.'**
  String get msgRecoveryCredentialsStayInThisDeviceSSecure;

  /// No description provided for @msgChooseYourNetworks.
  ///
  /// In en, this message translates to:
  /// **'Choose your networks'**
  String get msgChooseYourNetworks;

  /// No description provided for @msgRpcConnectionsStartOnlyAfterYouEnableA.
  ///
  /// In en, this message translates to:
  /// **'RPC connections start only after you enable a network.'**
  String get msgRpcConnectionsStartOnlyAfterYouEnableA;

  /// No description provided for @msgGetStartedWithWallet.
  ///
  /// In en, this message translates to:
  /// **'Get started with Asterkeel Wallet'**
  String get msgGetStartedWithWallet;

  /// No description provided for @msgChooseHowToGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Choose how to get started'**
  String get msgChooseHowToGetStarted;

  /// No description provided for @msgCreateWallet.
  ///
  /// In en, this message translates to:
  /// **'Create wallet'**
  String get msgCreateWallet;

  /// No description provided for @msgImportRecoveryPhrase.
  ///
  /// In en, this message translates to:
  /// **'Import recovery phrase'**
  String get msgImportRecoveryPhrase;

  /// No description provided for @msgImportPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Import private key'**
  String get msgImportPrivateKey;

  /// No description provided for @msgImportPrivateKeyFile.
  ///
  /// In en, this message translates to:
  /// **'Import private-key file'**
  String get msgImportPrivateKeyFile;

  /// No description provided for @msgCsvTsvColumnsChainPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'CSV / TSV · Columns: chain, private key'**
  String get msgCsvTsvColumnsChainPrivateKey;

  /// No description provided for @msgKeepYourRecoveryPhraseAndPrivateKeysSafe.
  ///
  /// In en, this message translates to:
  /// **'Keep your recovery phrase and private keys safe. They restore access to your wallet.'**
  String get msgKeepYourRecoveryPhraseAndPrivateKeysSafe;

  /// No description provided for @msgNetworksAndRpc.
  ///
  /// In en, this message translates to:
  /// **'Networks and RPC'**
  String get msgNetworksAndRpc;

  /// No description provided for @msgNoNetworkSelectedEnableANetworkToQuery.
  ///
  /// In en, this message translates to:
  /// **'No network selected. Enable a network to query balances.'**
  String get msgNoNetworkSelectedEnableANetworkToQuery;

  /// No description provided for @msgTransactionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Transaction network'**
  String get msgTransactionNetwork;

  /// No description provided for @msgTestnet.
  ///
  /// In en, this message translates to:
  /// **'Testnet'**
  String get msgTestnet;

  /// No description provided for @msgMainnet.
  ///
  /// In en, this message translates to:
  /// **'Mainnet'**
  String get msgMainnet;

  /// {p0} 个节点 · 失败自动切换
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{{p0} endpoint · Automatic failover} other{{p0} endpoints · Automatic failover}}'**
  String endpointCount(int p0);

  /// No description provided for @msgActiveEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Active endpoint'**
  String get msgActiveEndpoint;

  /// No description provided for @msgSyncingMore.
  ///
  /// In en, this message translates to:
  /// **'○ Syncing…'**
  String get msgSyncingMore;

  /// No description provided for @msgRpcConnected.
  ///
  /// In en, this message translates to:
  /// **'● RPC connected'**
  String get msgRpcConnected;

  /// No description provided for @msgNotSynced.
  ///
  /// In en, this message translates to:
  /// **'○ Not synced'**
  String get msgNotSynced;

  /// No description provided for @msgEditRpc.
  ///
  /// In en, this message translates to:
  /// **'Edit RPC'**
  String get msgEditRpc;

  /// No description provided for @msgAddCustomNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add custom network'**
  String get msgAddCustomNetwork;

  /// No description provided for @msgWalletSecurity.
  ///
  /// In en, this message translates to:
  /// **'Wallet security'**
  String get msgWalletSecurity;

  /// No description provided for @msgAccountSource.
  ///
  /// In en, this message translates to:
  /// **'Account source'**
  String get msgAccountSource;

  /// No description provided for @msgDerivationPath.
  ///
  /// In en, this message translates to:
  /// **'Derivation path'**
  String get msgDerivationPath;

  /// No description provided for @msgPrivateKeyImport.
  ///
  /// In en, this message translates to:
  /// **'Private-key import'**
  String get msgPrivateKeyImport;

  /// No description provided for @msgRecoveryPhrasesAndPrivateKeysRemainInSecure.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrases and private keys remain in secure device storage. Keep an offline backup.'**
  String get msgRecoveryPhrasesAndPrivateKeysRemainInSecure;

  /// No description provided for @msgWalletManagement.
  ///
  /// In en, this message translates to:
  /// **'Wallet management'**
  String get msgWalletManagement;

  /// {p0} 个钱包 · {p1} 个账户
  /// 创建、导入更多钱包，或在助记词钱包下继续添加账户。
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{{p0} wallet} other{{p0} wallets}} · {p1, plural, one{{p1} account} other{{p1} accounts}}\nCreate or import wallets, or add accounts to a recovery-phrase wallet.'**
  String walletAndAccountSummary(int p0, int p1);

  /// No description provided for @msgManageWalletsAndAccounts.
  ///
  /// In en, this message translates to:
  /// **'Manage wallets and accounts'**
  String get msgManageWalletsAndAccounts;

  /// No description provided for @msgChooseFileToImport.
  ///
  /// In en, this message translates to:
  /// **'Choose file to import'**
  String get msgChooseFileToImport;

  /// No description provided for @msgBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get msgBackup;

  /// No description provided for @msgIcloudGoogleDriveBackupNotConnected.
  ///
  /// In en, this message translates to:
  /// **'iCloud / Google Drive backup (not connected)'**
  String get msgIcloudGoogleDriveBackupNotConnected;

  /// No description provided for @msgKeepYourRecoveryCredentialsInASecureOffline.
  ///
  /// In en, this message translates to:
  /// **'Keep your recovery credentials in a secure offline location.'**
  String get msgKeepYourRecoveryCredentialsInASecureOffline;

  /// No description provided for @msgOnchainAssets.
  ///
  /// In en, this message translates to:
  /// **'Onchain assets'**
  String get msgOnchainAssets;

  /// No description provided for @msgViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get msgViewAll;

  /// No description provided for @msgAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get msgAssets;

  /// No description provided for @msgBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get msgBalance;

  /// No description provided for @msgStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get msgStatus;

  /// No description provided for @msgSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get msgSynced;

  /// {p0}/{p1}
  /// 链已查询
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1}\n{p1, plural, one{network queried} other{networks queried}}'**
  String msgNetworksQueried(String p0, int p1);

  /// No description provided for @msgQueriedBalanceDistribution.
  ///
  /// In en, this message translates to:
  /// **'Queried balance distribution'**
  String get msgQueriedBalanceDistribution;

  /// No description provided for @msgStablecoinOverview.
  ///
  /// In en, this message translates to:
  /// **'Stablecoin overview'**
  String get msgStablecoinOverview;

  /// No description provided for @msgRefreshStablecoins.
  ///
  /// In en, this message translates to:
  /// **'Refresh stablecoins'**
  String get msgRefreshStablecoins;

  /// 当前账户 · {p0}
  ///
  /// In en, this message translates to:
  /// **'Current account · {p0}'**
  String msgCurrentAccount(String p0);

  /// 已展示 {p0} 总量
  ///
  /// In en, this message translates to:
  /// **'Tracked {p0} total'**
  String msgTrackedTotal(String p0);

  /// No description provided for @msgQueriedSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Queried subtotal'**
  String get msgQueriedSubtotal;

  /// {p0}/{p1} 条链已查询{p2}
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1} {p1, plural, one{network queried} other{networks queried}}{p2}'**
  String msgNetworksQueriedMore(String p0, int p1, String p2);

  /// No description provided for @msgFullySynced.
  ///
  /// In en, this message translates to:
  /// **' · Fully synced'**
  String get msgFullySynced;

  /// No description provided for @msgCoverageIsIncomplete.
  ///
  /// In en, this message translates to:
  /// **' · Coverage is incomplete'**
  String get msgCoverageIsIncomplete;

  /// No description provided for @msgIncludesTrackedUsdtBinancePegVersionsTokenQuantities.
  ///
  /// In en, this message translates to:
  /// **'Includes tracked USDT0 / Binance-Peg versions. Token quantities only, not a USD valuation.'**
  String get msgIncludesTrackedUsdtBinancePegVersionsTokenQuantities;

  /// No description provided for @msgOnlyAddedCircleUsdcContractsAreCountedBy.
  ///
  /// In en, this message translates to:
  /// **'Only added Circle USDC contracts are counted, by token quantity.'**
  String get msgOnlyAddedCircleUsdcContractsAreCountedBy;

  /// No description provided for @msgViewNetworkDistribution.
  ///
  /// In en, this message translates to:
  /// **'View network distribution →'**
  String get msgViewNetworkDistribution;

  /// 各链 {p0}
  ///
  /// In en, this message translates to:
  /// **'{p0} by network'**
  String msgByNetwork(String p0);

  /// No description provided for @msgEnableQueryNetworks.
  ///
  /// In en, this message translates to:
  /// **'Enable query networks'**
  String get msgEnableQueryNetworks;

  /// 尚未添加 {p0}
  ///
  /// In en, this message translates to:
  /// **'No {p0} added yet'**
  String msgNoAddedYet(String p0);

  /// No description provided for @msgAddTokensToViewTheirNetworkDistribution.
  ///
  /// In en, this message translates to:
  /// **'Add tokens to view their network distribution.'**
  String get msgAddTokensToViewTheirNetworkDistribution;

  /// No description provided for @msgEnableStablecoinNetworks.
  ///
  /// In en, this message translates to:
  /// **'Enable stablecoin networks'**
  String get msgEnableStablecoinNetworks;

  /// 占已查询余额 {p0}%
  ///
  /// In en, this message translates to:
  /// **'{p0}% of queried balances'**
  String msgOfQueriedBalances(String p0);

  /// No description provided for @msgZeroBalance.
  ///
  /// In en, this message translates to:
  /// **'Zero balance'**
  String get msgZeroBalance;

  /// No description provided for @msgAwaitingOnchainBalance.
  ///
  /// In en, this message translates to:
  /// **'Awaiting onchain balance'**
  String get msgAwaitingOnchainBalance;

  /// No description provided for @msgCopyReceiveAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy receive address'**
  String get msgCopyReceiveAddress;

  /// No description provided for @msgQuerying.
  ///
  /// In en, this message translates to:
  /// **'Querying…'**
  String get msgQuerying;

  /// No description provided for @msgCurrentAccountReceiveAddress.
  ///
  /// In en, this message translates to:
  /// **'Current account receive address'**
  String get msgCurrentAccountReceiveAddress;

  /// 合约地址 · {p0} 位精度
  ///
  /// In en, this message translates to:
  /// **'Token contract · {p0, plural, one{{p0} decimal} other{{p0} decimals}}'**
  String msgTokenContractDecimals(int p0);

  /// No description provided for @msgCheckTheNetworkAndContractBeforeReceivingToken.
  ///
  /// In en, this message translates to:
  /// **'Check the network and contract before receiving. Token transfers are not available here yet.'**
  String get msgCheckTheNetworkAndContractBeforeReceivingToken;

  /// No description provided for @msgCannotReadThisTokenCheckTheNetworkContract.
  ///
  /// In en, this message translates to:
  /// **'Cannot read this token. Check the network, contract and endpoint.'**
  String get msgCannotReadThisTokenCheckTheNetworkContract;

  /// No description provided for @msgAddingATokenChangesItsDisplayOnlyIt.
  ///
  /// In en, this message translates to:
  /// **'Adding a token changes its display only. It does not approve or send a transaction.'**
  String get msgAddingATokenChangesItsDisplayOnlyIt;

  /// No description provided for @msgCommonStablecoins.
  ///
  /// In en, this message translates to:
  /// **'Common stablecoins'**
  String get msgCommonStablecoins;

  /// No description provided for @msgAddedCustomTokens.
  ///
  /// In en, this message translates to:
  /// **'Added custom tokens'**
  String get msgAddedCustomTokens;

  /// No description provided for @msgHideToken.
  ///
  /// In en, this message translates to:
  /// **'Hide token'**
  String get msgHideToken;

  /// No description provided for @msgAddCustomToken.
  ///
  /// In en, this message translates to:
  /// **'Add custom token'**
  String get msgAddCustomToken;

  /// No description provided for @msgTokenContractAddress.
  ///
  /// In en, this message translates to:
  /// **'Token contract address'**
  String get msgTokenContractAddress;

  /// No description provided for @msgProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get msgProcessing;

  /// No description provided for @msgReadTokenInfo.
  ///
  /// In en, this message translates to:
  /// **'Read token info'**
  String get msgReadTokenInfo;

  /// {p0} · {p1} 位精度
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1, plural, one{{p1} decimal} other{{p1} decimals}}'**
  String msgDecimals(String p0, int p1);

  /// No description provided for @msgCustomTokensWithMatchingTickersAreNotAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Custom tokens with matching tickers are not automatically included in USDT / USDC totals.'**
  String get msgCustomTokensWithMatchingTickersAreNotAutomatically;

  /// 已匹配预置合约，将计入 {p0} 汇总。
  ///
  /// In en, this message translates to:
  /// **'Matches a preset contract. It will be included in the {p0} total.'**
  String msgMatchesAPresetContractItWillBeIncluded(String p0);

  /// No description provided for @msgAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get msgAdded;

  /// No description provided for @msgConfirmAddition.
  ///
  /// In en, this message translates to:
  /// **'Confirm addition'**
  String get msgConfirmAddition;

  /// No description provided for @msgSwitchTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch theme'**
  String get msgSwitchTheme;

  /// No description provided for @msgClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get msgClose;

  /// No description provided for @msgSelectWallet.
  ///
  /// In en, this message translates to:
  /// **'Select wallet'**
  String get msgSelectWallet;

  /// No description provided for @msgRecoveryPhraseWallet.
  ///
  /// In en, this message translates to:
  /// **'Recovery-phrase wallet'**
  String get msgRecoveryPhraseWallet;

  /// No description provided for @msgSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get msgSwap;

  /// No description provided for @msgMakeSureTheReceivingNetworkMatchesTheNetwork.
  ///
  /// In en, this message translates to:
  /// **'Make sure the receiving network matches the network you selected.'**
  String get msgMakeSureTheReceivingNetworkMatchesTheNetwork;

  /// No description provided for @msgEnableMultipleNetworksToViewBalancesOnlySelected.
  ///
  /// In en, this message translates to:
  /// **'Enable multiple networks to view balances. Only selected networks connect to RPC after you save.'**
  String get msgEnableMultipleNetworksToViewBalancesOnlySelected;

  /// No description provided for @msgDisconnectAllNetworks.
  ///
  /// In en, this message translates to:
  /// **'Disconnect all networks'**
  String get msgDisconnectAllNetworks;

  /// No description provided for @msgSaveNetworkSelection.
  ///
  /// In en, this message translates to:
  /// **'Save network selection'**
  String get msgSaveNetworkSelection;

  /// No description provided for @msgTapANetworkNameToUseItFor.
  ///
  /// In en, this message translates to:
  /// **'Tap a network name to use it for transactions. Checkboxes enable additional networks for balance queries.'**
  String get msgTapANetworkNameToUseItFor;

  /// No description provided for @msgUseForTransactions.
  ///
  /// In en, this message translates to:
  /// **'Use for transactions'**
  String get msgUseForTransactions;

  /// No description provided for @msgRecoveryPhraseVerificationFailedCheckWordsAnd.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase verification failed. Check words 2, 6 and 10.'**
  String get msgRecoveryPhraseVerificationFailedCheckWordsAnd;

  /// No description provided for @msgVerifyRecoveryPhrase.
  ///
  /// In en, this message translates to:
  /// **'Verify recovery phrase'**
  String get msgVerifyRecoveryPhrase;

  /// No description provided for @msgWriteDownRecoveryPhrase.
  ///
  /// In en, this message translates to:
  /// **'Write down recovery phrase'**
  String get msgWriteDownRecoveryPhrase;

  /// No description provided for @msgVerifyAndOpenWallet.
  ///
  /// In en, this message translates to:
  /// **'Verify and open wallet'**
  String get msgVerifyAndOpenWallet;

  /// No description provided for @msgIWroteItDownVerify.
  ///
  /// In en, this message translates to:
  /// **'I wrote it down — verify'**
  String get msgIWroteItDownVerify;

  /// No description provided for @msgWrittenVerify.
  ///
  /// In en, this message translates to:
  /// **'Written ✓     →     ② Verify'**
  String get msgWrittenVerify;

  /// No description provided for @msgWriteDownVerify.
  ///
  /// In en, this message translates to:
  /// **'① Write down     →     ② Verify'**
  String get msgWriteDownVerify;

  /// No description provided for @msgEnterTheRequestedWordsToFinishCreatingYour.
  ///
  /// In en, this message translates to:
  /// **'Enter the requested words to finish creating your wallet.'**
  String get msgEnterTheRequestedWordsToFinishCreatingYour;

  /// No description provided for @msgWriteDownTheseWordsInOrderAndKeep.
  ///
  /// In en, this message translates to:
  /// **'Write down these words in order and keep them in a secure offline location.'**
  String get msgWriteDownTheseWordsInOrderAndKeep;

  /// 第 {p0} 个单词
  ///
  /// In en, this message translates to:
  /// **'Word {p0}'**
  String msgWord(String p0);

  /// No description provided for @msgDoNotScreenshotCopyOrSendYourRecovery.
  ///
  /// In en, this message translates to:
  /// **'Do not screenshot, copy or send your recovery phrase. Verification happens on this device.'**
  String get msgDoNotScreenshotCopyOrSendYourRecovery;

  /// No description provided for @msgImportWallet.
  ///
  /// In en, this message translates to:
  /// **'Import wallet'**
  String get msgImportWallet;

  /// No description provided for @msgEnterYourExistingRecoveryPhraseSeparatingWordsWith.
  ///
  /// In en, this message translates to:
  /// **'Enter your existing recovery phrase, separating words with spaces.'**
  String get msgEnterYourExistingRecoveryPhraseSeparatingWordsWith;

  /// No description provided for @msgImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get msgImport;

  /// No description provided for @msgEnterYourOrWordRecoveryPhrase.
  ///
  /// In en, this message translates to:
  /// **'Enter your 12- or 24-word recovery phrase'**
  String get msgEnterYourOrWordRecoveryPhrase;

  /// No description provided for @msgChooseANetworkToViewAfterImporting.
  ///
  /// In en, this message translates to:
  /// **'Choose a network to view after importing.'**
  String get msgChooseANetworkToViewAfterImporting;

  /// No description provided for @msgPrivateKeyImportFailedPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Private-key import failed. Please try again.'**
  String get msgPrivateKeyImportFailedPleaseTryAgain;

  /// No description provided for @msgRestoreAnAccountWithAnEvmTronHexadecimal.
  ///
  /// In en, this message translates to:
  /// **'Restore an account with an EVM / TRON hexadecimal private key. No recovery phrase is required.'**
  String get msgRestoreAnAccountWithAnEvmTronHexadecimal;

  /// No description provided for @msgImporting.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get msgImporting;

  /// No description provided for @msgImportAndOpenWallet.
  ///
  /// In en, this message translates to:
  /// **'Import and open wallet'**
  String get msgImportAndOpenWallet;

  /// No description provided for @msgSelectANetwork.
  ///
  /// In en, this message translates to:
  /// **'Select a network'**
  String get msgSelectANetwork;

  /// No description provided for @msgPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get msgPrivateKey;

  /// No description provided for @msgHexadecimalCharactersOptionallyPrefixedWithX.
  ///
  /// In en, this message translates to:
  /// **'64 hexadecimal characters, optionally prefixed with 0x'**
  String get msgHexadecimalCharactersOptionallyPrefixedWithX;

  /// No description provided for @msgShowPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Show private key'**
  String get msgShowPrivateKey;

  /// No description provided for @msgHidePrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Hide private key'**
  String get msgHidePrivateKey;

  /// No description provided for @msgPrivateKeysStayInSecureDeviceStorageAfter.
  ///
  /// In en, this message translates to:
  /// **'Private keys stay in secure device storage. After import, the selected network is queried for balances. Private keys are never sent to RPC.'**
  String get msgPrivateKeysStayInSecureDeviceStorageAfter;

  /// No description provided for @msgImportResults.
  ///
  /// In en, this message translates to:
  /// **'Import results'**
  String get msgImportResults;

  /// No description provided for @msgDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get msgDone;

  /// 成功 {p0} 条 · 跳过或失败 {p1} 条
  ///
  /// In en, this message translates to:
  /// **'{p0} imported · {p1} skipped or failed'**
  String msgImportedSkippedOrFailed(String p0, String p1);

  /// 第 {p0} 条：{p1}
  ///
  /// In en, this message translates to:
  /// **'Row {p0}: {p1}'**
  String msgRow(String p0, String p1);

  /// No description provided for @msgAmountMustBeGreaterThanZero.
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than zero.'**
  String get msgAmountMustBeGreaterThanZero;

  /// No description provided for @msgAmountExceedsTheAvailableBalance.
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds the available balance.'**
  String get msgAmountExceedsTheAvailableBalance;

  /// 发送 {p0}
  ///
  /// In en, this message translates to:
  /// **'Send {p0}'**
  String msgSendMore(String p0);

  /// {p0} · {p1} · 在本机完成签名
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1} · Signed on this device'**
  String msgSignedOnThisDevice(String p0, String p1);

  /// No description provided for @msgCheckTheTransactionStatusFirst.
  ///
  /// In en, this message translates to:
  /// **'Check the transaction status first'**
  String get msgCheckTheTransactionStatusFirst;

  /// No description provided for @msgSignAndBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Sign and broadcast'**
  String get msgSignAndBroadcast;

  /// No description provided for @msgRecipientAddress.
  ///
  /// In en, this message translates to:
  /// **'Recipient address'**
  String get msgRecipientAddress;

  /// 金额（{p0}）
  ///
  /// In en, this message translates to:
  /// **'Amount ({p0})'**
  String msgAmount(String p0);

  /// 可用余额：{p0} {p1} · {p2}
  ///
  /// In en, this message translates to:
  /// **'Available: {p0} {p1} · {p2}'**
  String msgAvailable(String p0, String p1, String p2);

  /// No description provided for @msgInsufficientBandwidthConsumesTrxAnUnactivatedRecipientMay.
  ///
  /// In en, this message translates to:
  /// **'Insufficient bandwidth consumes TRX. An unactivated recipient may incur extra fees.'**
  String get msgInsufficientBandwidthConsumesTrxAnUnactivatedRecipientMay;

  /// No description provided for @msgGasFeesAreChargedSeparately.
  ///
  /// In en, this message translates to:
  /// **'Gas fees are charged separately'**
  String get msgGasFeesAreChargedSeparately;

  /// 交易哈希：{p0}
  ///
  /// In en, this message translates to:
  /// **'Transaction hash: {p0}'**
  String msgTransactionHash(String p0);

  /// No description provided for @msgSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get msgSettings;

  /// No description provided for @msgYourKeysStayWithYouTransactionsAreSigned.
  ///
  /// In en, this message translates to:
  /// **'Your keys stay with you\nTransactions are signed on this device'**
  String get msgYourKeysStayWithYouTransactionsAreSigned;

  /// No description provided for @msgHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get msgHome;

  /// No description provided for @msgChooseNetwork.
  ///
  /// In en, this message translates to:
  /// **'Choose network'**
  String get msgChooseNetwork;

  /// No description provided for @msgChainIdMustBeAValidPositiveInteger.
  ///
  /// In en, this message translates to:
  /// **'Chain ID must be a valid positive integer.'**
  String get msgChainIdMustBeAValidPositiveInteger;

  /// No description provided for @msgThisChainIdAlreadyExistsEditItsRpc.
  ///
  /// In en, this message translates to:
  /// **'This Chain ID already exists. Edit its RPC settings instead.'**
  String get msgThisChainIdAlreadyExistsEditItsRpc;

  /// No description provided for @msgConfigureAtLeastOneRpcUrl.
  ///
  /// In en, this message translates to:
  /// **'Configure at least one RPC URL.'**
  String get msgConfigureAtLeastOneRpcUrl;

  /// No description provided for @msgTronHttpApiIsAvailableTheMainnetGenesis.
  ///
  /// In en, this message translates to:
  /// **'TRON HTTP API is available. The mainnet genesis block was verified.'**
  String get msgTronHttpApiIsAvailableTheMainnetGenesis;

  /// No description provided for @msgRpcIsAvailableAndItsChainIdMatches.
  ///
  /// In en, this message translates to:
  /// **'RPC is available and its Chain ID matches the network.'**
  String get msgRpcIsAvailableAndItsChainIdMatches;

  /// No description provided for @msgConnectionCheckFailedCheckTheRpcUrlNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection check failed. Check the RPC URL, network or credentials.'**
  String get msgConnectionCheckFailedCheckTheRpcUrlNetwork;

  /// No description provided for @msgCouldNotSaveNetworkSettingsPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not save network settings. Please try again.'**
  String get msgCouldNotSaveNetworkSettingsPleaseTryAgain;

  /// No description provided for @msgAddCustomEvmNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add custom EVM network'**
  String get msgAddCustomEvmNetwork;

  /// No description provided for @msgEditNetworkAndRpc.
  ///
  /// In en, this message translates to:
  /// **'Edit network and RPC'**
  String get msgEditNetworkAndRpc;

  /// No description provided for @msgEnterOneRpcUrlPerLineInPriority.
  ///
  /// In en, this message translates to:
  /// **'Enter one RPC URL per line in priority order. Failed endpoints are skipped and working ones are preferred.'**
  String get msgEnterOneRpcUrlPerLineInPriority;

  /// No description provided for @msgSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get msgSaving;

  /// No description provided for @msgSaveNetworkSettings.
  ///
  /// In en, this message translates to:
  /// **'Save network settings'**
  String get msgSaveNetworkSettings;

  /// No description provided for @msgNetworkName.
  ///
  /// In en, this message translates to:
  /// **'Network name'**
  String get msgNetworkName;

  /// No description provided for @msgForExampleBase.
  ///
  /// In en, this message translates to:
  /// **'For example: Base'**
  String get msgForExampleBase;

  /// No description provided for @msgForExample.
  ///
  /// In en, this message translates to:
  /// **'For example: 8453'**
  String get msgForExample;

  /// No description provided for @msgNativeCurrencySymbol.
  ///
  /// In en, this message translates to:
  /// **'Native currency symbol'**
  String get msgNativeCurrencySymbol;

  /// No description provided for @msgForExampleEth.
  ///
  /// In en, this message translates to:
  /// **'For example: ETH'**
  String get msgForExampleEth;

  /// No description provided for @msgHttpsPrimaryEndpointHttpsBackupEndpoint.
  ///
  /// In en, this message translates to:
  /// **'https://primary-endpoint\nhttps://backup-endpoint'**
  String get msgHttpsPrimaryEndpointHttpsBackupEndpoint;

  /// No description provided for @msgOneUrlPerLineOrderSetsPriorityDuplicates.
  ///
  /// In en, this message translates to:
  /// **'One URL per line. Order sets priority. Duplicates are removed.'**
  String get msgOneUrlPerLineOrderSetsPriorityDuplicates;

  /// No description provided for @msgRestoreBuiltInFreeEndpoints.
  ///
  /// In en, this message translates to:
  /// **'Restore built-in free endpoints'**
  String get msgRestoreBuiltInFreeEndpoints;

  /// No description provided for @msgBlockExplorerUrlOptional.
  ///
  /// In en, this message translates to:
  /// **'Block explorer URL (optional)'**
  String get msgBlockExplorerUrlOptional;

  /// No description provided for @msgChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get msgChecking;

  /// No description provided for @msgCheckRpcConnection.
  ///
  /// In en, this message translates to:
  /// **'Check RPC connection'**
  String get msgCheckRpcConnection;

  /// No description provided for @msgOperationFailedPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Operation failed. Please try again.'**
  String get msgOperationFailedPleaseTryAgain;

  /// No description provided for @msgRenameAccount.
  ///
  /// In en, this message translates to:
  /// **'Rename account'**
  String get msgRenameAccount;

  /// No description provided for @msgRenameWallet.
  ///
  /// In en, this message translates to:
  /// **'Rename wallet'**
  String get msgRenameWallet;

  /// {p0} · {p1} 个账户
  ///
  /// In en, this message translates to:
  /// **'{p0} · {p1, plural, one{{p1} account} other{{p1} accounts}}'**
  String walletAccountCount(String p0, int p1);

  /// No description provided for @privateKeyBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up your private key'**
  String get privateKeyBackupTitle;

  /// No description provided for @privateKeyBackupNote.
  ///
  /// In en, this message translates to:
  /// **'Choose a network and keep a secure copy of the private key. You will need it to restore this wallet.'**
  String get privateKeyBackupNote;

  /// No description provided for @privateKeyBackedUp.
  ///
  /// In en, this message translates to:
  /// **'I backed up my private key'**
  String get privateKeyBackedUp;

  /// No description provided for @privateKeySaveAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Save and open wallet'**
  String get privateKeySaveAndOpen;

  /// No description provided for @privateKeySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the private-key wallet. Please try again.'**
  String get privateKeySaveFailed;

  /// No description provided for @msgPrivateKeyWallet.
  ///
  /// In en, this message translates to:
  /// **'Private-key wallet'**
  String get msgPrivateKeyWallet;

  /// No description provided for @msgCopyAccountAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy account address'**
  String get msgCopyAccountAddress;

  /// No description provided for @msgAddAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get msgAddAccount;

  /// {p0} 个钱包 · {p1} 个账户
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{{p0} wallet} other{{p0} wallets}} · {p1, plural, one{{p1} account} other{{p1} accounts}}'**
  String walletAndAccountCount(int p0, int p1);

  /// No description provided for @msgARecoveryPhraseWalletCanHaveMultipleAccounts.
  ///
  /// In en, this message translates to:
  /// **'A recovery-phrase wallet can have multiple accounts. A different recovery phrase or private key creates a separate wallet.'**
  String get msgARecoveryPhraseWalletCanHaveMultipleAccounts;

  /// No description provided for @msgSearchWalletsAccountsOrAddresses.
  ///
  /// In en, this message translates to:
  /// **'Search wallets, accounts or addresses'**
  String get msgSearchWalletsAccountsOrAddresses;

  /// No description provided for @msgNoMatchingWalletsOrAccounts.
  ///
  /// In en, this message translates to:
  /// **'No matching wallets or accounts'**
  String get msgNoMatchingWalletsOrAccounts;

  /// No description provided for @msgExistingWalletsAreKeptYouCanSwitchAt.
  ///
  /// In en, this message translates to:
  /// **'Existing wallets are kept. You can switch at any time.'**
  String get msgExistingWalletsAreKeptYouCanSwitchAt;

  /// No description provided for @msgRestoreAWalletAndAddDerivedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Restore a wallet and add derived accounts'**
  String get msgRestoreAWalletAndAddDerivedAccounts;

  /// No description provided for @msgImportOneEvmTronAccount.
  ///
  /// In en, this message translates to:
  /// **'Import one EVM / TRON account'**
  String get msgImportOneEvmTronAccount;

  /// No description provided for @msgImportMultipleAccountsFromCsvTsv.
  ///
  /// In en, this message translates to:
  /// **'Import multiple accounts from CSV / TSV'**
  String get msgImportMultipleAccountsFromCsvTsv;

  /// No description provided for @msgNamesMustContainCharacters.
  ///
  /// In en, this message translates to:
  /// **'Names must contain 1–64 characters.'**
  String get msgNamesMustContainCharacters;

  /// No description provided for @msgSaveName.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get msgSaveName;

  /// No description provided for @msgName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get msgName;

  /// No description provided for @msgCustomToken.
  ///
  /// In en, this message translates to:
  /// **'Custom token'**
  String get msgCustomToken;

  /// No description provided for @msgInvalidTokenInformationReadTheContractAgain.
  ///
  /// In en, this message translates to:
  /// **'Invalid token information. Read the contract again.'**
  String get msgInvalidTokenInformationReadTheContractAgain;

  /// No description provided for @msgTokenSymbolContainsInvalidCharacters.
  ///
  /// In en, this message translates to:
  /// **'Token symbol contains invalid characters.'**
  String get msgTokenSymbolContainsInvalidCharacters;

  /// No description provided for @msgTheTokenContractReturnedAnInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'The token contract returned an invalid value.'**
  String get msgTheTokenContractReturnedAnInvalidValue;

  /// No description provided for @msgInvalidTokenSymbol.
  ///
  /// In en, this message translates to:
  /// **'Invalid token symbol.'**
  String get msgInvalidTokenSymbol;

  /// No description provided for @msgOnlyTokensWithDecimalsAreSupported.
  ///
  /// In en, this message translates to:
  /// **'Only tokens with 0–36 decimals are supported.'**
  String get msgOnlyTokensWithDecimalsAreSupported;

  /// No description provided for @msgCannotReadTheTokenSymbol.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the token symbol.'**
  String get msgCannotReadTheTokenSymbol;

  /// No description provided for @msgInvalidTokenSymbolEncoding.
  ///
  /// In en, this message translates to:
  /// **'Invalid token symbol encoding.'**
  String get msgInvalidTokenSymbolEncoding;

  /// No description provided for @msgInvalidTokenSymbolLength.
  ///
  /// In en, this message translates to:
  /// **'Invalid token symbol length.'**
  String get msgInvalidTokenSymbolLength;

  /// No description provided for @msgCannotReadTheSavedTokenListExistingRecords.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the saved token list. Existing records were not overwritten.'**
  String get msgCannotReadTheSavedTokenListExistingRecords;

  /// No description provided for @msgThisTokenHasAlreadyBeenAddedOnThis.
  ///
  /// In en, this message translates to:
  /// **'This token has already been added on this network.'**
  String get msgThisTokenHasAlreadyBeenAddedOnThis;

  /// No description provided for @msgNetworkDisabled.
  ///
  /// In en, this message translates to:
  /// **'Network disabled'**
  String get msgNetworkDisabled;

  /// No description provided for @msgQueryingMore.
  ///
  /// In en, this message translates to:
  /// **'Querying'**
  String get msgQueryingMore;

  /// No description provided for @msgQueryFailed.
  ///
  /// In en, this message translates to:
  /// **'Query failed'**
  String get msgQueryFailed;

  /// No description provided for @msgTronMainnetIdentifierDoesNotMatchTheProtocol.
  ///
  /// In en, this message translates to:
  /// **'TRON mainnet identifier does not match the protocol.'**
  String get msgTronMainnetIdentifierDoesNotMatchTheProtocol;

  /// No description provided for @msgEnterTheNetworkNameAndNativeCurrencySymbol.
  ///
  /// In en, this message translates to:
  /// **'Enter the network name and native currency symbol.'**
  String get msgEnterTheNetworkNameAndNativeCurrencySymbol;

  /// No description provided for @msgEnterAValidHttpHttpsUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTP / HTTPS URL.'**
  String get msgEnterAValidHttpHttpsUrl;

  /// No description provided for @msgCannotAccessKeychainQuitRebuildAndRunThe.
  ///
  /// In en, this message translates to:
  /// **'Cannot access Keychain (-34018). Quit, rebuild and run the app. Hot reload cannot update native signing permissions.'**
  String get msgCannotAccessKeychainQuitRebuildAndRunThe;

  /// No description provided for @msgCannotAccessSecureDeviceStorageCheckThatKeychain.
  ///
  /// In en, this message translates to:
  /// **'Cannot access secure device storage. Check that Keychain is unlocked and access is allowed.'**
  String get msgCannotAccessSecureDeviceStorageCheckThatKeychain;

  /// No description provided for @msgCannotReadSavedNetworkSettingsCheckTheStored.
  ///
  /// In en, this message translates to:
  /// **'Cannot read saved network settings. Check the stored configuration.'**
  String get msgCannotReadSavedNetworkSettingsCheckTheStored;

  /// No description provided for @msgAccountIndexIsOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Account index is out of range.'**
  String get msgAccountIndexIsOutOfRange;

  /// No description provided for @msgInvalidRecoveryPhraseCheckTheWordsAndTheir.
  ///
  /// In en, this message translates to:
  /// **'Invalid recovery phrase. Check the words and their order.'**
  String get msgInvalidRecoveryPhraseCheckTheWordsAndTheir;

  /// No description provided for @msgCannotDeriveTheEvmPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Cannot derive the EVM private key.'**
  String get msgCannotDeriveTheEvmPrivateKey;

  /// No description provided for @msgInvalidPrivateKeyEnterHexadecimalCharacters.
  ///
  /// In en, this message translates to:
  /// **'Invalid private key. Enter 64 hexadecimal characters.'**
  String get msgInvalidPrivateKeyEnterHexadecimalCharacters;

  /// No description provided for @msgPrivateKeyValueIsOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Private key value is out of range.'**
  String get msgPrivateKeyValueIsOutOfRange;

  /// No description provided for @msgInvalidPrivateKeyCannotCreateAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Invalid private key. Cannot create an account.'**
  String get msgInvalidPrivateKeyCannotCreateAnAccount;

  /// No description provided for @msgBinance.
  ///
  /// In en, this message translates to:
  /// **'Binance'**
  String get msgBinance;

  /// No description provided for @msgTron.
  ///
  /// In en, this message translates to:
  /// **'TRON'**
  String get msgTron;

  /// RPC 链不匹配：预期 {p0}，实际 {p1}。
  ///
  /// In en, this message translates to:
  /// **'RPC network mismatch: expected {p0}, received {p1}.'**
  String msgRpcNetworkMismatchExpectedReceived(String p0, String p1);

  /// 全部 {p0} 个 RPC 节点均不可用，请稍后重试或编辑节点列表。
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{The RPC endpoint is unavailable.} other{All {p0} RPC endpoints are unavailable.}} Try again later or edit the endpoint list.'**
  String msgAllRpcEndpointsAreUnavailableTryAgainLater(int p0);

  /// No description provided for @msgTheTokenAndNetworkDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The token and network do not match.'**
  String get msgTheTokenAndNetworkDoNotMatch;

  /// No description provided for @msgTheRpcReturnedADifferentTransactionHash.
  ///
  /// In en, this message translates to:
  /// **'The RPC returned a different transaction hash.'**
  String get msgTheRpcReturnedADifferentTransactionHash;

  /// No description provided for @msgBroadcastStatusIsUncertainCheckTheTransactionHash.
  ///
  /// In en, this message translates to:
  /// **'Broadcast status is uncertain. Check the transaction hash before trying again to avoid duplicate transfers.'**
  String get msgBroadcastStatusIsUncertainCheckTheTransactionHash;

  /// 请输入有效金额，最多支持 {p0} 位小数。
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount with at most {p0, plural, one{{p0} decimal place} other{{p0} decimal places}}.'**
  String msgEnterAValidAmountWithAtMostDecimal(int p0);

  /// No description provided for @msgMainWallet.
  ///
  /// In en, this message translates to:
  /// **'Main wallet'**
  String get msgMainWallet;

  /// No description provided for @msgNoNetworkSelected.
  ///
  /// In en, this message translates to:
  /// **'No network selected'**
  String get msgNoNetworkSelected;

  /// No description provided for @msgChooseANetworkToView.
  ///
  /// In en, this message translates to:
  /// **'Choose a network to view'**
  String get msgChooseANetworkToView;

  /// No description provided for @msgRpcNotConnected.
  ///
  /// In en, this message translates to:
  /// **'RPC not connected'**
  String get msgRpcNotConnected;

  /// No description provided for @msgNativeAsset.
  ///
  /// In en, this message translates to:
  /// **'Native asset'**
  String get msgNativeAsset;

  /// No description provided for @msgConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get msgConnectionFailed;

  /// No description provided for @msgAwaitingSync.
  ///
  /// In en, this message translates to:
  /// **'Awaiting sync'**
  String get msgAwaitingSync;

  /// No description provided for @msgWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get msgWallet;

  /// No description provided for @msgRpcRequestTimedOutCheckTheUrlOr.
  ///
  /// In en, this message translates to:
  /// **'RPC request timed out. Check the URL or try another endpoint.'**
  String get msgRpcRequestTimedOutCheckTheUrlOr;

  /// No description provided for @msgRpcRequestFailedCheckTheNetworkEndpointOr.
  ///
  /// In en, this message translates to:
  /// **'RPC request failed. Check the network, endpoint or credentials.'**
  String get msgRpcRequestFailedCheckTheNetworkEndpointOr;

  /// {p0} 连接失败，可在设置中修改 RPC 或重试。
  ///
  /// In en, this message translates to:
  /// **'Could not connect to {p0}. Edit RPC settings or retry.'**
  String msgCouldNotConnectToEditRpcSettingsOr(String p0);

  /// No description provided for @msgTheAccountHasChangedReopenThisAsset.
  ///
  /// In en, this message translates to:
  /// **'The account has changed. Reopen this asset.'**
  String get msgTheAccountHasChangedReopenThisAsset;

  /// No description provided for @msgCouldNotSaveNetworkSelectionPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not save network selection. Please try again.'**
  String get msgCouldNotSaveNetworkSelectionPleaseTryAgain;

  /// No description provided for @msgPrivateKeyAccountImported.
  ///
  /// In en, this message translates to:
  /// **'Private-key account imported'**
  String get msgPrivateKeyAccountImported;

  /// No description provided for @msgTheAccountWasSavedButCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The account was saved but could not be loaded. Reopen the wallet.'**
  String get msgTheAccountWasSavedButCouldNotBe;

  /// No description provided for @msgCannotReadThisFile.
  ///
  /// In en, this message translates to:
  /// **'Cannot read this file.'**
  String get msgCannotReadThisFile;

  /// No description provided for @msgNoImportableRowsTheHeaderMustContainChain.
  ///
  /// In en, this message translates to:
  /// **'No importable rows. The header must contain chain and private key columns.'**
  String get msgNoImportableRowsTheHeaderMustContainChain;

  /// 成功导入 {p0} 条{p1}。
  ///
  /// In en, this message translates to:
  /// **'Imported {p0, plural, one{{p0} row} other{{p0} rows}}{p1}.'**
  String importedRowSummary(int p0, String p1);

  /// ，{p0} 条失败
  ///
  /// In en, this message translates to:
  /// **'; {p0} failed'**
  String msgFailed(String p0);

  /// No description provided for @msgChain.
  ///
  /// In en, this message translates to:
  /// **'Chain'**
  String get msgChain;

  /// 已选择 {p0}，正在连接 RPC…
  ///
  /// In en, this message translates to:
  /// **'Selected {p0}. Connecting to RPC…'**
  String msgSelectedConnectingToRpc(String p0);

  /// {p0} 网络配置已保存
  ///
  /// In en, this message translates to:
  /// **'{p0} network settings saved'**
  String msgNetworkSettingsSaved(String p0);

  /// No description provided for @msgSwapsAreNotConnectedNoOrderOrSignature.
  ///
  /// In en, this message translates to:
  /// **'Swaps are not connected. No order or signature was created.'**
  String get msgSwapsAreNotConnectedNoOrderOrSignature;

  /// No description provided for @msgUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get msgUnavailable;

  /// No description provided for @msgAddressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get msgAddressCopied;

  /// No description provided for @msgSelectANetworkBeforeSending.
  ///
  /// In en, this message translates to:
  /// **'Select a network before sending.'**
  String get msgSelectANetworkBeforeSending;

  /// 交易已广播：{p0}
  ///
  /// In en, this message translates to:
  /// **'Transaction broadcast: {p0}'**
  String msgTransactionBroadcast(String p0);

  /// No description provided for @msgWalletOperationFailedPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Wallet operation failed. Please try again.'**
  String get msgWalletOperationFailedPleaseTryAgain;

  /// No description provided for @msgMostRecentlyBroadcastTransaction.
  ///
  /// In en, this message translates to:
  /// **'Most recently broadcast transaction'**
  String get msgMostRecentlyBroadcastTransaction;

  /// No description provided for @msgEnterAValidTronAddressStartingWithT.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid TRON address starting with T and a correct checksum.'**
  String get msgEnterAValidTronAddressStartingWithT;

  /// No description provided for @msgTheTronEndpointReturnedAnErrorTryAnother.
  ///
  /// In en, this message translates to:
  /// **'The TRON endpoint returned an error. Try another endpoint or retry later.'**
  String get msgTheTronEndpointReturnedAnErrorTryAnother;

  /// No description provided for @msgTronNetworkMismatchAMainnetEndpointIsRequired.
  ///
  /// In en, this message translates to:
  /// **'TRON network mismatch. A mainnet endpoint is required.'**
  String get msgTronNetworkMismatchAMainnetEndpointIsRequired;

  /// 全部 {p0} 个 TRON 节点均不可用，请稍后重试或编辑节点列表。
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{The TRON endpoint is unavailable.} other{All {p0} TRON endpoints are unavailable.}} Try again later or edit the endpoint list.'**
  String msgAllTronEndpointsAreUnavailableTryAgainLater(int p0);

  /// No description provided for @msgTrcQueryFailedCheckTheContractAndEndpoint.
  ///
  /// In en, this message translates to:
  /// **'TRC20 query failed. Check the contract and endpoint.'**
  String get msgTrcQueryFailedCheckTheContractAndEndpoint;

  /// No description provided for @msgTheTronEndpointReturnedADifferentAccountS.
  ///
  /// In en, this message translates to:
  /// **'The TRON endpoint returned a different account’s balance.'**
  String get msgTheTronEndpointReturnedADifferentAccountS;

  /// No description provided for @msgTheTronEndpointReturnedAnInvalidBalance.
  ///
  /// In en, this message translates to:
  /// **'The TRON endpoint returned an invalid balance.'**
  String get msgTheTronEndpointReturnedAnInvalidBalance;

  /// No description provided for @msgTrxAmountIsOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'TRX amount is out of range.'**
  String get msgTrxAmountIsOutOfRange;

  /// No description provided for @msgTronReferenceBlockIsInvalidOrStaleCheck.
  ///
  /// In en, this message translates to:
  /// **'TRON reference block is invalid or stale. Check your clock and endpoint.'**
  String get msgTronReferenceBlockIsInvalidOrStaleCheck;

  /// No description provided for @msgTheTronEndpointDidNotConfirmTheBroadcast.
  ///
  /// In en, this message translates to:
  /// **'The TRON endpoint did not confirm the broadcast.'**
  String get msgTheTronEndpointDidNotConfirmTheBroadcast;

  /// No description provided for @msgCannotReadTheWalletBookCheckSecureStorage.
  ///
  /// In en, this message translates to:
  /// **'Cannot read the wallet book. Check secure storage.'**
  String get msgCannotReadTheWalletBookCheckSecureStorage;

  /// No description provided for @msgAccount.
  ///
  /// In en, this message translates to:
  /// **'Account 1'**
  String get msgAccount;

  /// 私钥账户 {p0}
  ///
  /// In en, this message translates to:
  /// **'Private-key account {p0}'**
  String msgPrivateKeyAccount(String p0);

  /// No description provided for @msgSavedPrivateKeyAccountDataIsCorrupted.
  ///
  /// In en, this message translates to:
  /// **'Saved private-key account data is corrupted.'**
  String get msgSavedPrivateKeyAccountDataIsCorrupted;

  /// 钱包 {p0}
  ///
  /// In en, this message translates to:
  /// **'Wallet {p0}'**
  String msgWalletMore(String p0);

  /// No description provided for @msgUnsupportedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Unsupported network.'**
  String get msgUnsupportedNetwork;

  /// No description provided for @msgDuplicateEntrySkipped.
  ///
  /// In en, this message translates to:
  /// **'Duplicate entry skipped.'**
  String get msgDuplicateEntrySkipped;

  /// No description provided for @msgOnlyRecoveryPhraseWalletsCanDeriveAdditionalAccounts.
  ///
  /// In en, this message translates to:
  /// **'Only recovery-phrase wallets can derive additional accounts.'**
  String get msgOnlyRecoveryPhraseWalletsCanDeriveAdditionalAccounts;

  /// 账户 {p0}
  ///
  /// In en, this message translates to:
  /// **'Account {p0}'**
  String msgAccountMore(String p0);

  /// No description provided for @msgAccountNotFound.
  ///
  /// In en, this message translates to:
  /// **'Account not found.'**
  String get msgAccountNotFound;

  /// No description provided for @msgWalletNotFound.
  ///
  /// In en, this message translates to:
  /// **'Wallet not found.'**
  String get msgWalletNotFound;

  /// No description provided for @msgUnexpectedErrorPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error. Please try again.'**
  String get msgUnexpectedErrorPleaseTryAgain;

  /// No description provided for @msgSelfCustodyEvmTron.
  ///
  /// In en, this message translates to:
  /// **'Self-custody · EVM / TRON'**
  String get msgSelfCustodyEvmTron;

  /// No description provided for @portfolioOverview.
  ///
  /// In en, this message translates to:
  /// **'Address overview'**
  String get portfolioOverview;

  /// No description provided for @portfolioByCoin.
  ///
  /// In en, this message translates to:
  /// **'By coin'**
  String get portfolioByCoin;

  /// No description provided for @portfolioReferenceValue.
  ///
  /// In en, this message translates to:
  /// **'Reference value'**
  String get portfolioReferenceValue;

  /// No description provided for @portfolioValuedSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Valued subtotal'**
  String get portfolioValuedSubtotal;

  /// No description provided for @portfolioAllAddresses.
  ///
  /// In en, this message translates to:
  /// **'All linked addresses'**
  String get portfolioAllAddresses;

  /// No description provided for @portfolioAllNetworks.
  ///
  /// In en, this message translates to:
  /// **'All enabled networks'**
  String get portfolioAllNetworks;

  /// No description provided for @portfolioAllAssets.
  ///
  /// In en, this message translates to:
  /// **'All assets'**
  String get portfolioAllAssets;

  /// No description provided for @portfolioSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get portfolioSimple;

  /// No description provided for @portfolioDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get portfolioDetailed;

  /// No description provided for @portfolioDisplaySettings.
  ///
  /// In en, this message translates to:
  /// **'Asset display'**
  String get portfolioDisplaySettings;

  /// No description provided for @portfolioDisplayMode.
  ///
  /// In en, this message translates to:
  /// **'Display mode'**
  String get portfolioDisplayMode;

  /// No description provided for @portfolioInitialCount.
  ///
  /// In en, this message translates to:
  /// **'Initial coin count'**
  String get portfolioInitialCount;

  /// No description provided for @portfolioAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get portfolioAll;

  /// No description provided for @portfolioSort.
  ///
  /// In en, this message translates to:
  /// **'Sort assets'**
  String get portfolioSort;

  /// No description provided for @portfolioSortValue.
  ///
  /// In en, this message translates to:
  /// **'Value: high to low'**
  String get portfolioSortValue;

  /// No description provided for @portfolioStableFirst.
  ///
  /// In en, this message translates to:
  /// **'Stablecoins first'**
  String get portfolioStableFirst;

  /// No description provided for @portfolioSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get portfolioSortName;

  /// No description provided for @portfolioHideZero.
  ///
  /// In en, this message translates to:
  /// **'Hide confirmed zero balances'**
  String get portfolioHideZero;

  /// No description provided for @portfolioShowSpam.
  ///
  /// In en, this message translates to:
  /// **'Show suspected spam from indexers'**
  String get portfolioShowSpam;

  /// No description provided for @portfolioExpand.
  ///
  /// In en, this message translates to:
  /// **'Show all ({p0})'**
  String portfolioExpand(String p0);

  /// No description provided for @portfolioCollapse.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get portfolioCollapse;

  /// No description provided for @portfolioSelectCoin.
  ///
  /// In en, this message translates to:
  /// **'Select a coin'**
  String get portfolioSelectCoin;

  /// No description provided for @portfolioSearch.
  ///
  /// In en, this message translates to:
  /// **'Search coins, contracts or networks'**
  String get portfolioSearch;

  /// No description provided for @portfolioChainCount.
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{{p0} chain} other{{p0} chains}}'**
  String portfolioChainCount(int p0);

  /// No description provided for @portfolioCoinCount.
  ///
  /// In en, this message translates to:
  /// **'{p0, plural, one{{p0} coin} other{{p0} coins}}'**
  String portfolioCoinCount(int p0);

  /// No description provided for @portfolioInformation.
  ///
  /// In en, this message translates to:
  /// **'Value and query details'**
  String get portfolioInformation;

  /// No description provided for @portfolioValueExplanation.
  ///
  /// In en, this message translates to:
  /// **'USDT market prices, using 1 USDT ≈ 1 USD. Includes watched and discovered assets on enabled networks only.'**
  String get portfolioValueExplanation;

  /// No description provided for @portfolioVersionExplanation.
  ///
  /// In en, this message translates to:
  /// **'USDT0 and Binance-Peg versions use the USDT reference price. Matching tickers alone never identify an asset.'**
  String get portfolioVersionExplanation;

  /// No description provided for @portfolioCoverage.
  ///
  /// In en, this message translates to:
  /// **'{p0}/{p1} holdings queried · {p2} without a price'**
  String portfolioCoverage(String p0, String p1, String p2);

  /// No description provided for @portfolioPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get portfolioPartial;

  /// No description provided for @portfolioStalePrices.
  ///
  /// In en, this message translates to:
  /// **'Cached prices · update failed'**
  String get portfolioStalePrices;

  /// No description provided for @portfolioNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Price unavailable'**
  String get portfolioNoPrice;

  /// No description provided for @portfolioNoAssets.
  ///
  /// In en, this message translates to:
  /// **'No matching assets'**
  String get portfolioNoAssets;

  /// No description provided for @portfolioShowZero.
  ///
  /// In en, this message translates to:
  /// **'Show zero balances'**
  String get portfolioShowZero;

  /// No description provided for @portfolioRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh balances and prices'**
  String get portfolioRefresh;

  /// No description provided for @portfolioSourceRpc.
  ///
  /// In en, this message translates to:
  /// **'Balance from RPC'**
  String get portfolioSourceRpc;

  /// No description provided for @portfolioSourceIndexer.
  ///
  /// In en, this message translates to:
  /// **'Discovered by indexer'**
  String get portfolioSourceIndexer;

  /// No description provided for @portfolioPriceSource.
  ///
  /// In en, this message translates to:
  /// **'Prices: Binance public USDT markets'**
  String get portfolioPriceSource;

  /// No description provided for @portfolioUpdated.
  ///
  /// In en, this message translates to:
  /// **'Price time: {p0}'**
  String portfolioUpdated(String p0);

  /// No description provided for @portfolioTestnetExcluded.
  ///
  /// In en, this message translates to:
  /// **'Testnet balances are excluded from the value.'**
  String get portfolioTestnetExcluded;

  /// No description provided for @discoveryServices.
  ///
  /// In en, this message translates to:
  /// **'Asset indexers'**
  String get discoveryServices;

  /// No description provided for @discoveryConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure auto-discovery'**
  String get discoveryConfigure;

  /// No description provided for @discoveryNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Auto-discovery not configured'**
  String get discoveryNotConfigured;

  /// No description provided for @discoveryQuerying.
  ///
  /// In en, this message translates to:
  /// **'Discovering assets…'**
  String get discoveryQuerying;

  /// No description provided for @discoveryPartial.
  ///
  /// In en, this message translates to:
  /// **'Discovery is incomplete'**
  String get discoveryPartial;

  /// No description provided for @discoveryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Auto-discovery unavailable'**
  String get discoveryUnavailable;

  /// No description provided for @discoveryLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Continue discovery'**
  String get discoveryLoadMore;

  /// No description provided for @discoveryConfigureProvider.
  ///
  /// In en, this message translates to:
  /// **'Configure {p0}'**
  String discoveryConfigureProvider(String p0);

  /// No description provided for @discoveryGetKey.
  ///
  /// In en, this message translates to:
  /// **'Get an API key'**
  String get discoveryGetKey;

  /// No description provided for @discoveryDocs.
  ///
  /// In en, this message translates to:
  /// **'Official guide'**
  String get discoveryDocs;

  /// No description provided for @discoveryPlans.
  ///
  /// In en, this message translates to:
  /// **'Plans and quotas'**
  String get discoveryPlans;

  /// No description provided for @discoveryApiKey.
  ///
  /// In en, this message translates to:
  /// **'Service API key'**
  String get discoveryApiKey;

  /// No description provided for @discoveryKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Use your own service key, not a wallet private key'**
  String get discoveryKeyHint;

  /// No description provided for @discoveryKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a service API key.'**
  String get discoveryKeyRequired;

  /// No description provided for @discoveryPrivacy.
  ///
  /// In en, this message translates to:
  /// **'When enabled, this service receives the linked public address on selected networks. Keys stay in this device’s secure storage.'**
  String get discoveryPrivacy;

  /// No description provided for @discoveryAssignments.
  ///
  /// In en, this message translates to:
  /// **'Choose networks (replaces their current indexer)'**
  String get discoveryAssignments;

  /// No description provided for @discoveryChooseNetwork.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one supported enabled network.'**
  String get discoveryChooseNetwork;

  /// No description provided for @discoveryTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get discoveryTest;

  /// No description provided for @discoveryConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected. Credentials and response are valid.'**
  String get discoveryConnected;

  /// No description provided for @discoverySaveEnable.
  ///
  /// In en, this message translates to:
  /// **'Save and enable'**
  String get discoverySaveEnable;

  /// No description provided for @discoveryEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get discoveryEnabled;

  /// No description provided for @discoveryDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get discoveryDisabled;

  /// No description provided for @discoveryDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get discoveryDisable;

  /// No description provided for @discoveryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete configuration'**
  String get discoveryDelete;

  /// No description provided for @discoveryEdit.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get discoveryEdit;

  /// No description provided for @discoveryUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Service key rejected. Check the key and plan permissions.'**
  String get discoveryUnauthorized;

  /// No description provided for @discoveryLimited.
  ///
  /// In en, this message translates to:
  /// **'Indexer quota or rate limit reached. Retry later.'**
  String get discoveryLimited;

  /// No description provided for @discoveryResponseInvalid.
  ///
  /// In en, this message translates to:
  /// **'The indexer returned invalid asset data.'**
  String get discoveryResponseInvalid;

  /// No description provided for @discoveryRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the indexer. Watched assets remain available.'**
  String get discoveryRequestFailed;

  /// No description provided for @discoverySettingsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Could not read indexer settings. Existing records have been kept.'**
  String get discoverySettingsUnreadable;

  /// No description provided for @discoverySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save indexer settings. Please retry.'**
  String get discoverySaveFailed;

  /// No description provided for @discoveryUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This indexer does not support the selected network in this app.'**
  String get discoveryUnsupported;

  /// No description provided for @discoveryWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch this token'**
  String get discoveryWatch;

  /// No description provided for @discoveryWatched.
  ///
  /// In en, this message translates to:
  /// **'Token added to watched assets'**
  String get discoveryWatched;

  /// No description provided for @discoveryMoralisGuide.
  ///
  /// In en, this message translates to:
  /// **'Create a Moralis account → copy the Web3 API key → choose Ethereum, Polygon or BNB Chain. View current quotas on the plans page.'**
  String get discoveryMoralisGuide;

  /// No description provided for @discoveryAlchemyGuide.
  ///
  /// In en, this message translates to:
  /// **'Create an Alchemy app → enable Ethereum or Polygon → copy its API key. This app uses the Token API.'**
  String get discoveryAlchemyGuide;

  /// No description provided for @discoveryTronGridGuide.
  ///
  /// In en, this message translates to:
  /// **'Sign in to TronGrid → create an API key → enable TRON Mainnet. This app discovers TRC20 holdings.'**
  String get discoveryTronGridGuide;

  /// No description provided for @discoveryLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. The link has been copied.'**
  String get discoveryLinkCopied;

  /// No description provided for @discoveryNoEnabledNetworks.
  ///
  /// In en, this message translates to:
  /// **'Enable a supported network before configuring discovery.'**
  String get discoveryNoEnabledNetworks;

  /// No description provided for @portfolioAddressDetails.
  ///
  /// In en, this message translates to:
  /// **'Linked addresses'**
  String get portfolioAddressDetails;

  /// No description provided for @portfolioBalanceStatus.
  ///
  /// In en, this message translates to:
  /// **'Balance status'**
  String get portfolioBalanceStatus;

  /// No description provided for @portfolioSpam.
  ///
  /// In en, this message translates to:
  /// **'Suspected spam'**
  String get portfolioSpam;

  /// No description provided for @portfolioNoCoin.
  ///
  /// In en, this message translates to:
  /// **'No coins in this selection'**
  String get portfolioNoCoin;

  /// No description provided for @discoveryNotConfiguredShort.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get discoveryNotConfiguredShort;

  /// No description provided for @settingsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearch;

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Language, display mode, RPC…'**
  String get settingsSearchHint;

  /// No description provided for @settingsQuickLinks.
  ///
  /// In en, this message translates to:
  /// **'Quick settings'**
  String get settingsQuickLinks;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'All settings'**
  String get settingsCategories;

  /// No description provided for @settingsWallets.
  ///
  /// In en, this message translates to:
  /// **'Wallets and accounts'**
  String get settingsWallets;

  /// No description provided for @settingsWalletsHint.
  ///
  /// In en, this message translates to:
  /// **'Manage, create and import'**
  String get settingsWalletsHint;

  /// No description provided for @settingsAssetsHint.
  ///
  /// In en, this message translates to:
  /// **'Display preferences and watched tokens'**
  String get settingsAssetsHint;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Networks and data'**
  String get settingsData;

  /// No description provided for @settingsDataHint.
  ///
  /// In en, this message translates to:
  /// **'Network RPC and asset indexers'**
  String get settingsDataHint;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security and backup'**
  String get settingsSecurity;

  /// No description provided for @settingsSecurityHint.
  ///
  /// In en, this message translates to:
  /// **'Account security and backup guidance'**
  String get settingsSecurityHint;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsGeneralHint.
  ///
  /// In en, this message translates to:
  /// **'Language and appearance'**
  String get settingsGeneralHint;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsLight;

  /// No description provided for @settingsDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsDark;

  /// No description provided for @settingsWatchedTokens.
  ///
  /// In en, this message translates to:
  /// **'Watched tokens'**
  String get settingsWatchedTokens;

  /// No description provided for @settingsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching settings'**
  String get settingsNoResults;

  /// No description provided for @settingsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get settingsClearSearch;

  /// No description provided for @settingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get settingsUnavailable;

  /// No description provided for @settingsNetworkDisabled.
  ///
  /// In en, this message translates to:
  /// **'Not enabled'**
  String get settingsNetworkDisabled;

  /// No description provided for @settingsNetworkEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get settingsNetworkEnabled;

  /// No description provided for @settingsNetworkState.
  ///
  /// In en, this message translates to:
  /// **'Enable network'**
  String get settingsNetworkState;

  /// No description provided for @settingsBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Keep recovery credentials safely offline. Cloud backup is not available yet.'**
  String get settingsBackupHint;

  /// No description provided for @settingsMatchedOption.
  ///
  /// In en, this message translates to:
  /// **'Setting located'**
  String get settingsMatchedOption;

  /// No description provided for @omniImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview OmniVault import'**
  String get omniImportTitle;

  /// No description provided for @omniImportResult.
  ///
  /// In en, this message translates to:
  /// **'OmniVault import results'**
  String get omniImportResult;

  /// No description provided for @omniReading.
  ///
  /// In en, this message translates to:
  /// **'Checking {count} rows…'**
  String omniReading(int count);

  /// No description provided for @omniConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm import'**
  String get omniConfirm;

  /// No description provided for @omniNewWallet.
  ///
  /// In en, this message translates to:
  /// **'New wallets'**
  String get omniNewWallet;

  /// No description provided for @omniAliasesAdded.
  ///
  /// In en, this message translates to:
  /// **'New aliases'**
  String get omniAliasesAdded;

  /// No description provided for @omniDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Duplicates'**
  String get omniDuplicates;

  /// No description provided for @omniSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get omniSkipped;

  /// No description provided for @omniFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get omniFailed;

  /// No description provided for @omniAllRows.
  ///
  /// In en, this message translates to:
  /// **'All rows'**
  String get omniAllRows;

  /// No description provided for @omniNoRows.
  ///
  /// In en, this message translates to:
  /// **'No rows in this category'**
  String get omniNoRows;

  /// No description provided for @omniLine.
  ///
  /// In en, this message translates to:
  /// **'Line {line}'**
  String omniLine(int line);

  /// No description provided for @omniPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get omniPreviousPage;

  /// No description provided for @omniNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get omniNextPage;

  /// No description provided for @omniWalletAliases.
  ///
  /// In en, this message translates to:
  /// **'Wallet aliases'**
  String get omniWalletAliases;

  /// No description provided for @omniHeader.
  ///
  /// In en, this message translates to:
  /// **'The OmniVault CSV must include all seven required columns without duplicate headers.'**
  String get omniHeader;

  /// No description provided for @omniInvalidEncoding.
  ///
  /// In en, this message translates to:
  /// **'The file must use UTF-8 encoding.'**
  String get omniInvalidEncoding;

  /// No description provided for @omniMalformedCsv.
  ///
  /// In en, this message translates to:
  /// **'Invalid CSV quoting at line {line}.'**
  String omniMalformedCsv(int line);

  /// No description provided for @omniColumnCount.
  ///
  /// In en, this message translates to:
  /// **'The number of columns does not match the header.'**
  String get omniColumnCount;

  /// No description provided for @omniInvalidStatus.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized private-key export status.'**
  String get omniInvalidStatus;

  /// No description provided for @omniInvalidIdentity.
  ///
  /// In en, this message translates to:
  /// **'Platform and UID must each contain 1–256 characters without control characters.'**
  String get omniInvalidIdentity;

  /// No description provided for @omniInvalidAddress.
  ///
  /// In en, this message translates to:
  /// **'The source address is invalid for this chain.'**
  String get omniInvalidAddress;

  /// No description provided for @omniAddressMismatch.
  ///
  /// In en, this message translates to:
  /// **'The private key derives a different address.'**
  String get omniAddressMismatch;

  /// No description provided for @omniWalletChanged.
  ///
  /// In en, this message translates to:
  /// **'The wallet book changed. Reopen the file and check it again.'**
  String get omniWalletChanged;

  /// No description provided for @omniStorageError.
  ///
  /// In en, this message translates to:
  /// **'The encrypted wallet database could not complete this operation.'**
  String get omniStorageError;

  /// No description provided for @walletUnlockRequired.
  ///
  /// In en, this message translates to:
  /// **'The wallet needs access to your Mac login keychain. Choose Unlock now to approve access in the macOS dialog.'**
  String get walletUnlockRequired;

  /// No description provided for @walletUnlockNow.
  ///
  /// In en, this message translates to:
  /// **'Unlock now'**
  String get walletUnlockNow;

  /// No description provided for @walletStorageMigrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Import previous wallet data'**
  String get walletStorageMigrationTitle;

  /// No description provided for @walletKeychainQuiet.
  ///
  /// In en, this message translates to:
  /// **'Automatic keychain prompts are paused. Choose Unlock now to approve access in the macOS dialog.'**
  String get walletKeychainQuiet;

  /// No description provided for @walletLegacyStorageInvalid.
  ///
  /// In en, this message translates to:
  /// **'A previous wallet record could not be read. Check the original login keychain and try again.'**
  String get walletLegacyStorageInvalid;

  /// No description provided for @walletStorageMigrationCount.
  ///
  /// In en, this message translates to:
  /// **'macOS still requires access to {count} previous keychain items.'**
  String walletStorageMigrationCount(int count);

  /// No description provided for @walletStorageMigrationAllow.
  ///
  /// In en, this message translates to:
  /// **'Choose Continue import to authorize one previous item now. Choose Always Allow if you want macOS to remember your approval for that item.'**
  String get walletStorageMigrationAllow;

  /// No description provided for @walletStorageMigrationItems.
  ///
  /// In en, this message translates to:
  /// **'View items'**
  String get walletStorageMigrationItems;

  /// No description provided for @walletStorageMigrationContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue import'**
  String get walletStorageMigrationContinue;

  /// No description provided for @walletStorageRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get walletStorageRecheck;

  /// No description provided for @walletStorageOmniWaiting.
  ///
  /// In en, this message translates to:
  /// **'OmniVault device or backup data still needs approval. Enabled automatic sync will resume when those records are available.'**
  String get walletStorageOmniWaiting;

  /// No description provided for @omniRecordTooLarge.
  ///
  /// In en, this message translates to:
  /// **'A CSV record exceeds the supported size.'**
  String get omniRecordTooLarge;

  /// No description provided for @omniSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search wallet, platform, UID, or address prefix'**
  String get omniSearchHint;

  /// No description provided for @omniFileHint.
  ///
  /// In en, this message translates to:
  /// **'OmniVault CSV or a chain and private key CSV/TSV'**
  String get omniFileHint;

  /// No description provided for @transferChooseAsset.
  ///
  /// In en, this message translates to:
  /// **'Choose an asset to send'**
  String get transferChooseAsset;

  /// No description provided for @transferReview.
  ///
  /// In en, this message translates to:
  /// **'Review transfer'**
  String get transferReview;

  /// No description provided for @transferEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get transferEdit;

  /// No description provided for @transferSender.
  ///
  /// In en, this message translates to:
  /// **'From address'**
  String get transferSender;

  /// No description provided for @transferContract.
  ///
  /// In en, this message translates to:
  /// **'Token contract'**
  String get transferContract;

  /// No description provided for @transferFee.
  ///
  /// In en, this message translates to:
  /// **'Estimated network fee'**
  String get transferFee;

  /// No description provided for @transferTronFeeNote.
  ///
  /// In en, this message translates to:
  /// **'The TRX cost may change with available Energy and Bandwidth.'**
  String get transferTronFeeNote;

  /// No description provided for @transferViewTransaction.
  ///
  /// In en, this message translates to:
  /// **'View transaction'**
  String get transferViewTransaction;

  /// No description provided for @transferInvalidRecipient.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid recipient address for this network.'**
  String get transferInvalidRecipient;

  /// No description provided for @transferAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The amount is too large for this network.'**
  String get transferAmountTooLarge;

  /// No description provided for @transferSimulationFailed.
  ///
  /// In en, this message translates to:
  /// **'The network rejected the transfer simulation. Check the amount and recipient.'**
  String get transferSimulationFailed;

  /// No description provided for @transferTokenDecimalsChanged.
  ///
  /// In en, this message translates to:
  /// **'The token contract reports a different precision. Refresh its details before sending.'**
  String get transferTokenDecimalsChanged;

  /// No description provided for @transferFeeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The network fee could not be estimated. Try again or check the RPC endpoint.'**
  String get transferFeeUnavailable;

  /// No description provided for @transferInsufficientFee.
  ///
  /// In en, this message translates to:
  /// **'The native balance is too low to cover this transfer and its network fee.'**
  String get transferInsufficientFee;

  /// No description provided for @transferReviewExpired.
  ///
  /// In en, this message translates to:
  /// **'Review the transfer again before signing.'**
  String get transferReviewExpired;

  /// No description provided for @walletBalancesTitle.
  ///
  /// In en, this message translates to:
  /// **'All wallet balances'**
  String get walletBalancesTitle;

  /// No description provided for @walletBalancesStarted.
  ///
  /// In en, this message translates to:
  /// **'Scan started {time}'**
  String walletBalancesStarted(String time);

  /// No description provided for @walletBalancesChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get walletBalancesChecking;

  /// No description provided for @walletBalancesPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get walletBalancesPaused;

  /// No description provided for @walletBalancesFinished.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get walletBalancesFinished;

  /// No description provided for @walletBalancesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Wallet list could not be loaded'**
  String get walletBalancesLoadFailed;

  /// No description provided for @walletBalancesProgress.
  ///
  /// In en, this message translates to:
  /// **'{state} · {checked} / {total} accounts'**
  String walletBalancesProgress(String state, int checked, int total);

  /// No description provided for @walletBalancesScope.
  ///
  /// In en, this message translates to:
  /// **'Ranked by estimated USD value. Chain-specific wallets use their source chain. Other wallets use enabled networks. Checks native coins, built-in and watched tokens, and configured token discovery. Testnet assets are excluded from USD totals.'**
  String get walletBalancesScope;

  /// No description provided for @walletBalancesIncompleteCount.
  ///
  /// In en, this message translates to:
  /// **'{count} accounts with incomplete results'**
  String walletBalancesIncompleteCount(int count);

  /// No description provided for @walletBalancesPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get walletBalancesPause;

  /// No description provided for @walletBalancesResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get walletBalancesResume;

  /// No description provided for @walletBalancesBackground.
  ///
  /// In en, this message translates to:
  /// **'Continue in background'**
  String get walletBalancesBackground;

  /// No description provided for @walletBalancesNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No networks to check'**
  String get walletBalancesNoNetwork;

  /// No description provided for @walletBalancesQueryIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Balance or token discovery incomplete'**
  String get walletBalancesQueryIncomplete;

  /// No description provided for @walletBalancesTokenListError.
  ///
  /// In en, this message translates to:
  /// **'Saved token list unavailable'**
  String get walletBalancesTokenListError;

  /// No description provided for @walletBalancesMissingPrices.
  ///
  /// In en, this message translates to:
  /// **'Prices missing'**
  String get walletBalancesMissingPrices;

  /// No description provided for @walletBalancesNoHoldings.
  ///
  /// In en, this message translates to:
  /// **'No balances in the checked assets.'**
  String get walletBalancesNoHoldings;

  /// No description provided for @walletBalancesWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first result…'**
  String get walletBalancesWaiting;

  /// No description provided for @walletBalancesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No wallets to check.'**
  String get walletBalancesEmpty;

  /// No description provided for @omniPoolTitle.
  ///
  /// In en, this message translates to:
  /// **'OmniVault address pools'**
  String get omniPoolTitle;

  /// No description provided for @omniProjectAdd.
  ///
  /// In en, this message translates to:
  /// **'Add connection'**
  String get omniProjectAdd;

  /// No description provided for @omniProjectName.
  ///
  /// In en, this message translates to:
  /// **'Connection name'**
  String get omniProjectName;

  /// No description provided for @omniProjectNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name of 1–64 characters.'**
  String get omniProjectNameError;

  /// No description provided for @omniProjectRename.
  ///
  /// In en, this message translates to:
  /// **'Rename connection'**
  String get omniProjectRename;

  /// No description provided for @omniProjectArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive connection'**
  String get omniProjectArchive;

  /// No description provided for @omniProjectRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore connection'**
  String get omniProjectRestore;

  /// No description provided for @omniProjectArchiveList.
  ///
  /// In en, this message translates to:
  /// **'Archived connections'**
  String get omniProjectArchiveList;

  /// No description provided for @omniProjectActive.
  ///
  /// In en, this message translates to:
  /// **'Active connections'**
  String get omniProjectActive;

  /// No description provided for @omniProjectArchived.
  ///
  /// In en, this message translates to:
  /// **'Connection archived.'**
  String get omniProjectArchived;

  /// No description provided for @omniProjectRestored.
  ///
  /// In en, this message translates to:
  /// **'Connection restored.'**
  String get omniProjectRestored;

  /// No description provided for @omniProjectExists.
  ///
  /// In en, this message translates to:
  /// **'This connection is already saved.'**
  String get omniProjectExists;

  /// No description provided for @omniProjectExistsArchived.
  ///
  /// In en, this message translates to:
  /// **'This connection is archived. Use Restore connection to show it in the project list.'**
  String get omniProjectExistsArchived;

  /// No description provided for @omniProjectSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by connection, host, platform name or code'**
  String get omniProjectSearch;

  /// No description provided for @omniProjectEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add an OmniVault connection to view its platforms.'**
  String get omniProjectEmpty;

  /// No description provided for @omniProjectNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching connections or platforms.'**
  String get omniProjectNoResults;

  /// No description provided for @omniProjectUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get omniProjectUnchecked;

  /// No description provided for @omniProjectConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get omniProjectConnecting;

  /// No description provided for @omniProjectConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get omniProjectConnected;

  /// No description provided for @omniProjectPending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting authorization'**
  String get omniProjectPending;

  /// No description provided for @omniProjectUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Connection check failed'**
  String get omniProjectUnavailable;

  /// No description provided for @omniProjectCheckTime.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}'**
  String omniProjectCheckTime(String time);

  /// No description provided for @omniProjectCacheTime.
  ///
  /// In en, this message translates to:
  /// **'Platform list verified {time}'**
  String omniProjectCacheTime(String time);

  /// No description provided for @omniProjectInventoryTime.
  ///
  /// In en, this message translates to:
  /// **'Inventory synced {time}'**
  String omniProjectInventoryTime(String time);

  /// No description provided for @omniPoolSetupHelp.
  ///
  /// In en, this message translates to:
  /// **'Register this device in OmniVault under Address pools → Inventory and devices, then grant access to its platforms. Check the server fingerprint through a separate trusted channel.'**
  String get omniPoolSetupHelp;

  /// No description provided for @omniPoolDevice.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get omniPoolDevice;

  /// No description provided for @omniPoolFingerprint.
  ///
  /// In en, this message translates to:
  /// **'SHA-256 fingerprint'**
  String get omniPoolFingerprint;

  /// No description provided for @omniPoolCopyPublicKey.
  ///
  /// In en, this message translates to:
  /// **'Copy device public key'**
  String get omniPoolCopyPublicKey;

  /// No description provided for @omniPoolServerKey.
  ///
  /// In en, this message translates to:
  /// **'Server public key (PEM)'**
  String get omniPoolServerKey;

  /// No description provided for @omniPoolConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get omniPoolConnect;

  /// No description provided for @omniPoolConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection settings'**
  String get omniPoolConnection;

  /// No description provided for @omniPoolNoPlatforms.
  ///
  /// In en, this message translates to:
  /// **'This device has no platform grants.'**
  String get omniPoolNoPlatforms;

  /// No description provided for @omniPoolRefreshPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Refresh platforms'**
  String get omniPoolRefreshPlatforms;

  /// No description provided for @omniPoolCreate.
  ///
  /// In en, this message translates to:
  /// **'Create platform recovery phrase'**
  String get omniPoolCreate;

  /// No description provided for @omniPoolExportMnemonic.
  ///
  /// In en, this message translates to:
  /// **'Export platform recovery phrase'**
  String get omniPoolExportMnemonic;

  /// No description provided for @omniPoolExportHelp.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this phrase can control the addresses it generated. Keep it offline.'**
  String get omniPoolExportHelp;

  /// No description provided for @omniPoolSeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase'**
  String get omniPoolSeedLabel;

  /// No description provided for @omniPoolActiveSeed.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get omniPoolActiveSeed;

  /// No description provided for @omniPoolHistoricalSeed.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get omniPoolHistoricalSeed;

  /// No description provided for @omniPoolRevealMnemonic.
  ///
  /// In en, this message translates to:
  /// **'Verify and show phrase'**
  String get omniPoolRevealMnemonic;

  /// No description provided for @omniPoolExportAuthReason.
  ///
  /// In en, this message translates to:
  /// **'Show the platform recovery phrase'**
  String get omniPoolExportAuthReason;

  /// No description provided for @omniPoolExportAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'Identity verification failed. Try again.'**
  String get omniPoolExportAuthFailed;

  /// No description provided for @omniPoolExportAuthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'macOS identity verification is currently unavailable.'**
  String get omniPoolExportAuthUnavailable;

  /// No description provided for @omniPoolCopyMnemonic.
  ///
  /// In en, this message translates to:
  /// **'Copy recovery phrase'**
  String get omniPoolCopyMnemonic;

  /// No description provided for @omniPoolSeedCopied.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase copied'**
  String get omniPoolSeedCopied;

  /// No description provided for @omniPoolExportError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the platform recovery phrase.'**
  String get omniPoolExportError;

  /// No description provided for @omniPoolCopySeedError.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the recovery phrase.'**
  String get omniPoolCopySeedError;

  /// No description provided for @omniPoolWriteWords.
  ///
  /// In en, this message translates to:
  /// **'Keep these words offline and enter words 3 and 18 to continue.'**
  String get omniPoolWriteWords;

  /// No description provided for @omniPoolWord.
  ///
  /// In en, this message translates to:
  /// **'Word {index}'**
  String omniPoolWord(int index);

  /// No description provided for @omniPoolCount.
  ///
  /// In en, this message translates to:
  /// **'Count (1–1,000)'**
  String get omniPoolCount;

  /// No description provided for @omniPoolGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate addresses'**
  String get omniPoolGenerate;

  /// No description provided for @omniPoolUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get omniPoolUpload;

  /// No description provided for @omniPoolUploadPublicHelp.
  ///
  /// In en, this message translates to:
  /// **'Upload sends only public addresses and their inventory identifiers. Your private keys and recovery phrases stay on this device.'**
  String get omniPoolUploadPublicHelp;

  /// No description provided for @omniPoolUploadAll.
  ///
  /// In en, this message translates to:
  /// **'Upload all ready batches ({count})'**
  String omniPoolUploadAll(int count);

  /// No description provided for @omniPoolUploadProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading batches ({uploaded}/{total})…'**
  String omniPoolUploadProgress(int uploaded, int total);

  /// No description provided for @omniPoolUploadResult.
  ///
  /// In en, this message translates to:
  /// **'Upload confirmed for {uploaded} of {total} batches.'**
  String omniPoolUploadResult(int uploaded, int total);

  /// No description provided for @omniPoolCheckLocalBatch.
  ///
  /// In en, this message translates to:
  /// **'Check local batch and backup'**
  String get omniPoolCheckLocalBatch;

  /// No description provided for @omniPoolCheckRemoteBatch.
  ///
  /// In en, this message translates to:
  /// **'Check whether OmniVault already has the batch'**
  String get omniPoolCheckRemoteBatch;

  /// No description provided for @omniPoolSendBatch.
  ///
  /// In en, this message translates to:
  /// **'Send public addresses and wait for confirmation'**
  String get omniPoolSendBatch;

  /// No description provided for @omniPoolSaveReceipt.
  ///
  /// In en, this message translates to:
  /// **'Save the upload confirmation locally'**
  String get omniPoolSaveReceipt;

  /// No description provided for @omniPoolStepFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed step · {step}'**
  String omniPoolStepFailed(String step);

  /// No description provided for @omniPoolRequestTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timed out waiting for a response from OmniVault.'**
  String get omniPoolRequestTimeout;

  /// No description provided for @omniPoolRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'OmniVault rejected the request.'**
  String get omniPoolRequestRejected;

  /// No description provided for @omniPoolRecheckReceipt.
  ///
  /// In en, this message translates to:
  /// **'Check whether OmniVault received the batch'**
  String get omniPoolRecheckReceipt;

  /// No description provided for @omniPoolBatchConflict.
  ///
  /// In en, this message translates to:
  /// **'OmniVault already has a batch with this ID and different contents.'**
  String get omniPoolBatchConflict;

  /// No description provided for @omniPoolAddressReserved.
  ///
  /// In en, this message translates to:
  /// **'An address in this batch is already reserved by OmniVault.'**
  String get omniPoolAddressReserved;

  /// No description provided for @omniPoolAddressIssued.
  ///
  /// In en, this message translates to:
  /// **'An address in this batch has already been issued by OmniVault.'**
  String get omniPoolAddressIssued;

  /// No description provided for @omniPoolAddressInInventory.
  ///
  /// In en, this message translates to:
  /// **'An address in this batch is already in OmniVault inventory.'**
  String get omniPoolAddressInInventory;

  /// No description provided for @omniPoolInvalidBatch.
  ///
  /// In en, this message translates to:
  /// **'OmniVault rejected the batch format. Check the batch ID, chain, addresses and wallet identifiers.'**
  String get omniPoolInvalidBatch;

  /// No description provided for @omniPoolReplayError.
  ///
  /// In en, this message translates to:
  /// **'OmniVault reported a duplicate request ID or unavailable replay protection.'**
  String get omniPoolReplayError;

  /// No description provided for @omniWireDeviceAuth.
  ///
  /// In en, this message translates to:
  /// **'OmniVault returned HTTP 401. Check device registration, the device public key and this device’s clock.'**
  String get omniWireDeviceAuth;

  /// No description provided for @omniWireEndpoint.
  ///
  /// In en, this message translates to:
  /// **'The requested wallet device endpoint is unavailable. Check the HTTPS address and server version.'**
  String get omniWireEndpoint;

  /// No description provided for @omniWireRedirect.
  ///
  /// In en, this message translates to:
  /// **'OmniVault returned a redirect. Use the final HTTPS server address.'**
  String get omniWireRedirect;

  /// No description provided for @omniWireUnavailable.
  ///
  /// In en, this message translates to:
  /// **'OmniVault or its gateway is temporarily unavailable.'**
  String get omniWireUnavailable;

  /// No description provided for @omniWireRefillExpired.
  ///
  /// In en, this message translates to:
  /// **'The refill lease has expired.'**
  String get omniWireRefillExpired;

  /// No description provided for @omniWireRefillChanged.
  ///
  /// In en, this message translates to:
  /// **'The refill is no longer needed under the current inventory or policy.'**
  String get omniWireRefillChanged;

  /// No description provided for @omniWireRefillMissing.
  ///
  /// In en, this message translates to:
  /// **'OmniVault no longer has this refill job.'**
  String get omniWireRefillMissing;

  /// No description provided for @omniWireRefillMismatch.
  ///
  /// In en, this message translates to:
  /// **'The batch chain or address count does not match the refill job.'**
  String get omniWireRefillMismatch;

  /// No description provided for @omniAutoPending.
  ///
  /// In en, this message translates to:
  /// **'Automatic refill pending'**
  String get omniAutoPending;

  /// No description provided for @omniAutoManaged.
  ///
  /// In en, this message translates to:
  /// **'Use Check now to resume this automatic refill batch.'**
  String get omniAutoManaged;

  /// No description provided for @omniPoolReceiptUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Batch receipt unconfirmed. Retrying checks whether this batch is already in inventory first.'**
  String get omniPoolReceiptUnconfirmed;

  /// No description provided for @omniPoolRequestId.
  ///
  /// In en, this message translates to:
  /// **'Request ID {id}'**
  String omniPoolRequestId(String id);

  /// No description provided for @omniPoolBackupVerified.
  ///
  /// In en, this message translates to:
  /// **'The local encrypted backup was saved and verified.'**
  String get omniPoolBackupVerified;

  /// No description provided for @omniPoolGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated {count} public addresses on {chain}.'**
  String omniPoolGenerated(int count, String chain);

  /// No description provided for @omniPoolViewBatchAddresses.
  ///
  /// In en, this message translates to:
  /// **'View addresses'**
  String get omniPoolViewBatchAddresses;

  /// No description provided for @omniPoolBatchAddressCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 address} other{{count} addresses}}'**
  String omniPoolBatchAddressCount(int count);

  /// No description provided for @omniPoolBatchReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the public addresses in this local batch.'**
  String get omniPoolBatchReadError;

  /// No description provided for @omniPoolBatchId.
  ///
  /// In en, this message translates to:
  /// **'Batch ID {id}'**
  String omniPoolBatchId(String id);

  /// No description provided for @omniPoolUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get omniPoolUploaded;

  /// No description provided for @omniPoolReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to upload'**
  String get omniPoolReady;

  /// No description provided for @omniPoolBatches.
  ///
  /// In en, this message translates to:
  /// **'Local batches'**
  String get omniPoolBatches;

  /// No description provided for @omniPoolNeedsBackup.
  ///
  /// In en, this message translates to:
  /// **'Verified backup required'**
  String get omniPoolNeedsBackup;

  /// No description provided for @omniPoolBackup.
  ///
  /// In en, this message translates to:
  /// **'Save local encrypted backup'**
  String get omniPoolBackup;

  /// No description provided for @omniPoolBackupCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a separate backup'**
  String get omniPoolBackupCopy;

  /// No description provided for @omniPoolRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup file'**
  String get omniPoolRestore;

  /// No description provided for @omniPoolBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'Platform recovery phrases and address batches restored.'**
  String get omniPoolBackupRestored;

  /// No description provided for @omniPoolRestoreHelp.
  ///
  /// In en, this message translates to:
  /// **'To recover this platform, open the same OmniVault connection and platform in a wallet with no local platform wallet, then choose Restore from backup file.'**
  String get omniPoolRestoreHelp;

  /// No description provided for @omniPoolChooseBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose the platform’s .akpool file and enter the password used to create the backup.'**
  String get omniPoolChooseBackupHelp;

  /// No description provided for @omniPoolPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Backup passphrase (12+ characters)'**
  String get omniPoolPassphrase;

  /// No description provided for @omniPoolConfirmPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Confirm backup passphrase'**
  String get omniPoolConfirmPassphrase;

  /// No description provided for @omniPoolContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get omniPoolContinue;

  /// No description provided for @omniPoolSync.
  ///
  /// In en, this message translates to:
  /// **'Sync inventory and addresses'**
  String get omniPoolSync;

  /// No description provided for @omniPoolSyncLogs.
  ///
  /// In en, this message translates to:
  /// **'Sync logs'**
  String get omniPoolSyncLogs;

  /// No description provided for @omniPoolLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sync or upload logs for this platform yet.'**
  String get omniPoolLogEmpty;

  /// No description provided for @omniPoolLogReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the local sync log.'**
  String get omniPoolLogReadError;

  /// No description provided for @omniPoolLogSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get omniPoolLogSucceeded;

  /// No description provided for @omniPoolLogRunning.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get omniPoolLogRunning;

  /// No description provided for @omniPoolLogInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get omniPoolLogInterrupted;

  /// No description provided for @omniPoolLogBatchMissing.
  ///
  /// In en, this message translates to:
  /// **'Batch was not yet in inventory'**
  String get omniPoolLogBatchMissing;

  /// No description provided for @omniPoolLogRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get omniPoolLogRequest;

  /// No description provided for @omniPoolLogPage.
  ///
  /// In en, this message translates to:
  /// **'Address page {page} · {count} addresses'**
  String omniPoolLogPage(int page, int count);

  /// No description provided for @omniPoolLogSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Saved local inventory snapshot · {count} addresses'**
  String omniPoolLogSnapshot(int count);

  /// No description provided for @omniPoolLogCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy log'**
  String get omniPoolLogCopy;

  /// No description provided for @omniPoolLogCopied.
  ///
  /// In en, this message translates to:
  /// **'Log copied'**
  String get omniPoolLogCopied;

  /// No description provided for @omniPoolAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get omniPoolAvailable;

  /// No description provided for @omniPoolAllocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get omniPoolAllocated;

  /// No description provided for @omniPoolDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get omniPoolDisabled;

  /// No description provided for @omniPoolThreshold.
  ///
  /// In en, this message translates to:
  /// **'Alert threshold'**
  String get omniPoolThreshold;

  /// No description provided for @omniPoolOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get omniPoolOrder;

  /// No description provided for @omniPoolRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get omniPoolRetry;

  /// No description provided for @omniPoolConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Check the HTTPS address, public key and verified fingerprint.'**
  String get omniPoolConnectionError;

  /// No description provided for @omniPoolAccessError.
  ///
  /// In en, this message translates to:
  /// **'Check the device registration and platform grant in OmniVault.'**
  String get omniPoolAccessError;

  /// No description provided for @omniPoolNetworkError.
  ///
  /// In en, this message translates to:
  /// **'OmniVault could not be reached. Try again.'**
  String get omniPoolNetworkError;

  /// No description provided for @omniPoolVerificationError.
  ///
  /// In en, this message translates to:
  /// **'OmniVault data could not be verified. The saved records are intact.'**
  String get omniPoolVerificationError;

  /// No description provided for @omniPoolBackupError.
  ///
  /// In en, this message translates to:
  /// **'Backup verification failed. Check the file, passphrase and selected platform.'**
  String get omniPoolBackupError;

  /// No description provided for @omniPoolInputError.
  ///
  /// In en, this message translates to:
  /// **'Check the recovery phrase or enter a count from 1 to 1,000.'**
  String get omniPoolInputError;

  /// No description provided for @omniPoolError.
  ///
  /// In en, this message translates to:
  /// **'The address pool operation failed. Check the connection or local storage and retry.'**
  String get omniPoolError;

  /// No description provided for @omniPoolPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get omniPoolPlatform;

  /// No description provided for @omniPoolChain.
  ///
  /// In en, this message translates to:
  /// **'Chain'**
  String get omniPoolChain;

  /// No description provided for @omniPoolAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get omniPoolAddresses;

  /// No description provided for @omniPoolAllChains.
  ///
  /// In en, this message translates to:
  /// **'All chains'**
  String get omniPoolAllChains;

  /// No description provided for @omniDashboardNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Inventory not synced yet'**
  String get omniDashboardNotSynced;

  /// No description provided for @omniDirectoryInventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory overview'**
  String get omniDirectoryInventoryTitle;

  /// No description provided for @omniDirectoryRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh inventory'**
  String get omniDirectoryRefresh;

  /// No description provided for @omniDirectoryConnections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get omniDirectoryConnections;

  /// No description provided for @omniDirectoryScope.
  ///
  /// In en, this message translates to:
  /// **'Connections and platforms'**
  String get omniDirectoryScope;

  /// No description provided for @omniDirectoryPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Platforms'**
  String get omniDirectoryPlatforms;

  /// No description provided for @omniDirectoryCovered.
  ///
  /// In en, this message translates to:
  /// **'reporting'**
  String get omniDirectoryCovered;

  /// No description provided for @omniDirectoryNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Awaiting sync'**
  String get omniDirectoryNotSynced;

  /// No description provided for @omniDirectoryCacheFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the saved inventory.'**
  String get omniDirectoryCacheFailed;

  /// No description provided for @omniDirectoryRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Some platforms could not refresh. Their last verified inventory is shown when available.'**
  String get omniDirectoryRefreshFailed;

  /// No description provided for @omniDirectoryPlatformFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed'**
  String get omniDirectoryPlatformFailed;

  /// No description provided for @omniDashboardAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Device authorized'**
  String get omniDashboardAuthorized;

  /// No description provided for @omniDashboardLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low inventory'**
  String get omniDashboardLowStock;

  /// No description provided for @omniDashboardBatchOverview.
  ///
  /// In en, this message translates to:
  /// **'Batch overview'**
  String get omniDashboardBatchOverview;

  /// No description provided for @omniDashboardBatchUnit.
  ///
  /// In en, this message translates to:
  /// **'Local batches'**
  String get omniDashboardBatchUnit;

  /// No description provided for @omniDashboardNeedsBackup.
  ///
  /// In en, this message translates to:
  /// **'Awaiting backup'**
  String get omniDashboardNeedsBackup;

  /// No description provided for @omniDashboardBatchActions.
  ///
  /// In en, this message translates to:
  /// **'Manual generation'**
  String get omniDashboardBatchActions;

  /// No description provided for @omniDashboardViewTab.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get omniDashboardViewTab;

  /// No description provided for @omniDashboardOperationsTab.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get omniDashboardOperationsTab;

  /// No description provided for @omniDashboardBackupActions.
  ///
  /// In en, this message translates to:
  /// **'Backup and recovery phrases'**
  String get omniDashboardBackupActions;

  /// No description provided for @omniBackupDetails.
  ///
  /// In en, this message translates to:
  /// **'Backup details and recovery instructions'**
  String get omniBackupDetails;

  /// No description provided for @omniBackupFilePath.
  ///
  /// In en, this message translates to:
  /// **'Backup file path'**
  String get omniBackupFilePath;

  /// No description provided for @omniBackupS3.
  ///
  /// In en, this message translates to:
  /// **'S3 backup'**
  String get omniBackupS3;

  /// No description provided for @omniBackupVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get omniBackupVerified;

  /// No description provided for @omniBackupReadbackVerified.
  ///
  /// In en, this message translates to:
  /// **'Read-back verified'**
  String get omniBackupReadbackVerified;

  /// No description provided for @omniBackupPending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting verification'**
  String get omniBackupPending;

  /// No description provided for @omniDashboardGoToBackup.
  ///
  /// In en, this message translates to:
  /// **'Go to backup'**
  String get omniDashboardGoToBackup;

  /// No description provided for @omniDashboardSyncActions.
  ///
  /// In en, this message translates to:
  /// **'Sync and upload'**
  String get omniDashboardSyncActions;

  /// No description provided for @omniDashboardSyncComplete.
  ///
  /// In en, this message translates to:
  /// **'Inventory and addresses synced.'**
  String get omniDashboardSyncComplete;

  /// No description provided for @omniDashboardOperationStatus.
  ///
  /// In en, this message translates to:
  /// **'Operation status'**
  String get omniDashboardOperationStatus;

  /// No description provided for @omniDashboardUploadQueue.
  ///
  /// In en, this message translates to:
  /// **'Upload individual batches'**
  String get omniDashboardUploadQueue;

  /// No description provided for @omniDashboardBatchDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get omniDashboardBatchDetails;

  /// No description provided for @omniDashboardCount.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get omniDashboardCount;

  /// No description provided for @omniDashboardBatchId.
  ///
  /// In en, this message translates to:
  /// **'Batch ID'**
  String get omniDashboardBatchId;

  /// No description provided for @omniDashboardAddress.
  ///
  /// In en, this message translates to:
  /// **'Public address'**
  String get omniDashboardAddress;

  /// No description provided for @omniDashboardOwner.
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get omniDashboardOwner;

  /// No description provided for @omniDashboardStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get omniDashboardStatus;

  /// No description provided for @omniDashboardActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get omniDashboardActions;

  /// No description provided for @omniDashboardCopyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get omniDashboardCopyAddress;

  /// No description provided for @omniDashboardClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get omniDashboardClearSearch;

  /// No description provided for @omniDashboardRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to} of {total}'**
  String omniDashboardRange(int from, int to, int total);

  /// No description provided for @omniPoolSearchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search address, UID, order or batch'**
  String get omniPoolSearchAddress;

  /// No description provided for @invalidDerivationPath.
  ///
  /// In en, this message translates to:
  /// **'Enter a full path such as m/44\'/60\'/0\'/0/1. Each index must be between 0 and 2147483647, with at most 255 levels.'**
  String get invalidDerivationPath;

  /// No description provided for @duplicateDerivationPath.
  ///
  /// In en, this message translates to:
  /// **'An account in this wallet already uses one of these derivation paths. Choose unused paths for both chains.'**
  String get duplicateDerivationPath;

  /// No description provided for @derivedAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the full derivation path for each chain. EVM networks share the EVM path. The new account will use these paths to derive addresses and sign transactions.'**
  String get derivedAccountHint;

  /// No description provided for @evmDerivationPath.
  ///
  /// In en, this message translates to:
  /// **'EVM derivation path'**
  String get evmDerivationPath;

  /// No description provided for @tronDerivationPath.
  ///
  /// In en, this message translates to:
  /// **'TRON derivation path'**
  String get tronDerivationPath;

  /// No description provided for @legacyAddressMode.
  ///
  /// In en, this message translates to:
  /// **'OmniVault legacy address mode (view only)'**
  String get legacyAddressMode;

  /// No description provided for @legacyAddressWarning.
  ///
  /// In en, this message translates to:
  /// **'Reproduces the old address hash that included 0x04. Matching an old address does not recover control of its funds. These accounts can only display balances; sending, receiving requests and key export are unavailable.'**
  String get legacyAddressWarning;

  /// No description provided for @legacyAddressBadge.
  ///
  /// In en, this message translates to:
  /// **'Legacy hash error · view only'**
  String get legacyAddressBadge;

  /// No description provided for @legacyAddressCannotSign.
  ///
  /// In en, this message translates to:
  /// **'This address uses the old incorrect hash. The derived key controls a different standard address. Transfers and payment requests are unavailable.'**
  String get legacyAddressCannotSign;

  /// No description provided for @legacyStandardAddresses.
  ///
  /// In en, this message translates to:
  /// **'Standard addresses controlled by the derived keys'**
  String get legacyStandardAddresses;

  /// No description provided for @legacyCheckAddress.
  ///
  /// In en, this message translates to:
  /// **'Old address to check (optional)'**
  String get legacyCheckAddress;

  /// No description provided for @legacyCheck.
  ///
  /// In en, this message translates to:
  /// **'Check old address and paths'**
  String get legacyCheck;

  /// No description provided for @legacyMatchStandard.
  ///
  /// In en, this message translates to:
  /// **'A standard address matches. Use the matched path with legacy mode off to add the normal account.'**
  String get legacyMatchStandard;

  /// No description provided for @legacyMatchHash.
  ///
  /// In en, this message translates to:
  /// **'The old hash matches. This confirms the address-generation bug, not control of this address.'**
  String get legacyMatchHash;

  /// No description provided for @legacyMatchNone.
  ///
  /// In en, this message translates to:
  /// **'No match in the supplied path or the three known historical branches. Verify the original phrase and xPub path.'**
  String get legacyMatchNone;

  /// No description provided for @legacyMatchedPath.
  ///
  /// In en, this message translates to:
  /// **'Matched path'**
  String get legacyMatchedPath;

  /// No description provided for @legacyUseMatchedPath.
  ///
  /// In en, this message translates to:
  /// **'Use matched path'**
  String get legacyUseMatchedPath;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Address recovery'**
  String get recoveryTitle;

  /// No description provided for @recoveryIntro.
  ///
  /// In en, this message translates to:
  /// **'Generate and match addresses sequentially on this device, with pause and resume.'**
  String get recoveryIntro;

  /// No description provided for @recoveryMnemonic.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase'**
  String get recoveryMnemonic;

  /// No description provided for @recoveryXpub.
  ///
  /// In en, this message translates to:
  /// **'CHAIN_XPUB (optional, for verification)'**
  String get recoveryXpub;

  /// No description provided for @recoveryPassphrase.
  ///
  /// In en, this message translates to:
  /// **'BIP39 passphrase (optional)'**
  String get recoveryPassphrase;

  /// No description provided for @recoveryTarget.
  ///
  /// In en, this message translates to:
  /// **'Target address (TRON / EVM)'**
  String get recoveryTarget;

  /// No description provided for @recoveryMode.
  ///
  /// In en, this message translates to:
  /// **'Sequential search mode'**
  String get recoveryMode;

  /// No description provided for @recoveryAccountMode.
  ///
  /// In en, this message translates to:
  /// **'Increment account number'**
  String get recoveryAccountMode;

  /// No description provided for @recoveryIndexMode.
  ///
  /// In en, this message translates to:
  /// **'Increment address index'**
  String get recoveryIndexMode;

  /// No description provided for @recoveryAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Increment the account number from the start, checking common branches in order. The final index stays fixed.'**
  String get recoveryAccountHint;

  /// No description provided for @recoveryIndexHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the base path fixed and increment the final address index from the start.'**
  String get recoveryIndexHint;

  /// No description provided for @recoveryBasePath.
  ///
  /// In en, this message translates to:
  /// **'Base derivation path'**
  String get recoveryBasePath;

  /// No description provided for @recoveryFixedIndex.
  ///
  /// In en, this message translates to:
  /// **'Fixed final index'**
  String get recoveryFixedIndex;

  /// No description provided for @recoveryStart.
  ///
  /// In en, this message translates to:
  /// **'Start number'**
  String get recoveryStart;

  /// No description provided for @recoveryEnd.
  ///
  /// In en, this message translates to:
  /// **'End number'**
  String get recoveryEnd;

  /// No description provided for @recoveryCpu.
  ///
  /// In en, this message translates to:
  /// **'Compute load on one core'**
  String get recoveryCpu;

  /// No description provided for @recoveryResources.
  ///
  /// In en, this message translates to:
  /// **'One compute worker alternates work and rest. Unexpected memory growth pauses the search. Tasks and progress are encrypted on this device.'**
  String get recoveryResources;

  /// No description provided for @recoveryStandardOnly.
  ///
  /// In en, this message translates to:
  /// **'Stop only on a standard address match'**
  String get recoveryStandardOnly;

  /// No description provided for @recoveryStartTask.
  ///
  /// In en, this message translates to:
  /// **'Start new task'**
  String get recoveryStartTask;

  /// No description provided for @recoveryResume.
  ///
  /// In en, this message translates to:
  /// **'Resume saved task'**
  String get recoveryResume;

  /// No description provided for @recoveryPause.
  ///
  /// In en, this message translates to:
  /// **'Pause and save'**
  String get recoveryPause;

  /// No description provided for @recoveryNew.
  ///
  /// In en, this message translates to:
  /// **'Clear form'**
  String get recoveryNew;

  /// No description provided for @recoveryHistory.
  ///
  /// In en, this message translates to:
  /// **'Local task history'**
  String get recoveryHistory;

  /// No description provided for @recoveryReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get recoveryReady;

  /// No description provided for @recoveryRunning.
  ///
  /// In en, this message translates to:
  /// **'Searching sequentially'**
  String get recoveryRunning;

  /// No description provided for @recoveryPausing.
  ///
  /// In en, this message translates to:
  /// **'Saving and pausing'**
  String get recoveryPausing;

  /// No description provided for @recoveryPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused, ready to resume'**
  String get recoveryPaused;

  /// No description provided for @recoveryStandardMatch.
  ///
  /// In en, this message translates to:
  /// **'Standard address match'**
  String get recoveryStandardMatch;

  /// No description provided for @recoveryLegacyMatch.
  ///
  /// In en, this message translates to:
  /// **'Legacy hash match only'**
  String get recoveryLegacyMatch;

  /// No description provided for @recoveryExhausted.
  ///
  /// In en, this message translates to:
  /// **'Configured range exhausted'**
  String get recoveryExhausted;

  /// No description provided for @recoveryError.
  ///
  /// In en, this message translates to:
  /// **'Task stopped with an error'**
  String get recoveryError;

  /// No description provided for @recoveryChecked.
  ///
  /// In en, this message translates to:
  /// **'Candidates checked'**
  String get recoveryChecked;

  /// No description provided for @recoveryNext.
  ///
  /// In en, this message translates to:
  /// **'Next sequential number'**
  String get recoveryNext;

  /// No description provided for @recoveryCurrentPath.
  ///
  /// In en, this message translates to:
  /// **'Last checked path'**
  String get recoveryCurrentPath;

  /// No description provided for @recoverySpeed.
  ///
  /// In en, this message translates to:
  /// **'Candidates / second'**
  String get recoverySpeed;

  /// No description provided for @recoveryStandardAddress.
  ///
  /// In en, this message translates to:
  /// **'Standard address of the derived key'**
  String get recoveryStandardAddress;

  /// No description provided for @recoveryLegacyAddress.
  ///
  /// In en, this message translates to:
  /// **'Legacy algorithm address'**
  String get recoveryLegacyAddress;

  /// No description provided for @recoveryVerification.
  ///
  /// In en, this message translates to:
  /// **'CHAIN_XPUB verification'**
  String get recoveryVerification;

  /// No description provided for @recoveryXpubStandard.
  ///
  /// In en, this message translates to:
  /// **'The configured xPub matches the standard target address at the verification index.'**
  String get recoveryXpubStandard;

  /// No description provided for @recoveryXpubLegacy.
  ///
  /// In en, this message translates to:
  /// **'The configured xPub matches only the legacy incorrect hash at the verification index.'**
  String get recoveryXpubLegacy;

  /// No description provided for @recoveryXpubNone.
  ///
  /// In en, this message translates to:
  /// **'The configured xPub does not match the target at the current verification index.'**
  String get recoveryXpubNone;

  /// No description provided for @recoveryOriginMismatch.
  ///
  /// In en, this message translates to:
  /// **'The phrase does not match the xPub at the current base branch. This is not proof of a recovered key.'**
  String get recoveryOriginMismatch;

  /// No description provided for @recoveryWarning.
  ///
  /// In en, this message translates to:
  /// **'A legacy hash match identifies the original derived key, not control of the target address. Continued searching does not guarantee a match.'**
  String get recoveryWarning;

  /// No description provided for @recoveryMatchHint.
  ///
  /// In en, this message translates to:
  /// **'A standard match still requires checking on-chain permissions. This tool does not transfer funds automatically.'**
  String get recoveryMatchHint;

  /// No description provided for @recoveryShow.
  ///
  /// In en, this message translates to:
  /// **'Show sensitive information'**
  String get recoveryShow;

  /// No description provided for @recoveryHide.
  ///
  /// In en, this message translates to:
  /// **'Hide sensitive information'**
  String get recoveryHide;

  /// No description provided for @recoveryPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Matched derived private key'**
  String get recoveryPrivateKey;

  /// No description provided for @recoveryCopyKey.
  ///
  /// In en, this message translates to:
  /// **'Copy derived private key'**
  String get recoveryCopyKey;

  /// No description provided for @recoveryExport.
  ///
  /// In en, this message translates to:
  /// **'Export matches and private keys'**
  String get recoveryExport;

  /// No description provided for @recoveryExported.
  ///
  /// In en, this message translates to:
  /// **'Matches exported'**
  String get recoveryExported;

  /// No description provided for @recoveryStorageError.
  ///
  /// In en, this message translates to:
  /// **'Cannot read or save encrypted tasks. Check secure storage on this device.'**
  String get recoveryStorageError;

  /// No description provided for @recoveryWorkerError.
  ///
  /// In en, this message translates to:
  /// **'Search stopped. The most recently saved progress is retained.'**
  String get recoveryWorkerError;

  /// No description provided for @recoveryInvalidXpub.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid extended public key (xPub), not an xPrv.'**
  String get recoveryInvalidXpub;

  /// No description provided for @recoveryInvalidTarget.
  ///
  /// In en, this message translates to:
  /// **'Invalid target address. Check the full address.'**
  String get recoveryInvalidTarget;

  /// No description provided for @recoveryInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'Invalid range or load setting. Indices must be between 0 and 2147483647.'**
  String get recoveryInvalidRange;

  /// No description provided for @recoveryInvalidPath.
  ///
  /// In en, this message translates to:
  /// **'Invalid base path. Use a full path such as m/44\'/60\'/0\'/0.'**
  String get recoveryInvalidPath;

  /// No description provided for @recoverySavedHint.
  ///
  /// In en, this message translates to:
  /// **'Select a paused task to resume. Start a new task when changing search inputs; previous tasks and matches are retained.'**
  String get recoverySavedHint;

  /// No description provided for @omniAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Health checks and automatic refill'**
  String get omniAutoTitle;

  /// No description provided for @omniAutoDescription.
  ///
  /// In en, this message translates to:
  /// **'While the wallet is running, OmniVault policies determine when addresses are generated. The wallet verifies the local encrypted backup before uploading public addresses.'**
  String get omniAutoDescription;

  /// No description provided for @omniAutoUpdateBackup.
  ///
  /// In en, this message translates to:
  /// **'Update backup'**
  String get omniAutoUpdateBackup;

  /// No description provided for @omniAutoLastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last verified backup {time}'**
  String omniAutoLastBackup(String time);

  /// No description provided for @omniAutoReselectDirectory.
  ///
  /// In en, this message translates to:
  /// **'Reselect backup folder'**
  String get omniAutoReselectDirectory;

  /// No description provided for @omniAutoDirectoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The automatic backup folder is unavailable. Select it again to resume.'**
  String get omniAutoDirectoryUnavailable;

  /// No description provided for @omniAutoSeedCreated.
  ///
  /// In en, this message translates to:
  /// **'Generated the platform recovery phrase on this device.'**
  String get omniAutoSeedCreated;

  /// No description provided for @omniAutoBackupVerified.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup written and verified.'**
  String get omniAutoBackupVerified;

  /// No description provided for @omniAutoBackupFallback.
  ///
  /// In en, this message translates to:
  /// **'Using the wallet’s local backup folder. Backups will return to the selected folder when it becomes writable.'**
  String get omniAutoBackupFallback;

  /// No description provided for @omniAutoSyncPending.
  ///
  /// In en, this message translates to:
  /// **'Address refresh will retry automatically.'**
  String get omniAutoSyncPending;

  /// No description provided for @omniAutoKeychain.
  ///
  /// In en, this message translates to:
  /// **'Only a derived backup encryption key is kept in this device’s secure storage. Your backup password is not saved. Keep the password to restore backups on another device.'**
  String get omniAutoKeychain;

  /// No description provided for @omniAutoMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Health monitoring only'**
  String get omniAutoMonitoring;

  /// No description provided for @omniAutoEnabled.
  ///
  /// In en, this message translates to:
  /// **'Automatic refill enabled'**
  String get omniAutoEnabled;

  /// No description provided for @omniAutoReady.
  ///
  /// In en, this message translates to:
  /// **'Wallet ready'**
  String get omniAutoReady;

  /// No description provided for @omniAutoUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update OmniVault to enable health and refill APIs.'**
  String get omniAutoUnsupported;

  /// No description provided for @omniAutoFailed.
  ///
  /// In en, this message translates to:
  /// **'Health/refill check failed. Review the sync logs and backup folder.'**
  String get omniAutoFailed;

  /// No description provided for @omniAutoMonitoringOnly.
  ///
  /// In en, this message translates to:
  /// **'This OmniVault server supports health monitoring only. Update the server to enable automatic refill.'**
  String get omniAutoMonitoringOnly;

  /// No description provided for @omniAutoPoliciesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Automatic refill policies are disabled on the server for both chains.'**
  String get omniAutoPoliciesDisabled;

  /// No description provided for @omniAutoHealthScope.
  ///
  /// In en, this message translates to:
  /// **'The health response belongs to another platform.'**
  String get omniAutoHealthScope;

  /// No description provided for @omniAutoHealthInventory.
  ///
  /// In en, this message translates to:
  /// **'The server returned invalid inventory counts.'**
  String get omniAutoHealthInventory;

  /// No description provided for @omniAutoHealthCapability.
  ///
  /// In en, this message translates to:
  /// **'The server returned invalid refill capability or lease information.'**
  String get omniAutoHealthCapability;

  /// No description provided for @omniAutoHealthPolicy.
  ///
  /// In en, this message translates to:
  /// **'The server returned an invalid chain refill policy.'**
  String get omniAutoHealthPolicy;

  /// No description provided for @omniAutoHealthHeartbeat.
  ///
  /// In en, this message translates to:
  /// **'The server returned an invalid health acknowledgement.'**
  String get omniAutoHealthHeartbeat;

  /// No description provided for @omniAutoChainPolicyDisabled.
  ///
  /// In en, this message translates to:
  /// **'The server\'s refill policy for this chain is disabled.'**
  String get omniAutoChainPolicyDisabled;

  /// No description provided for @omniAutoChainNotRequired.
  ///
  /// In en, this message translates to:
  /// **'Automatic refill is disabled or this platform does not require this chain.'**
  String get omniAutoChainNotRequired;

  /// No description provided for @omniAutoLeaseBusy.
  ///
  /// In en, this message translates to:
  /// **'Another device holds the refill lease.'**
  String get omniAutoLeaseBusy;

  /// No description provided for @omniAutoWalletNotReady.
  ///
  /// In en, this message translates to:
  /// **'The server considers the wallet unavailable for refill.'**
  String get omniAutoWalletNotReady;

  /// No description provided for @omniAutoStockHealthy.
  ///
  /// In en, this message translates to:
  /// **'Available inventory meets the refill threshold.'**
  String get omniAutoStockHealthy;

  /// No description provided for @omniAutoTargetReached.
  ///
  /// In en, this message translates to:
  /// **'Inventory reached the refill target.'**
  String get omniAutoTargetReached;

  /// No description provided for @omniAutoLastCheck.
  ///
  /// In en, this message translates to:
  /// **'Last check'**
  String get omniAutoLastCheck;

  /// No description provided for @omniAutoDirectory.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup folder'**
  String get omniAutoDirectory;

  /// No description provided for @omniAutoConfigure.
  ///
  /// In en, this message translates to:
  /// **'Enable automatic refill'**
  String get omniAutoConfigure;

  /// No description provided for @omniAutoDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable automatic refill'**
  String get omniAutoDisable;

  /// No description provided for @omniAutoCheck.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get omniAutoCheck;

  /// No description provided for @omniAutoAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Task ended'**
  String get omniAutoAbandoned;

  /// Labels and states for fund supervision and manual sweeps.
  ///
  /// In en, this message translates to:
  /// **'{key, select, sweepAllSources {All sources} sweepCustomSources {Custom scope} sweepOmniPlatforms {Omni platforms} sweepImportTags {Import labels} sweepSourceSearch {Search wallets or platforms} sweepPlatformPolicyNote {Omni addresses follow their enabled collection policies.} sweep_sources_required {Select at least one wallet, platform, or import label.} sweepsHome {Sweeps} newSweep {New sweep} sweepHistory {Task history} sweepSchedules {Recurring schedules} recurringSweep {Recurring sweep} sweepSchedulePreset {Schedule preset} sweep_weekly {Weekly} sweep_monthly {Monthly} sweep_threshold {Balance threshold} recurringNote {The schedule runs while the wallet is open and unlocked.} thresholdNote {Checks every five minutes while unlocked. Each selected asset triggers when its combined available balance crosses its threshold.} sweepAssets {Select currencies} sweepThreshold {Balance threshold} sweepRunFeeCap {Fee limit per run} reviewSchedule {Review recurring sweep} sweepNextRun {Next check} recurringAuthorizationNote {This authorizes future runs for the listed currencies, recipient addresses and current source accounts while the wallet is unlocked.} noSweepSchedules {No recurring schedules yet.} noSweepHistory {No sweep tasks yet.} sweep_assets_required {Select at least one supported currency.} sweep_threshold_required {Enter a positive threshold for each selected currency.} recurring_paused {Recurring sweep paused} recurring_unavailable {Recurring sweeps require wallet protection.} monitorSection {Balance monitoring} filters {Filters} filtersActive {Filters active} automationSection {Automatic sweeps} oneTimeSweep {One-time sweep} sweepScope {Source addresses} allWalletAddresses {All wallet addresses (including imports)} selectedWalletAddresses {Selected wallet addresses} sweepPreset {Sweep preset} allAssets {All supported assets} tokensOnly {Tokens only} feeCapPerTransfer {Fee limit per asset transfer} oneTimeNote {Enter a destination for each network you want to sweep. Leave a destination blank to omit that network. All wallet addresses includes wallets created on this device and imported wallets. The preview checks native coins and known tokens on-chain and shows planned gas top-ups. Transfers require your confirmation.} gasWallet {Internal gas wallet} generateGasWallet {Generate gas wallet} replaceGasWallet {Replace gas wallet} generateGasWalletNote {Back up the private key, then confirm to use this address as the internal gas wallet for this network.} replaceGasWalletNote {Back up the private key, then confirm to replace the internal gas wallet for this network. The new wallet uses the existing top-up limits.} saveGasWallet {Save and set as gas wallet} gasWalletOff {Gas top-ups off} gasWalletNote {Choose a locally signable wallet on this network to fund token sweeps. One-time sweeps skip it as a source address.} noGasWalletCandidates {Generate or import a wallet you can sign with on this network to use it for gas top-ups.} gasTopUpCap {Top-up limit per source address} invalid_gas_limits {Enter a positive top-up limit and a daily limit at least as large.} gas_wallet_changed {The internal gas wallet settings changed. Restore the settings to resume this task, or create a new preview.} sweep_target_required {Enter a destination for at least one network.} no_sweep_wallets {There are no wallet addresses in this scope for the selected networks.} sweep_fee_wallet {Reserved for gas or network resources.} sweep_native_retained {Native funds are kept for tokens that could not be swept.} sweepAddressCount {Addresses with transfers} oneTimeGasWallet {Gas wallets for one-time sweeps} sweep_managed_source {Use the platform sweep for this Omni address.} title {Fund supervision} funds {Funds} policies {Sweep policies} tasks {Sweep tasks} resources {Fees and resources} refresh {Refresh sources} scan {Scan balances} selectPage {Select page} selectAll {Select filtered results} clear {Clear selection} classify {Classify and reserve} preview {Preview sweep} project {Project} platform {Platform} purpose {Address purpose} chain {Chain} asset {Asset} all {All} search {Search address, name, ownership} unknown {Not queried} stale {Stale or failed query} signable {Local signing available} watchOnly {Monitoring only} conflict {Conflicting ownership} empty {No records} save {Save} cancel {Cancel} close {Close} add {Add} edit {Edit} enabled {Enabled} disabled {Disabled} name {Name} priority {Priority (higher wins)} recipient {Sweep destination} minimum {Minimum amount} retain {Retained amount} maximum {Per-transfer cap (0 for no cap)} feeCap {Operation cost cap (native coin)} topUpCap {Top-up cap per address (native coin)} dailyCap {Daily top-up and rental cap (native coin)} delegationCap {Delegated stake cap (TRX)} feeAccount {Fee wallet} resourceAccount {Resource wallet} provider {Rental provider} resourceOrder {Resource preference} any {Any} frozen {Frozen, outgoing transfers blocked} reserved {Reserved amount} updateReserve {Update reserves for selected assets} newProject {New local project} monitor {Enable scanning while app is running} interval {Scan interval (seconds, minimum 30)} monitorNote {Monitoring stops when the app exits. Balance changes are not a full transaction ledger.} release {Release order and exceptional addresses for this batch} releaseReason {Release reason} confirm {Confirm and execute} skipped {Skipped reason} amount {Amount} fee {Estimated fee cap} continue {Continue remaining steps} pause {Pause subsequent steps} cancelTask {Cancel unstarted steps} hash {Transaction hash} providerConfig {HTTP/JSON configuration} apiKey {API key (blank keeps existing)} providerNote {Configure quote, create and query mappings. Keys stay in local secure storage. Special signing protocols require a dedicated adapter.} resourceNote {Resource wallets need an existing Stake 2.0 stake. Reclamation is tracked as a separate step.} previewNote {Approval covers top-ups, resources, sweeps and reclamation. Steps pause if approved caps are exceeded.} noSteps {No executable steps. Review the skipped reasons.} saved {Saved} error {Operation failed. Check configuration or RPC and retry.} purpose_unclassified {Unclassified} purpose_wallet {Personal wallet} purpose_userDeposit {User deposit} purpose_orderDeposit {Order deposit} purpose_treasury {Treasury} purpose_fee {Fee wallet} purpose_resource {Resource wallet} state_preview {Preview} state_approved {Approved} state_ready {Ready} state_running {Running} state_waiting {Waiting for confirmation} state_paused {Paused} state_signed {Signed} state_pending {Pending confirmation} state_uncertain {Outcome uncertain} state_confirmed {Confirmed} state_completed {Completed} state_failed {Failed} state_cancelled {Cancelled} kind_transfer {Sweep transfer} kind_topup {Fee top-up} kind_delegate {Delegate resources} kind_reclaim {Reclaim resources} kind_rentOrder {Create rental order} kind_rentalPayment {Pay rental order} kind_rentWait {Wait for resources} unclassified {Set project, platform and purpose first} binding_conflict {Resolve ownership first} policy_conflict {Matching policies have equal priority} no_policy {No enabled matching policy} cannot_sign {No local signing key available} key_mismatch {Key does not match address} release_required {Manual release and reason required} below_minimum {Available amount is below threshold} source_busy {Address has a pending transaction or batch} invalid_sponsor {Fee or resource wallet is unavailable} sponsor_insufficient {Sponsor balance is insufficient} resource_insufficient {Insufficient resources} resource_unavailable {Resource parameters unavailable} fee_wallet_required {Configure a fee wallet} fee_cap {Cost cap exceeded} topup_cap {Top-up cap exceeded} daily_cap {Daily spending cap exceeded} fee_changed {Fee exceeds approved cap} balance_changed {Balance or reserves changed} binding_changed {Ownership, freeze or source changed} policy_changed {Policy changed. Create a new preview} preview_expired {Preview expired. Create it again} provider_unconfigured {Rental provider is not configured} provider_unavailable {Rental API unavailable; verify the outcome} provider_response {Invalid rental response} provider_quote {Quote or payment address validation failed} provider_order_uncertain {Order uncertain. Verify the original order} provider_order_changed {Order price or payment address changed} quote_expired {Rental quote expired} resource_not_received {Resources not yet available on chain} delegation_changed {Delegation changed} receipt_mismatch {On-chain transfer does not match the plan; review required} self_transfer {Destination equals source} project_required {Project name is required} invalid_policy {Check policy amounts and configuration} invalid_provider {Check provider configuration and mappings} daily_cap_required {Set a daily spending cap} activation_required {Activate the TRON account first} invalid_interval {Interval must be 30–86400 seconds} query_failed {Balance or fee query failed} operation_failed {Operation failed. Check RPC and task} source_missing {Source account no longer exists} busy {Another operation is in progress} batch_state {This task cannot execute in its current state} journal_corrupt {Task journal is incomplete. Preserve data and investigate} key_header_only {API key must be configured in request headers} provider_template {Unsupported API template parameter} invalid_resource {Invalid resource type or stake amount} unsupported_chain {This release supports BSC and TRON} estimatedFee {Estimated consumption} actualFee {Confirmed fee} totalFee {Total cost cap} tronBudgetNote {TRON Energy limits include delegated resources and possible TRX burn. Cost caps cover the worst case if resources become unavailable.} singleTransfer {Single transfer} rebroadcast {Rebroadcast original transaction} order_own_rental_burn {Own resources → rental → TRX} order_rental_own_burn {Rental → own resources → TRX} order_own_burn {Own resources → TRX} order_rental_burn {Rental → TRX} order_own_rental {Own resources → rental} order_own {Use own resources} order_rental {Use rented resources} order_burn {Use TRX} order_ {Do not acquire resources} rentalOrderId {Provider order ID} rentalRequestId {Rental request ID} resolveRental {Resolve rental order} knownOrder {Use a verified order ID} verifiedFailure {Verified that the order failed} resolveRentalNote {Record the provider result and a reason. This updates the task only. Continue the task separately to query the order or stop its dependent steps.} manual_reason_required {Record the reason for the manual decision} manual_failed {Order marked failed after manual verification} omni_source_required {Only verified native Omni address-pool records can be collected} autoEnable {Enable automatic collection} autoDisable {Disable automatic collection} autoEnabled {Automatic collection} autoAmountCap {Daily collection cap} autoFees {System GAS account} autoPause {Pause automatic collection} autoResume {Resume automatic collection} autoForeground {Requires a running unlocked wallet unless this rule has a macOS background grant} autoScopeHint {Use an enabled Omni user-deposit policy with a fixed platform, amount caps and the system GAS account. Preview is read-only.} automatic_rule_invalid {Check the scope, amount caps, system GAS account and rental reconciliation settings.} automatic_paused {Automatic collection paused} background_scope {Background authorization or source is unavailable} background_dedicated_sponsor {Configure a separately keyed, chain-specific fee or resource wallet} background_owned {The background service owns this job} background_paused {Background execution is paused} other {—}}'**
  String fundsText(String key);

  /// No description provided for @omniS3Center.
  ///
  /// In en, this message translates to:
  /// **'Backup Center'**
  String get omniS3Center;

  /// No description provided for @omniS3Destination.
  ///
  /// In en, this message translates to:
  /// **'S3 backup destination'**
  String get omniS3Destination;

  /// No description provided for @omniS3SetupHelp.
  ///
  /// In en, this message translates to:
  /// **'Use an existing bucket. For a local S3 service, enter the loopback IP and S3 port. Other hosts require HTTPS.'**
  String get omniS3SetupHelp;

  /// No description provided for @omniS3Endpoint.
  ///
  /// In en, this message translates to:
  /// **'S3 endpoint'**
  String get omniS3Endpoint;

  /// No description provided for @omniS3Bucket.
  ///
  /// In en, this message translates to:
  /// **'Bucket'**
  String get omniS3Bucket;

  /// No description provided for @omniS3Prefix.
  ///
  /// In en, this message translates to:
  /// **'Object prefix'**
  String get omniS3Prefix;

  /// No description provided for @omniS3Region.
  ///
  /// In en, this message translates to:
  /// **'Signing region'**
  String get omniS3Region;

  /// No description provided for @omniS3AccessKey.
  ///
  /// In en, this message translates to:
  /// **'Access key ID'**
  String get omniS3AccessKey;

  /// No description provided for @omniS3SecretKey.
  ///
  /// In en, this message translates to:
  /// **'Secret access key'**
  String get omniS3SecretKey;

  /// No description provided for @omniS3RecoveryKey.
  ///
  /// In en, this message translates to:
  /// **'Backup recovery key'**
  String get omniS3RecoveryKey;

  /// No description provided for @omniS3SaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save this recovery key outside this device. You will need it to restore S3 backups.'**
  String get omniS3SaveKey;

  /// No description provided for @omniS3KeySaved.
  ///
  /// In en, this message translates to:
  /// **'I saved the recovery key'**
  String get omniS3KeySaved;

  /// No description provided for @omniS3Connect.
  ///
  /// In en, this message translates to:
  /// **'Verify and save connection'**
  String get omniS3Connect;

  /// No description provided for @omniS3CreateKey.
  ///
  /// In en, this message translates to:
  /// **'Create recovery key and enable backup'**
  String get omniS3CreateKey;

  /// No description provided for @omniS3RestoreOnly.
  ///
  /// In en, this message translates to:
  /// **'Connect for recovery only'**
  String get omniS3RestoreOnly;

  /// No description provided for @omniS3Configure.
  ///
  /// In en, this message translates to:
  /// **'Edit S3 connection'**
  String get omniS3Configure;

  /// No description provided for @omniS3Connected.
  ///
  /// In en, this message translates to:
  /// **'S3 connection verified'**
  String get omniS3Connected;

  /// No description provided for @omniS3Local.
  ///
  /// In en, this message translates to:
  /// **'Local S3 on this device'**
  String get omniS3Local;

  /// No description provided for @omniS3Remote.
  ///
  /// In en, this message translates to:
  /// **'S3 over HTTPS'**
  String get omniS3Remote;

  /// No description provided for @omniS3Automatic.
  ///
  /// In en, this message translates to:
  /// **'With S3 connected, automatic replenishment verifies both the local backup file and its additional S3 copy before uploading public addresses.'**
  String get omniS3Automatic;

  /// No description provided for @omniS3Verified.
  ///
  /// In en, this message translates to:
  /// **'S3 backup read back and verified'**
  String get omniS3Verified;

  /// No description provided for @omniS3Pending.
  ///
  /// In en, this message translates to:
  /// **'S3 backup awaiting verification'**
  String get omniS3Pending;

  /// No description provided for @omniS3Restore.
  ///
  /// In en, this message translates to:
  /// **'Restore platform from S3'**
  String get omniS3Restore;

  /// No description provided for @omniS3Platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get omniS3Platform;

  /// No description provided for @omniS3NoPlatforms.
  ///
  /// In en, this message translates to:
  /// **'Connect to OmniVault to load the platform list.'**
  String get omniS3NoPlatforms;

  /// No description provided for @omniS3ExistingWallet.
  ///
  /// In en, this message translates to:
  /// **'This platform already has a local wallet. Choose an empty platform to restore.'**
  String get omniS3ExistingWallet;

  /// No description provided for @omniS3FindVersions.
  ///
  /// In en, this message translates to:
  /// **'Find backup versions'**
  String get omniS3FindVersions;

  /// No description provided for @omniS3NoVersions.
  ///
  /// In en, this message translates to:
  /// **'No completed backup was found for this platform.'**
  String get omniS3NoVersions;

  /// No description provided for @omniS3Restored.
  ///
  /// In en, this message translates to:
  /// **'Platform restored. Review the restored batches and enable automatic replenishment when ready.'**
  String get omniS3Restored;

  /// No description provided for @omniS3SettingsError.
  ///
  /// In en, this message translates to:
  /// **'Check the S3 connection settings. Use HTTPS or a loopback IP for local HTTP.'**
  String get omniS3SettingsError;

  /// No description provided for @omniS3AccessError.
  ///
  /// In en, this message translates to:
  /// **'S3 denied access. Check the credentials and bucket permissions.'**
  String get omniS3AccessError;

  /// No description provided for @omniS3Unavailable.
  ///
  /// In en, this message translates to:
  /// **'S3 did not respond successfully. Check the endpoint and retry.'**
  String get omniS3Unavailable;

  /// No description provided for @omniS3Invalid.
  ///
  /// In en, this message translates to:
  /// **'S3 backup verification failed. Check the backup or try an earlier version.'**
  String get omniS3Invalid;

  /// No description provided for @omniS3RecoveryError.
  ///
  /// In en, this message translates to:
  /// **'No backup matches this recovery key and platform. Only empty platforms can be restored.'**
  String get omniS3RecoveryError;

  /// No description provided for @omniS3Timeout.
  ///
  /// In en, this message translates to:
  /// **'S3 did not respond in time. The backup is still pending.'**
  String get omniS3Timeout;

  /// No description provided for @omniS3Started.
  ///
  /// In en, this message translates to:
  /// **'Started S3 snapshot verification'**
  String get omniS3Started;

  /// No description provided for @omniS3CiphertextVerified.
  ///
  /// In en, this message translates to:
  /// **'S3 ciphertext verified. Checking the completion marker.'**
  String get omniS3CiphertextVerified;

  /// No description provided for @omniAutoSetLocalBackup.
  ///
  /// In en, this message translates to:
  /// **'Set up local backup'**
  String get omniAutoSetLocalBackup;

  /// No description provided for @omniAutoLocalBackupRequired.
  ///
  /// In en, this message translates to:
  /// **'Set a password and a writable local backup folder before enabling automatic replenishment.'**
  String get omniAutoLocalBackupRequired;

  /// No description provided for @omniAutoPausedForLocalBackup.
  ///
  /// In en, this message translates to:
  /// **'Automatic replenishment paused pending local backup setup'**
  String get omniAutoPausedForLocalBackup;

  /// No description provided for @omniConnectionHistoryAccess.
  ///
  /// In en, this message translates to:
  /// **'The old backup folder cannot be read yet. The wallet will retry automatically.'**
  String get omniConnectionHistoryAccess;

  /// No description provided for @omniConnectionUseKey.
  ///
  /// In en, this message translates to:
  /// **'Use an existing recovery key'**
  String get omniConnectionUseKey;

  /// No description provided for @omniConnectionManagement.
  ///
  /// In en, this message translates to:
  /// **'Backup and automation'**
  String get omniConnectionManagement;

  /// No description provided for @omniConnectionScopeHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to every current and future platform on this connection.'**
  String get omniConnectionScopeHint;

  /// No description provided for @omniConnectionSaveEnable.
  ///
  /// In en, this message translates to:
  /// **'Save and enable automation'**
  String get omniConnectionSaveEnable;

  /// No description provided for @omniConnectionSave.
  ///
  /// In en, this message translates to:
  /// **'Save backup settings'**
  String get omniConnectionSave;

  /// No description provided for @omniConnectionPause.
  ///
  /// In en, this message translates to:
  /// **'Pause automation'**
  String get omniConnectionPause;

  /// No description provided for @omniConnectionDefaultFolder.
  ///
  /// In en, this message translates to:
  /// **'Use default folder'**
  String get omniConnectionDefaultFolder;

  /// No description provided for @omniConnectionLocalFolder.
  ///
  /// In en, this message translates to:
  /// **'Local encrypted backups'**
  String get omniConnectionLocalFolder;

  /// No description provided for @omniConnectionS3Optional.
  ///
  /// In en, this message translates to:
  /// **'Add S3 backup (optional)'**
  String get omniConnectionS3Optional;

  /// No description provided for @omniConnectionLocalPassword.
  ///
  /// In en, this message translates to:
  /// **'Set a backup password once to restore these files on another device.'**
  String get omniConnectionLocalPassword;

  /// No description provided for @omniConnectionUsesS3Key.
  ///
  /// In en, this message translates to:
  /// **'Use your saved S3 recovery key to restore these local files.'**
  String get omniConnectionUsesS3Key;

  /// No description provided for @omniConnectionVerified.
  ///
  /// In en, this message translates to:
  /// **'Backed up'**
  String get omniConnectionVerified;

  /// No description provided for @omniConnectionPending.
  ///
  /// In en, this message translates to:
  /// **'Pending backup'**
  String get omniConnectionPending;

  /// No description provided for @omniConnectionHistory.
  ///
  /// In en, this message translates to:
  /// **'Back up existing data'**
  String get omniConnectionHistory;

  /// No description provided for @omniConnectionHistoryFolder.
  ///
  /// In en, this message translates to:
  /// **'Add an old backup folder'**
  String get omniConnectionHistoryFolder;

  /// No description provided for @omniConnectionHistoryPassword.
  ///
  /// In en, this message translates to:
  /// **'Unlock old files with their original backup password.'**
  String get omniConnectionHistoryPassword;

  /// No description provided for @omniConnectionHistoryConflict.
  ///
  /// In en, this message translates to:
  /// **'Multiple backup histories exist. Select the one to restore.'**
  String get omniConnectionHistoryConflict;

  /// No description provided for @omniConnectionUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock existing S3 backups'**
  String get omniConnectionUnlock;

  /// No description provided for @omniConnectionNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Enter the original S3 recovery key for this connection.'**
  String get omniConnectionNeedsKey;

  /// No description provided for @omniConnectionReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Enable writes to S3 to use it for automatic backup.'**
  String get omniConnectionReadOnly;

  /// No description provided for @omniConnectionMissingSeed.
  ///
  /// In en, this message translates to:
  /// **'No matching local mnemonic'**
  String get omniConnectionMissingSeed;

  /// No description provided for @omniConnectionRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored verified wallet history'**
  String get omniConnectionRestored;

  /// No description provided for @omniConnectionManaged.
  ///
  /// In en, this message translates to:
  /// **'Automation enabled'**
  String get omniConnectionManaged;

  /// No description provided for @omniConnectionManualRecovery.
  ///
  /// In en, this message translates to:
  /// **'Restore a specific backup'**
  String get omniConnectionManualRecovery;

  /// No description provided for @omniConnectionArchiveDone.
  ///
  /// In en, this message translates to:
  /// **'Backup folder checked'**
  String get omniConnectionArchiveDone;

  /// No description provided for @omniConnectionRecoveryReady.
  ///
  /// In en, this message translates to:
  /// **'Backup keys verified'**
  String get omniConnectionRecoveryReady;

  /// No description provided for @omniConnectionS3Backfill.
  ///
  /// In en, this message translates to:
  /// **'Existing wallet history is copied automatically after S3 connects.'**
  String get omniConnectionS3Backfill;

  /// No description provided for @omniConnectionBackupSource.
  ///
  /// In en, this message translates to:
  /// **'Old backup files'**
  String get omniConnectionBackupSource;

  /// No description provided for @omniConnectionActiveHint.
  ///
  /// In en, this message translates to:
  /// **'Verified backups protect each batch before public addresses are uploaded.'**
  String get omniConnectionActiveHint;

  /// No description provided for @omniDeviceBusiness.
  ///
  /// In en, this message translates to:
  /// **'Platform operations'**
  String get omniDeviceBusiness;

  /// No description provided for @omniDevicePlatformInfo.
  ///
  /// In en, this message translates to:
  /// **'Platform details'**
  String get omniDevicePlatformInfo;

  /// No description provided for @omniDeviceDeposits.
  ///
  /// In en, this message translates to:
  /// **'Deposits'**
  String get omniDeviceDeposits;

  /// No description provided for @omniDeviceCallbacks.
  ///
  /// In en, this message translates to:
  /// **'Callback logs'**
  String get omniDeviceCallbacks;

  /// No description provided for @omniDeviceRetry.
  ///
  /// In en, this message translates to:
  /// **'Resend callback'**
  String get omniDeviceRetry;

  /// No description provided for @omniDeviceResume.
  ///
  /// In en, this message translates to:
  /// **'Continue previous request'**
  String get omniDeviceResume;

  /// No description provided for @omniDeviceResumeHint.
  ///
  /// In en, this message translates to:
  /// **'The wallet will use the original request key. OmniVault returns the previous result if it already processed this request.'**
  String get omniDeviceResumeHint;

  /// No description provided for @omniDeviceRetryHint.
  ///
  /// In en, this message translates to:
  /// **'OmniVault will send the deposit notification to this platform again.'**
  String get omniDeviceRetryHint;

  /// No description provided for @omniDeviceNoGrants.
  ///
  /// In en, this message translates to:
  /// **'Enable the required permissions for this wallet in OmniVault under System settings → External devices. They appear here automatically.'**
  String get omniDeviceNoGrants;

  /// No description provided for @omniDeviceDepositMissing.
  ///
  /// In en, this message translates to:
  /// **'OmniVault could not find this deposit for the selected platform.'**
  String get omniDeviceDepositMissing;

  /// No description provided for @omniDeviceCallbackConflict.
  ///
  /// In en, this message translates to:
  /// **'OmniVault reported that this request key belongs to another operation. Check the upstream access log.'**
  String get omniDeviceCallbackConflict;

  /// No description provided for @omniDeviceUncertain.
  ///
  /// In en, this message translates to:
  /// **'Delivery is unconfirmed. Check the callback logs. Continuing this request reuses its original key.'**
  String get omniDeviceUncertain;

  /// No description provided for @omniDeviceAwaitingPreparation.
  ///
  /// In en, this message translates to:
  /// **'Ready for a preparation request from OmniVault. Scheduled replenishment is off.'**
  String get omniDeviceAwaitingPreparation;

  /// No description provided for @omniDeviceTxHash.
  ///
  /// In en, this message translates to:
  /// **'Transaction hash'**
  String get omniDeviceTxHash;

  /// No description provided for @omniDeviceFilters.
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get omniDeviceFilters;

  /// No description provided for @omniDeviceSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get omniDeviceSearch;

  /// No description provided for @omniDeviceAddressMode.
  ///
  /// In en, this message translates to:
  /// **'Address mode'**
  String get omniDeviceAddressMode;

  /// No description provided for @omniDeviceNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No matching records'**
  String get omniDeviceNoRecords;

  /// No description provided for @omniDeviceConfirmations.
  ///
  /// In en, this message translates to:
  /// **'Confirmations'**
  String get omniDeviceConfirmations;

  /// No description provided for @omniDeviceCallback.
  ///
  /// In en, this message translates to:
  /// **'Callback'**
  String get omniDeviceCallback;

  /// No description provided for @omniDeviceStatus.
  ///
  /// In en, this message translates to:
  /// **'{code, select, enabled {Enabled} disabled {Disabled} paused {Business paused} all {All statuses} detected {Detected} confirming {Confirming} success {Success} failed {Failed} delivered {Callback delivered} pending {Pending} no_url {No callback URL} suppressed {Suppressed} address_pool {Address pool} legacy_hd {Legacy wallet} other {—}}'**
  String omniDeviceStatus(String code);

  /// No description provided for @omniPoolCheckPending.
  ///
  /// In en, this message translates to:
  /// **'Check pending uploads'**
  String get omniPoolCheckPending;

  /// No description provided for @omniPoolUploadCheckResult.
  ///
  /// In en, this message translates to:
  /// **'Confirmed: {confirmed} · Ready to upload: {ready} · Needs backup: {needsBackup}'**
  String omniPoolUploadCheckResult(int confirmed, int ready, int needsBackup);

  /// No description provided for @omniPoolNextIndex.
  ///
  /// In en, this message translates to:
  /// **'Next derivation index: {index}'**
  String omniPoolNextIndex(int index);

  /// No description provided for @omniPoolIndexRange.
  ///
  /// In en, this message translates to:
  /// **'Derivation indices: {start}–{end}'**
  String omniPoolIndexRange(int start, int end);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
