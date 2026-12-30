import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
/// import 'gen/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// Word-count unit appended after a number.
  ///
  /// In en, this message translates to:
  /// **'words'**
  String get unitWord;

  /// Cancel button label used across app dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancelText;

  /// Button in permission dialogs that opens the system authorization page.
  ///
  /// In en, this message translates to:
  /// **'Grant Access'**
  String get dialogAuthorizationButtonText;

  /// Title of the Android floating window permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Request Floating Window Permission'**
  String get floatPermRequestDialogTitle;

  /// Body of the floating window permission dialog explaining Android 10+ background clipboard access limits.
  ///
  /// In en, this message translates to:
  /// **'Because Android 10+ blocks background clipboard access, the app reads clipboard changes indirectly through system logs and floating window access.\n\nTap OK to open the floating window permission page.'**
  String get floatPermRequestDialogContent;

  /// Title of the dialog shown when a required permission is missing.
  ///
  /// In en, this message translates to:
  /// **'Required Permission Missing'**
  String get requiredPermDialogTitle;

  /// Content of the missing-permission dialog warning that background clipboard access needs floating window access.
  ///
  /// In en, this message translates to:
  /// **'Grant floating window access, or the clipboard cannot be read in the background.'**
  String get floatPermMissingDialogContent;

  /// Title of the Shizuku permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Permission Request'**
  String get shizukuPermRequestDialogTitle;

  /// Body of the Shizuku permission dialog explaining why Shizuku is needed for background clipboard reads.
  ///
  /// In en, this message translates to:
  /// **'Due to restrictions on Android 10 and above, Shizuku is required to read the clipboard in the background. Otherwise, the app can only passively receive clipboard data and cannot automatically sync.'**
  String get shizukuPermRequestDialogContent;

  /// Cancel option in the Shizuku permission dialog that suppresses future prompts.
  ///
  /// In en, this message translates to:
  /// **'Don\'\'t Show Again'**
  String get shizukuDontShowAgain;

  /// Text of the confirmation dialog asking to confirm hiding the Shizuku prompt.
  ///
  /// In en, this message translates to:
  /// **'Confirm Don\'\'t Show Again?'**
  String get shizukuDontShowAgainConfirm;

  /// Title of the notification permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Request Notification Permission'**
  String get notificationPermRequestDialogTitle;

  /// Body of the notification permission dialog explaining that it is used for system notifications.
  ///
  /// In en, this message translates to:
  /// **'Used to send system notifications.'**
  String get notificationPermRequestDialogContent;

  /// Title of the battery optimization item in the guide and permission dialog.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get batteryOptimization;

  /// Body of the battery optimization dialog advising disabling optimization and enabling auto-start manually.
  ///
  /// In en, this message translates to:
  /// **'Turn off battery optimization to improve background keep-alive.\nIf tapping [Grant Access] does not respond, open the setting manually in your phone settings.'**
  String get batteryOptimizationPermRequestDialogContent;

  /// Title of the working mode selection page and its guide step.
  ///
  /// In en, this message translates to:
  /// **'Select Work Mode'**
  String get selectWorkMode;

  /// Title of the final completed step in the permission guide.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// Description on the final guide page indicating setup is complete.
  ///
  /// In en, this message translates to:
  /// **'Setup complete.'**
  String get completedGuideDesc;

  /// Title of the floating window permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Floating Window Permission'**
  String get floatPermGuideTitle;

  /// Description of the floating window step in the guide; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'On newer Android versions, {appName} needs floating window access to read the clipboard in the background. After enabling it, you can open clipboard history from the screen edge and drag to select items.'**
  String floatPermGuideDesc(String appName);

  /// Title of the notification permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Notification Permission'**
  String get notificationPermGuideTitle;

  /// Description of the notification step in the guide, enabling notifications to start the foreground service.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications to start the foreground service.'**
  String get notificationPermGuideDesc;

  /// Title of the storage permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Storage Permission'**
  String get storagePermGuideTitle;

  /// Description of the storage step in the guide, required for syncing images and files.
  ///
  /// In en, this message translates to:
  /// **'Storage permission is required to sync images and files, otherwise files cannot be saved.'**
  String get storagePermGuideDesc;

  /// Guide step text for battery optimization, advising disabling optimization, task locking and auto-start.
  ///
  /// In en, this message translates to:
  /// **'To improve background keep-alive, exclude the app from battery optimization.\nAlso lock it in recent tasks and allow auto-start in your phone manager.\nIf tapping [Grant Access] does not respond, open the setting manually in your phone settings.'**
  String get batteryOptimizationPermGuideDesc;

  /// Label of the guide entry in the About page help secondary page; opens the external usage guide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get aboutPageInstructionsItemName;

  /// Tooltip of the QQ group icon on the About page and its search entry label.
  ///
  /// In en, this message translates to:
  /// **'Join QQ Group'**
  String get aboutPageJoinQQGroupItemName;

  /// Tooltip of the official website icon on the About page and its search entry label.
  ///
  /// In en, this message translates to:
  /// **'Official Website'**
  String get aboutPageWebsiteItemName;

  /// Label of the changelog entry in the About page help secondary page.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get aboutPageLogsItemName;

  /// Label of the app version entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get aboutPageVersionItemName;

  /// Label of the About page switch that enables checking for beta updates.
  ///
  /// In en, this message translates to:
  /// **'Check for Beta Updates'**
  String get checkBetaUpdate;

  /// Description of the About page beta update check switch.
  ///
  /// In en, this message translates to:
  /// **'Check for a newer beta build when the stable version is up to date.'**
  String get checkBetaUpdateDesc;

  /// Entry on the About page that opens the help secondary page, and the title of that page.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get aboutPageHelpItemName;

  /// Entry on the About page that opens the open source licenses page.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get aboutPageLicensesItemName;

  /// Title of the verification sheet and the system biometric prompt.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get authenticationPageTitle;

  /// Reason shown in the biometric prompt when re-verifying after a timeout or screen wake.
  ///
  /// In en, this message translates to:
  /// **'Timeout Verification'**
  String get authenticationPageBackendTimeoutVerificationTitle;

  /// Button in the verification sheet to switch to password verification.
  ///
  /// In en, this message translates to:
  /// **'Use Password'**
  String get authenticationPageUsePassword;

  /// Button on the verification page that starts biometric authentication.
  ///
  /// In en, this message translates to:
  /// **'Start Verification'**
  String get authenticationPageStartVerification;

  /// Title in the Android biometric prompt indicating authentication is required.
  ///
  /// In en, this message translates to:
  /// **'Authentication Required'**
  String get authenticationPageRequireAuthentication;

  /// Rename action in the device card context menu and detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// Disconnect action in the device context menu and detail drawer when connected.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get devicePageDisconnect;

  /// Reconnect action in the device context menu and detail drawer when disconnected.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get devicePageReconnect;

  /// Reconnecting status shown by the connection badge on device cards and the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get devicePageReconnecting;

  /// Device page toast after a successful manual reconnect; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Reconnected to {devName}'**
  String deviceReconnectSuccess(String devName);

  /// Toast shown when reconnecting to a device fails; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Failed to reconnect to {devName}'**
  String deviceReconnectFailed(String devName);

  /// Body of the confirmation dialog asking whether to unpair the device.
  ///
  /// In en, this message translates to:
  /// **'Do you want to unpair?'**
  String get devicePageUnpairedDialogContent;

  /// Unpair action in the device context menu and detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get devicePageUnpairedButtonText;

  /// Title of the dialog for entering the pairing code.
  ///
  /// In en, this message translates to:
  /// **'Enter Pairing Code'**
  String get devicePagePairingDialogTitle;

  /// Pairing timeout message shown in the pairing dialog and as an error toast.
  ///
  /// In en, this message translates to:
  /// **'Pairing timed out!'**
  String get devicePagePairingTimeoutText;

  /// Error toast shown when the entered pairing code is wrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong pairing code!'**
  String get devicePagePairingErrorText;

  /// Button in the pairing code dialog that submits the pairing.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get devicePagePairingDialogConfirmText;

  /// Section title on the device page listing paired devices.
  ///
  /// In en, this message translates to:
  /// **'My Devices'**
  String get devicePageMyDevicesTitle;

  /// Label in the device page forward status tooltip denoting a forward connection.
  ///
  /// In en, this message translates to:
  /// **'Forward Connection'**
  String get devicePageForwardServerText;

  /// Section title for discovered devices on the device page, followed by a count.
  ///
  /// In en, this message translates to:
  /// **'Discover Devices'**
  String get devicePageDiscoverDevicesTitle;

  /// Tooltip of the rediscover button in the discovery section.
  ///
  /// In en, this message translates to:
  /// **'Rediscover'**
  String get devicePageRediscoverTooltip;

  /// Tooltip of the add-device-manually button in the discovery section.
  ///
  /// In en, this message translates to:
  /// **'Add Device Manually'**
  String get devicePageManuallyTooltip;

  /// Tooltip of the stop-discovery button shown while discovering.
  ///
  /// In en, this message translates to:
  /// **'Stop Discovering'**
  String get devicePageStopDiscoveringTooltip;

  /// Title of the device details drawer panel.
  ///
  /// In en, this message translates to:
  /// **'Device Details'**
  String get deviceDetailTitle;

  /// Dialog text asking whether to save the edited device name after the field loses focus.
  ///
  /// In en, this message translates to:
  /// **'Save the new device name?'**
  String get confirmRenameText;

  /// Label for the online status row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get deviceStatusLabel;

  /// Label for the protocol row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get deviceProtocolLabel;

  /// Label for the current connection address row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Current Address'**
  String get deviceCurrentAddressLabel;

  /// Label for the LAN address row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'LAN Address'**
  String get deviceInternalAddressLabel;

  /// Tag name automatically added to SMS history records.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get sms;

  /// Home app bar syncing label, followed by synced and total counts.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get homeAppBarSyncingProgressText;

  /// Completion label shown when missing-data sync finishes, used in the wide status bar sync status, sync device popover and compact sync sheet.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncComplete;

  /// Title of the wide status bar sync popover and the compact sync progress sheet.
  ///
  /// In en, this message translates to:
  /// **'Sync progress by device'**
  String get syncDeviceProgress;

  /// In-progress label of the file transfer status row in the wide status bar.
  ///
  /// In en, this message translates to:
  /// **'Transferring'**
  String get fileTransferring;

  /// Completion label for the wide status bar transfer done state and completed rows in the transfers popover.
  ///
  /// In en, this message translates to:
  /// **'Transfer complete'**
  String get transferComplete;

  /// Search field hint used in page pickers such as app selection and tag editing.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Tooltip for the icon button that goes back or closes a sub-page.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Debug-only tooltip for the title bar button that switches between compact and wide window layouts.
  ///
  /// In en, this message translates to:
  /// **'Toggle compact/wide layout'**
  String get debugToggleScreenSize;

  /// Title at the top of the log records page.
  ///
  /// In en, this message translates to:
  /// **'Log Records'**
  String get logPageAppBarTitle;

  /// Filter option meaning no restriction and covering all categories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// Type label for text entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// Type label for image entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// Type label for file entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// Entry and dialog title for additional filter options.
  ///
  /// In en, this message translates to:
  /// **'More Filters'**
  String get moreFilter;

  /// Start date placeholder or label used in date filters and data cleanup.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// End date placeholder or label used in date filters and data cleanup.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// Section title for date filtering in data cleanup and the date range picker.
  ///
  /// In en, this message translates to:
  /// **'Filter by Date'**
  String get filterByDate;

  /// Section title for content type filtering in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by Type'**
  String get filterByContentType;

  /// Section title for source filtering in rule details and the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by Source'**
  String get filterBySource;

  /// Label of the keep-pinned-data switch in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Keep Pinned Data'**
  String get saveTopData;

  /// Label of the remove-local-files switch in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Remove local files'**
  String get removeLocalFiles;

  /// Button that saves the current filter preset on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveFilterConfig;

  /// Button that saves the auto-clean settings on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveAutoCleanConfig;

  /// Action button on the manual cleanup card that starts cleaning with the current filter.
  ///
  /// In en, this message translates to:
  /// **'Start cleanup'**
  String get startClean;

  /// Message shown when the current filter matches no data.
  ///
  /// In en, this message translates to:
  /// **'No data matched the filter'**
  String get noDataFromFilter;

  /// Confirmation before manual cleanup; {cnt} is the number of matched items.
  ///
  /// In en, this message translates to:
  /// **'{cnt} items found. This cannot be undone.\nContinue?'**
  String filterCleaningConfirmation(String cnt);

  /// Warning dialog text shown before clearing device sync records.
  ///
  /// In en, this message translates to:
  /// **'Clearing device sync records will resync data after the next connection.'**
  String get syncRecordsCleaningConfirmation;

  /// Button on the data cleanup page that clears selected device sync records.
  ///
  /// In en, this message translates to:
  /// **'Clear Selected Sync Records'**
  String get syncRecordsCleanBtn;

  /// Warning dialog text shown before clearing device operation records.
  ///
  /// In en, this message translates to:
  /// **'Clearing device operation records will stop unsynced data from auto-syncing again.'**
  String get optionRecordsCleaningConfirmation;

  /// Button on the data cleanup page that clears selected device operation records.
  ///
  /// In en, this message translates to:
  /// **'Clear Selected Operation Records'**
  String get optionRecordsCleanBtn;

  /// Section title for the cleaning frequency in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get autoCleanFrequency;

  /// Section title for the run time in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Run time'**
  String get execTime;

  /// Prefix before the next scheduled cleaning time in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Next cleaning time: '**
  String get nextExecTime;

  /// Error message shown when the cron expression is invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Unix cron expression'**
  String get errorCronTips;

  /// Button label that opens the upcoming run times in the auto-clean cron mode.
  ///
  /// In en, this message translates to:
  /// **'Next 5'**
  String get upcomingExecTimes;

  /// Title of the popover that lists the upcoming run times.
  ///
  /// In en, this message translates to:
  /// **'Next 5 run times'**
  String get upcomingExecTimesTitle;

  /// Tip dialog on the data cleanup filter card: empty filters mean all options, dates are not saved.
  ///
  /// In en, this message translates to:
  /// **'If a filter is left empty, all options are included.\nThe date range is not saved in filter presets.'**
  String get filterTips;

  /// Title of the auto-clean configuration card on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Auto-clean'**
  String get autoCleanConfigTitle;

  /// Auto-clean schedule option meaning the task runs every day.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// Auto-clean schedule option meaning the task runs once a week.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// Unit appended to the count in the delete success toast, meaning items.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get deleteItemsUnit;

  /// Prompt shown when an action requires devices that have not been selected yet.
  ///
  /// In en, this message translates to:
  /// **'Select devices first'**
  String get pleaseSelectDevices;

  /// Success toast shown after settings or rules are saved.
  ///
  /// In en, this message translates to:
  /// **'Saved!'**
  String get saveSuccess;

  /// Prompt asking to save a filter preset before applying it in data cleanup.
  ///
  /// In en, this message translates to:
  /// **'Save a filter preset first'**
  String get pleaseSaveFilterConfig;

  /// Name of the manual cleanup category on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Manual cleanup'**
  String get manualClean;

  /// Name of the device records category on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Device records'**
  String get deviceRecordsClean;

  /// Button label on a device records row that starts the cleanup.
  ///
  /// In en, this message translates to:
  /// **'Clean up'**
  String get cleanUp;

  /// Description under the switch that keeps pinned data.
  ///
  /// In en, this message translates to:
  /// **'Pinned items are excluded from this cleanup'**
  String get saveTopDataDesc;

  /// Description under the switch that also removes local files.
  ///
  /// In en, this message translates to:
  /// **'Delete the local files of removed images and files'**
  String get removeLocalFilesDesc;

  /// Hint in keep-last-N-days mode; {n} is the entered number of days.
  ///
  /// In en, this message translates to:
  /// **'Clean data older than {n} days'**
  String cleanDataBeforeDaysHint(String n);

  /// Title of the switch that enables auto-clean.
  ///
  /// In en, this message translates to:
  /// **'Enable auto-clean'**
  String get enableAutoClean;

  /// Description under the switch that enables auto-clean.
  ///
  /// In en, this message translates to:
  /// **'Clean local history in batches on a schedule'**
  String get enableAutoCleanDesc;

  /// Label of the weekday row when auto-clean runs weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get weekday;

  /// Error toast shown when saving rules or script modules fails.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get saveFailed;

  /// Success toast shown after the clipboard record source is changed.
  ///
  /// In en, this message translates to:
  /// **'Updated!'**
  String get updateSuccess;

  /// Warning toast shown when changing the clipboard record source fails.
  ///
  /// In en, this message translates to:
  /// **'Update failed!'**
  String get updateFailed;

  /// Confirm button label used in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Clear button and tooltip in the hotkey editor dialog, resetting the current hotkey.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Placeholder hint in the settings search field.
  ///
  /// In en, this message translates to:
  /// **'Search settings...'**
  String get settingsSearchHint;

  /// Section title for the device filter group on the data cleanup filter card.
  ///
  /// In en, this message translates to:
  /// **'Filter by Device'**
  String get filterByDevice;

  /// Section title for the tag filter group on the data cleanup filter card.
  ///
  /// In en, this message translates to:
  /// **'Filter by Tag'**
  String get filterByTag;

  /// Loading text shown while the Android environment status card loads.
  ///
  /// In en, this message translates to:
  /// **'Loading environment status...'**
  String get envStatusLoadingText;

  /// Status title for the Shizuku working mode on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Mode'**
  String get shizukuModeStatusTitle;

  /// Shizuku mode status text; {version} is the API version.
  ///
  /// In en, this message translates to:
  /// **'Service is running, API {version}'**
  String shizukuModeRunningDesc(String version);

  /// Status title for the Root working mode on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Root Mode'**
  String get rootModeStatusTitle;

  /// Status text indicating Root mode is authorized and the service is running.
  ///
  /// In en, this message translates to:
  /// **'Authorized. Service is running.'**
  String get rootModeRunningDesc;

  /// Warning on the environment card that the service is stopped and some features are unavailable.
  ///
  /// In en, this message translates to:
  /// **'Service is not running. Some features are unavailable.'**
  String get serverNotRunningDesc;

  /// Status title showing the permission has been ignored on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Permission Ignored'**
  String get envPermissionIgnored;

  /// Text noting that some features may be unavailable while the permission is ignored.
  ///
  /// In en, this message translates to:
  /// **'Some features may be unavailable'**
  String get envPermissionIgnoredDesc;

  /// Environment status for devices below Android 10, which need no special permission.
  ///
  /// In en, this message translates to:
  /// **'No Special Permission Required'**
  String get noSpecialPermissionRequired;

  /// Tooltip for the button that switches the Android working mode.
  ///
  /// In en, this message translates to:
  /// **'Switch Working Mode'**
  String get switchWorkingMode;

  /// Title of the launch-at-startup switch in the Startup group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Run at Startup'**
  String get commonSettingsRunAtStartup;

  /// Title of the start-minimized switch in the Startup group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Start Minimized'**
  String get commonSettingsRunMinimize;

  /// Name of the floating window settings entry in the settings sections.
  ///
  /// In en, this message translates to:
  /// **'Floating Window'**
  String get floatWindow;

  /// Switch title in floating window settings that shows the history floating panel.
  ///
  /// In en, this message translates to:
  /// **'Show History Panel'**
  String get commonSettingsShowHistoriesFloatWindow;

  /// Hint beside the switch: double-tap or drag the handle left to open the history panel.
  ///
  /// In en, this message translates to:
  /// **'Double-tap or drag the handle left to open the history panel.'**
  String get commonSettingsShowHistoriesFloatWindowTips;

  /// Window title passed to the Android clipboard history floating panel.
  ///
  /// In en, this message translates to:
  /// **'Clipboard History'**
  String get historyFloatTitle;

  /// Count template passed to the Android float panel; {count} is the number of records.
  ///
  /// In en, this message translates to:
  /// **'\'{count}\' records'**
  String get historyFloatCountTemplate;

  /// Placeholder text in the Android float panel when a history image is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get historyFloatImageUnavailable;

  /// Slider label for the floating window handle width; {width} is the width value.
  ///
  /// In en, this message translates to:
  /// **'Handle Width: {width}'**
  String commonSettingsHistoriesFloatWindowHandleWidthValue(String width);

  /// Title of the handle color option in floating window settings.
  ///
  /// In en, this message translates to:
  /// **'Handle Color'**
  String get commonSettingsHistoriesFloatWindowHandleColor;

  /// Description under the handle color option noting that color changes sync to the floating window in real time.
  ///
  /// In en, this message translates to:
  /// **'Pick a floating window color. Changes sync in real time.'**
  String get commonSettingsHistoriesFloatWindowHandleColorTips;

  /// Switch title in handle settings applying the selected color alpha to the whole handle.
  ///
  /// In en, this message translates to:
  /// **'Apply alpha to whole handle'**
  String get commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandle;

  /// Description for the handle alpha switch: border, grip and inner overlay follow the color alpha together.
  ///
  /// In en, this message translates to:
  /// **'When enabled, the handle border, grip, and inner overlay follow the selected color alpha together.'**
  String get commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandleTips;

  /// Title of the background keep-alive enhancement switch in floating window settings.
  ///
  /// In en, this message translates to:
  /// **'Boost Background Keep-alive'**
  String get commonSettingsEnhanceBackgroundKeepAliveTitle;

  /// Description for the background keep-alive switch, showing a 1 px floating window on some devices.
  ///
  /// In en, this message translates to:
  /// **'Show a 1 px floating window to improve background keep-alive on some devices.'**
  String get commonSettingsEnhanceBackgroundKeepAliveDesc;

  /// Switch title in floating window settings that locks the floating panel position.
  ///
  /// In en, this message translates to:
  /// **'Lock Floating Window Position'**
  String get commonSettingsLockHistoriesFloatWindowPosition;

  /// Title of the remember-last-window-size switch in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Remember Last Window Size'**
  String get preferenceSettingsRememberWindowSize;

  /// Label prefix for the recorded window size in the Appearance group description of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Recorded Value'**
  String get preferenceSettingsWindowSizeRecordValue;

  /// Label prefix for the default window size in the Appearance group description of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Default Value'**
  String get preferenceSettingsWindowSizeDefaultValue;

  /// Title of the theme option in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get commonSettingsTheme;

  /// Title of the gradient-effects switch in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Gradient Effects'**
  String get commonSettingsGradientEffect;

  /// Title of the frosted-glass-effects switch in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Frosted Glass Effects'**
  String get commonSettingsGlassEffect;

  /// Title of the tray-menu-style option in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Tray Menu Style'**
  String get commonSettingsTrayMenuStyle;

  /// Value of the tray-menu-style option for the native system menu.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get trayMenuStyleFollowSystem;

  /// Value of the tray-menu-style option for the in-app themed menu.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get trayMenuStyleAppTheme;

  /// Title of the language option in the Appearance group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Searchable label of the language selection entry in settings search.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// Theme mode option meaning the theme follows the system setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeAuto;

  /// Theme mode option meaning the light appearance.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Theme mode option meaning the dark appearance.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Group name of the permission settings section.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionSettingsGroupName;

  /// Title of the notification permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'Notification Permission'**
  String get permissionSettingsNotificationTitle;

  /// Description of the notification permission item, required to start the foreground service.
  ///
  /// In en, this message translates to:
  /// **'Required to start the foreground service.'**
  String get permissionSettingsNotificationDesc;

  /// Title of the floating window permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'Floating Window Permission'**
  String get permissionSettingsFloatTitle;

  /// Description of the floating window permission, used on newer Android to read the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Used on newer Android versions to read the clipboard through a floating window.'**
  String get permissionSettingsFloatDesc;

  /// Title of the battery optimization item in settings.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get permissionSettingsBatteryOptimiseTitle;

  /// Description of the battery optimization item, excluding the app from background kills.
  ///
  /// In en, this message translates to:
  /// **'Exclude the app from battery optimization to reduce background kills.'**
  String get permissionSettingsBatteryOptimiseDesc;

  /// Title of the SMS access permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'SMS Access'**
  String get permissionSettingsSmsTitle;

  /// Description of the SMS permission item, requested after SMS sync is enabled.
  ///
  /// In en, this message translates to:
  /// **'SMS sync is enabled. Please grant SMS access.'**
  String get permissionSettingsSmsDesc;

  /// Group name of the discovery settings page.
  ///
  /// In en, this message translates to:
  /// **'Discovery'**
  String get discoveringSettingsGroupName;

  /// Title of the local device name item in discovery settings.
  ///
  /// In en, this message translates to:
  /// **'Device Name'**
  String get discoveringSettingsLocalDeviceName;

  /// Toast shown after the device ID is copied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied'**
  String get discoveringSettingsDeviceNameCopyTip;

  /// Tooltip for the copy device ID button in discovery settings.
  ///
  /// In en, this message translates to:
  /// **'Copy Device ID'**
  String get copyDeviceId;

  /// Dialog title for renaming the device.
  ///
  /// In en, this message translates to:
  /// **'Rename Device'**
  String get modifyDeviceName;

  /// Input label in the rename-device dialog.
  ///
  /// In en, this message translates to:
  /// **'Device Name'**
  String get deviceName;

  /// Notice after renaming the device that a restart is required to apply it.
  ///
  /// In en, this message translates to:
  /// **'Restart to apply changes'**
  String get modifyDeviceNameCompletedTooltip;

  /// Label of the port field in discovery settings and the forward server dialog.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// Port description in discovery settings; {port} is the default port and changing it may break auto-discovery.
  ///
  /// In en, this message translates to:
  /// **'Default: {port}. Changing it may break auto-discovery.'**
  String discoveringSettingsPortDesc(String port);

  /// Dialog title for changing the discovery port.
  ///
  /// In en, this message translates to:
  /// **'Change Port'**
  String get modifyPort;

  /// Validation error in the change-port dialog requiring a port between 0 and 65535.
  ///
  /// In en, this message translates to:
  /// **'Port number range 0-65535'**
  String get modifyPortErrorText;

  /// Notice after changing the port that a restart is required to apply it.
  ///
  /// In en, this message translates to:
  /// **'Restart to apply changes'**
  String get discoveringSettingsModifyPortCompletedTooltip;

  /// Switch title in discovery settings allowing this device to be discovered.
  ///
  /// In en, this message translates to:
  /// **'Discoverable'**
  String get allowDiscovering;

  /// Description of the discoverable switch: other devices can find this device automatically.
  ///
  /// In en, this message translates to:
  /// **'Can be automatically discovered by other devices'**
  String get discoveringSettingsAllowDiscoveringDesc;

  /// Debug switch title in discovery settings that discovers devices only through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward-only Discovery (Debug)'**
  String get discoveringSettingsOnlyForwardDiscoveringTitle;

  /// Description for the developer-only discovery switch, shown only in development builds.
  ///
  /// In en, this message translates to:
  /// **'Visible only in development builds'**
  String get discoveringSettingsOnlyForwardDiscoveringDesc;

  /// Title of the heartbeat interval setting in the Connection group of the Sync & Connection settings page, which controls how often device liveness is checked.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsHeartbeatIntervalTitle;

  /// Description under the heartbeat interval setting in the Connection group, noting the 30s default and that 0 disables the check.
  ///
  /// In en, this message translates to:
  /// **'Device online check. Default: 30s; 0 disables it.'**
  String get discoveringSettingsHeartbeatIntervalDesc;

  /// Tooltip title for the info icon that explains the heartbeat interval.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get discoveringSettingsHeartbeatIntervalTooltip;

  /// Generic label for enable switches, such as the data extraction toggle in rule details.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// Option text shown when the heartbeat interval is 0, meaning liveness checks are off.
  ///
  /// In en, this message translates to:
  /// **'Don\'\'t Detect'**
  String get dontDetect;

  /// Dialog body shown when enabling heartbeat checks, explaining that offline cannot be detected after a network switch.
  ///
  /// In en, this message translates to:
  /// **'When a device switches networks, its offline status cannot be detected automatically.\nEnable heartbeat checks to verify device availability at intervals.'**
  String get discoveringSettingsHeartbeatIntervalDialogContent;

  /// Title of the dialog for editing the heartbeat interval.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsModifyHeartbeatDialogTitle;

  /// Label of the input field in the heartbeat interval edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsModifyHeartbeatDialogInputLabel;

  /// Helper text under the heartbeat interval input, noting the unit is seconds and 0 disables checks.
  ///
  /// In en, this message translates to:
  /// **'Seconds. 0 disables it.'**
  String get discoveringSettingsModifyHeartbeatDialogInputErrorText;

  /// Group name for the forward settings section on the settings page.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forwardSettingsGroupName;

  /// Title of the toggle that enables the forward service in forward settings.
  ///
  /// In en, this message translates to:
  /// **'Use Forward Service'**
  String get forwardSettingsForwardTitle;

  /// Tooltip on the download button next to the forward service toggle, guiding users to get the forward program.
  ///
  /// In en, this message translates to:
  /// **'Download Forward Service'**
  String get forwardSettingsForwardDownloadTooltip;

  /// Description under the forward service toggle, explaining that data can sync over the internet through a forward server.
  ///
  /// In en, this message translates to:
  /// **'Sync over the internet through a forward server.'**
  String get forwardSettingsForwardDesc;

  /// Message shown when enabling the forward service before a forward server address is set.
  ///
  /// In en, this message translates to:
  /// **'Set the forward server address first.'**
  String get forwardSettingsForwardEnableRequiredText;

  /// Title of the forward server address setting.
  ///
  /// In en, this message translates to:
  /// **'Forward Server Address'**
  String get forwardSettingsForwardAddressTitle;

  /// Description under the forward server address setting, advising a trusted address.
  ///
  /// In en, this message translates to:
  /// **'Use a trusted server or host your own.'**
  String get forwardSettingsForwardAddressDesc;

  /// Button label for opening a configuration, such as discovery or forward settings.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get configure;

  /// Button label for changing a value, such as the forward server address.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// Group name for the security settings section.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securitySettingsGroupName;

  /// Title of the authentication toggle in security settings.
  ///
  /// In en, this message translates to:
  /// **'Enable Authentication'**
  String get securitySettingsEnableSecurityTitle;

  /// Description under the authentication toggle, noting password or biometrics and the need to create an app password first.
  ///
  /// In en, this message translates to:
  /// **'Use password or biometrics.Please create an app password first'**
  String get securitySettingsEnableSecurityDesc;

  /// Dialog content shown when authentication is enabled before an app password exists.
  ///
  /// In en, this message translates to:
  /// **'Please create an app password first'**
  String get securitySettingsEnableSecurityAppPwdRequiredDialogContent;

  /// Confirm button in the app-password prompt dialog, leading to password creation.
  ///
  /// In en, this message translates to:
  /// **'Create Now'**
  String get securitySettingsEnableSecurityAppPwdRequiredDialogOkText;

  /// Section title for the app password setting in security settings.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get securitySettingsEnableSecurityAppPwdModifyTitle;

  /// Description under the app password setting, shown when no password has been created yet.
  ///
  /// In en, this message translates to:
  /// **'Create App Password'**
  String get createAppPwd;

  /// Description under the app password setting, shown when an app password already exists.
  ///
  /// In en, this message translates to:
  /// **'Change App Password'**
  String get changeAppPwd;

  /// Label for the new-folder button and the confirm button of the new-folder dialog in the file browser.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// Title of the password recheck setting in security settings.
  ///
  /// In en, this message translates to:
  /// **'Password Recheck'**
  String get securitySettingsReverificationTitle;

  /// Description of the password recheck setting, requiring the password again after the app stays in background for a while.
  ///
  /// In en, this message translates to:
  /// **'Ask for the password again after the app stays in the background for a while.'**
  String get securitySettingsReverificationDesc;

  /// Current re-verification interval in security settings; {value} is the number of minutes.
  ///
  /// In en, this message translates to:
  /// **'{value} minutes'**
  String securitySettingsReverificationValue(String value);

  /// Group name for hotkey settings, also used in the hotkey edit dialog title.
  ///
  /// In en, this message translates to:
  /// **'Hotkeys'**
  String get hotKeySettingsGroupName;

  /// Title of the history popup hotkey card in hotkey settings.
  ///
  /// In en, this message translates to:
  /// **'History Popup'**
  String get hotKeySettingsHistoryTitle;

  /// Description of the history hotkey setting, which opens the history popup from anywhere on screen.
  ///
  /// In en, this message translates to:
  /// **'Open the history popup from anywhere on screen'**
  String get hotKeySettingsHistoryDesc;

  /// Info tooltip next to the history hotkey, indicating that Win+V is taken over.
  ///
  /// In en, this message translates to:
  /// **'Win+V is taken over'**
  String get hotKeySettingsHistoryTakeOverWinVTooltip;

  /// Validation error in the hotkey editor, requiring one modifier key plus one non-modifier key.
  ///
  /// In en, this message translates to:
  /// **'A hotkey must include one modifier and one non-modifier key.'**
  String get hotKeySettingsCombinationInvalidText;

  /// Confirmation dialog before saving a hotkey; {keys} is the hotkey combination to save.
  ///
  /// In en, this message translates to:
  /// **'Save hotkey \"{keys}\"?'**
  String hotKeySettingsSaveKeysDialogText(String keys);

  /// Toast shown when saving a hotkey fails; {err} is the error message.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {err}'**
  String hotKeySettingsSaveKeysFailedText(String err);

  /// Section title for the send-file feature on the hotkey settings page.
  ///
  /// In en, this message translates to:
  /// **'Send File'**
  String get sendFile;

  /// Description of the send-file hotkey setting, sending selected files to other devices.
  ///
  /// In en, this message translates to:
  /// **'Send selected files to other devices;'**
  String get hotKeySettingsFileDesc;

  /// Name of the Sync group on the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSettingsGroupName;

  /// Prompt when a rule trigger is switched to SMS, asking to grant SMS read access first.
  ///
  /// In en, this message translates to:
  /// **'Grant SMS access first.'**
  String get syncSettingsSmsPermissionRequired;

  /// Title of the toggle in the File Storage group of the Sync & Connection settings page that saves images to the system gallery.
  ///
  /// In en, this message translates to:
  /// **'Save Images to Pictures'**
  String get syncSettingsStoreImg2PicturesTitle;

  /// Helper text under the save-images toggle in the File Storage group; {appName} is the app name, images go to Pictures/{appName}.
  ///
  /// In en, this message translates to:
  /// **'Saved to Pictures/{appName}'**
  String syncSettingsStoreImg2PicturesDesc(String appName);

  /// Message shown when storage access is missing for saving images to the gallery.
  ///
  /// In en, this message translates to:
  /// **'Storage access required.'**
  String get syncSettingsStoreImg2PicturesNoPermText;

  /// Message shown after the user cancels the storage permission request.
  ///
  /// In en, this message translates to:
  /// **'Permission request canceled.'**
  String get syncSettingsStoreImg2PicturesCancelPerm;

  /// Title of the image storage path setting in the File Storage group of the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'Image Storage Path'**
  String get syncSettingsStoreImagePathTitle;

  /// Title of the file storage path setting in the File Storage group of the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'File Storage Path'**
  String get syncSettingsStoreFilePathTitle;

  /// Generic Select button that opens a directory or item picker.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selection;

  /// Title of the auto-copy-images toggle in the Sync group of the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'Copy Images Automatically'**
  String get syncSettingsAutoCopyImgTitle;

  /// Description of the auto-copy-images toggle in the Sync group, copying images copied on other devices locally as well.
  ///
  /// In en, this message translates to:
  /// **'When enabled, images copied on other devices are also copied locally.'**
  String get syncSettingsAutoCopyImgDesc;

  /// Group name for the logs settings section.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logSettingsGroupName;

  /// Title of the toggle that enables logging in log settings.
  ///
  /// In en, this message translates to:
  /// **'Enable Logging'**
  String get logSettingsEnableTitle;

  /// Description for the log recording switch; {size} is the current log size.
  ///
  /// In en, this message translates to:
  /// **'Uses extra storage. Current logs: {size}'**
  String logSettingsEnableDesc(String size);

  /// Tooltip on the button that opens the log folder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get openFolder;

  /// Menu item in the history preview page that reveals the file location.
  ///
  /// In en, this message translates to:
  /// **'Open File Location'**
  String get openFilePos;

  /// Default title and accessibility label of the generic tips dialog.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tips;

  /// Body of the confirmation dialog for deleting log files in the log list.
  ///
  /// In en, this message translates to:
  /// **'Delete log files?'**
  String get logSettingsDeleteLogFilesDialogContent;

  /// Group name for the statistics settings section.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statisticsSettingsGroupName;

  /// Name of the about section in settings, also used as the licenses page title.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// Title of the error dialog shown when an operation such as saving a hotkey fails.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorDialogTitle;

  /// Default display name of the current device, used in device lists and the database.
  ///
  /// In en, this message translates to:
  /// **'Self'**
  String get selfDeviceName;

  /// Generic save button label, used for tags, storage config and other forms.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Tooltip shown when the save button in the script editor switches to the saved state.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// Message on Android when a received external file has an unsupported type and cannot be saved.
  ///
  /// In en, this message translates to:
  /// **'Unsupported Type'**
  String get saveFileNotSupportDialogText;

  /// Legend label for local records in the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get pieDataStatisticsLocalItemLabel;

  /// Legend label for synced records in the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get pieDataStatisticsSyncItemLabel;

  /// Section title for the statistics range filter, also the default title of the date range picker.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get statisticsPageFilterRangeText;

  /// Tooltip for the refresh button on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Title of the chart showing record counts by type on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Type'**
  String get statisticsPageHistoryTypeCntTitle;

  /// Title of the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Sync Ratio'**
  String get statisticsPageSyncRatePie;

  /// Title of the chart showing record counts by device.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Device'**
  String get statisticsPageHistoryCntForDevice;

  /// Title of the chart showing record counts by tag.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Tag'**
  String get statisticsPageHistoryTagCnt;

  /// Title of the transfer queue dialog, also used as the status bar entry label for active transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfer Queue'**
  String get transferQueue;

  /// Send tab in the transfer queue dialog; {count} is the number of outgoing tasks.
  ///
  /// In en, this message translates to:
  /// **'Sending ({count})'**
  String transferQueueSendTab(int count);

  /// Receiving tab in the transfer queue dialog; {count} is the number of receiving tasks.
  ///
  /// In en, this message translates to:
  /// **'Receiving ({count})'**
  String transferQueueReceiveTab(int count);

  /// Empty state text shown in the sending tab of the transfer queue.
  ///
  /// In en, this message translates to:
  /// **'No active sends'**
  String get transferQueueEmptySend;

  /// Empty state text shown in the receiving tab of the transfer queue.
  ///
  /// In en, this message translates to:
  /// **'No files being received'**
  String get transferQueueEmptyReceive;

  /// Describes the target device of a sending task in the transfer queue; {name} is the device name.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String transferQueueTo(String name);

  /// Describes the source device of a receiving task in the transfer queue; {name} is the device name.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String transferQueueFrom(String name);

  /// Hint in the status bar transfers popover when no transfers are running.
  ///
  /// In en, this message translates to:
  /// **'No active transfers'**
  String get noActiveTransfers;

  /// Empty-state hint in the pending file list prompting users to drag files in.
  ///
  /// In en, this message translates to:
  /// **'Drag files here to send'**
  String get dragFileToSend;

  /// Loading text shown in the progress dialog while deletion runs.
  ///
  /// In en, this message translates to:
  /// **'Deleting...'**
  String get deleting;

  /// Error toast shown when deleting a rule or history entry fails.
  ///
  /// In en, this message translates to:
  /// **'Delete Failed'**
  String get deletionFailed;

  /// Label for leaving multi-select mode on the history page.
  ///
  /// In en, this message translates to:
  /// **'Deselect'**
  String get deselect;

  /// Generic delete action label for rules, script cards and selection toolbars.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Third action in the delete dialog that also removes local files.
  ///
  /// In en, this message translates to:
  /// **'Delete with Files'**
  String get deleteWithFiles;

  /// Message shown when the changelog page fails to load.
  ///
  /// In en, this message translates to:
  /// **'Failed to Read Update Log!'**
  String get failedToReadUpdateLog;

  /// Skip button label on the onboarding guide page.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipGuide;

  /// Button label for going back one step in the onboarding guide.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousGuide;

  /// Button label for advancing to the next onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextGuide;

  /// Finish button label on the last onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishGuide;

  /// Empty-state text on the preview page when the image is missing or deleted.
  ///
  /// In en, this message translates to:
  /// **'Image does not exist or has been deleted'**
  String get previewPageNoSuchFile;

  /// Menu option in the preview page that copies the file path.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get copyPath;

  /// Toast confirming that the file path was copied.
  ///
  /// In en, this message translates to:
  /// **'Path copied'**
  String get copyPathSuccess;

  /// Option creating a new tag from the keyword; {tag} is the entered name.
  ///
  /// In en, this message translates to:
  /// **'Create \"{tag}\" Tag'**
  String tagEditPageCrateTagItem(String tag);

  /// Title of the changelog page that lists release changes.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get updateLogPageAppBarTitle;

  /// Toast confirming that a rule was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted Successfully'**
  String get deleteSuccess;

  /// Error message shown when tag data fails to load.
  ///
  /// In en, this message translates to:
  /// **'Failed to Load'**
  String get failedToLoad;

  /// Add button label used for new rules and pending files.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Generic Modify label for editing backup configs or hot keys.
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get modify;

  /// Export action label on the history page.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get output;

  /// Toast confirming that history records were exported.
  ///
  /// In en, this message translates to:
  /// **'Exported Successfully!'**
  String get outputSuccess;

  /// Warning toast or dialog title when history export fails.
  ///
  /// In en, this message translates to:
  /// **'Export Failed'**
  String get outputFailed;

  /// Select-all action in list multi-select toolbars.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// Action clearing the current list selection.
  ///
  /// In en, this message translates to:
  /// **'Cancel Select All'**
  String get cancelSelectAll;

  /// Dialog text shown when the forward server rejects file sync.
  ///
  /// In en, this message translates to:
  /// **'This forward server does not allow file sync.'**
  String get forwardServerNotAllowedSendFile;

  /// Title of the send failure dialog.
  ///
  /// In en, this message translates to:
  /// **'Send Failed'**
  String get sendFailed;

  /// Title shown for unrecognized responses from the forward server.
  ///
  /// In en, this message translates to:
  /// **'Unknown Result'**
  String get forwardServerUnknownResult;

  /// Dialog title when connecting to or checking the forward server fails.
  ///
  /// In en, this message translates to:
  /// **'Forward Server Connection Failed'**
  String get forwardServerConnectFailed;

  /// System notification content announcing a pairing request, followed by its code.
  ///
  /// In en, this message translates to:
  /// **'New Pairing Request'**
  String get devicePairingRequestNotificationContent;

  /// Title of the device pairing request dialog.
  ///
  /// In en, this message translates to:
  /// **'Pairing Request'**
  String get devicePairingRequestDialogTitle;

  /// Pairing dialog text naming the requester; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Pairing request from {devName}\nCode:'**
  String pairingCodeDialogContent(String devName);

  /// Button in the pairing dialog that rejects the current pairing.
  ///
  /// In en, this message translates to:
  /// **'Cancel This Pairing'**
  String get cancelCurrentPairing;

  /// Discovery status indicating that a broadcast search is running.
  ///
  /// In en, this message translates to:
  /// **'Broadcast Discovery'**
  String get deviceDiscoveryStatusViaBroadcast;

  /// Discovery status indicating that a local network scan is running.
  ///
  /// In en, this message translates to:
  /// **'Network Scan'**
  String get deviceDiscoveryStatusViaScan;

  /// Discovery status indicating that discovery goes through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward Discovery'**
  String get deviceDiscoveryStatusViaForward;

  /// Title of the update dialog shown when a new version is found.
  ///
  /// In en, this message translates to:
  /// **'New Version'**
  String get newVersionDialogTitle;

  /// Button in the update dialog that ignores this version.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get newVersionDialogSkipText;

  /// Button in the update dialog that starts downloading the new version.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get newVersionDialogOkText;

  /// Default tag name applied to link rules.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get defaultLinkTagName;

  /// Name of the built-in rule that drops or stops syncing copied credentials and tokens.
  ///
  /// In en, this message translates to:
  /// **'Sensitive content filter'**
  String get builtinSensitiveFilterRuleName;

  /// Fallback label for an unrecognized history content type.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownHistoryContentType;

  /// History filter option that shows all content types.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allHistoryContentType;

  /// Section title of the quick access bar in the home sidebar.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get sidebarQuickAccess;

  /// Title of the quick bar manager dialog and its entry tooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage quick bar'**
  String get sidebarQuickAccessManage;

  /// Title of the dialog for adding quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get sidebarQuickAccessAddTitle;

  /// Add button and confirm label used in quick bar management.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get sidebarQuickAccessAdd;

  /// Group header for content types in the add quick bar item dialog.
  ///
  /// In en, this message translates to:
  /// **'Content types'**
  String get sidebarQuickAccessTypeGroup;

  /// Empty state when there are no quick bar items to manage.
  ///
  /// In en, this message translates to:
  /// **'Nothing to manage'**
  String get sidebarQuickAccessManageEmpty;

  /// Empty text when a quick bar search returns no matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get sidebarQuickAccessNoMatch;

  /// Tooltip on a quick bar item that removes it from the bar.
  ///
  /// In en, this message translates to:
  /// **'Remove from quick bar'**
  String get sidebarQuickAccessRemove;

  /// Default color tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get sidebarQuickAccessToneDefault;

  /// Option opening a custom color for a quick bar item.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get sidebarQuickAccessToneCustom;

  /// Brand color tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get sidebarQuickAccessToneBrand;

  /// Blue tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get sidebarQuickAccessToneInfo;

  /// Green tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get sidebarQuickAccessToneSuccess;

  /// Amber tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get sidebarQuickAccessToneWarning;

  /// Red tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get sidebarQuickAccessToneDanger;

  /// Title of the custom color picker for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Pick a color'**
  String get sidebarQuickAccessColorPickerTitle;

  /// Tooltip for the home sidebar QR button that shows local IP info for connecting.
  ///
  /// In en, this message translates to:
  /// **'Local IP Info'**
  String get sidebarQrConnect;

  /// History content type label for text entries.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textHistoryContentType;

  /// History content type label for images.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get imageHistoryContentType;

  /// History content type label for rich text.
  ///
  /// In en, this message translates to:
  /// **'Rich Text'**
  String get richTextHistoryContentType;

  /// History content type label for SMS messages.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get smsHistoryContentType;

  /// History content type label for files.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get fileHistoryContentType;

  /// Confirm button label in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dialogConfirmText;

  /// Label for the optional neutral action in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get dialogNeutralText;

  /// Button or tooltip that restores a setting to its default.
  ///
  /// In en, this message translates to:
  /// **'Restore Default'**
  String get dialogRestoreDefaultText;

  /// Button in the link preview sheet that opens the URL.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// Title of the bottom sheet previewing a detected link.
  ///
  /// In en, this message translates to:
  /// **'Open Link'**
  String get openLink;

  /// Relative time label shown for timestamps under one minute old.
  ///
  /// In en, this message translates to:
  /// **'Just Now'**
  String get moment;

  /// Relative-time suffix on history records, rendered as N minutes ago.
  ///
  /// In en, this message translates to:
  /// **'minutes ago'**
  String get minutesAgo;

  /// Relative-time suffix on history records, rendered as N hours ago.
  ///
  /// In en, this message translates to:
  /// **'hours ago'**
  String get hoursAgo;

  /// Title of the dialog shown when a forward server connection test fails.
  ///
  /// In en, this message translates to:
  /// **'Connection Failed'**
  String get connectFailed;

  /// Title of the dialog confirming a successful forward or notification server connection test.
  ///
  /// In en, this message translates to:
  /// **'Connection Successful'**
  String get connectSuccess;

  /// Label of the connect button in the add device dialog.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// Title of the dialog for adding a new device.
  ///
  /// In en, this message translates to:
  /// **'Add Device'**
  String get addDeviceDialogTitle;

  /// Validation message shown when the entered IP address is not a valid IPv4/v6 address.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid IPv4/v6 address'**
  String get errorFormatIp;

  /// Hint text of the password field on the app password setup screen.
  ///
  /// In en, this message translates to:
  /// **'Enter Password'**
  String get inputPassword;

  /// Hint text of the confirm password field when setting the app password.
  ///
  /// In en, this message translates to:
  /// **'Enter Again'**
  String get inputAgain;

  /// Validation error shown when the two entered passwords do not match.
  ///
  /// In en, this message translates to:
  /// **'Incorrect input. Try again.'**
  String get inputErrorAndAgain;

  /// Reverification delay option meaning the app re-authenticates immediately after returning from background.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get immediately;

  /// Time unit label for minutes, used with duration values and unit selectors.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get minute;

  /// Success toast shown when a manual update check finds no newer version.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get alreadyNewestAppVersion;

  /// Label of the button that checks for app updates.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get checkUpdate;

  /// Action in the history card menu that pins the record to the top.
  ///
  /// In en, this message translates to:
  /// **'Pin to Top'**
  String get topUp;

  /// Tooltip of the back-to-top button in the history list.
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get backToTop;

  /// Action in the history card menu that unpins a pinned record.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Top'**
  String get cancelTopUp;

  /// Action label for copying content, used in the editor context menu and word segmentation page.
  ///
  /// In en, this message translates to:
  /// **'Copy Content'**
  String get copyContent;

  /// Tooltip of the button that merges and copies the selected history records.
  ///
  /// In en, this message translates to:
  /// **'Copy Merged Content'**
  String get copyMergedContent;

  /// Action in the history card menu that syncs the record to other devices.
  ///
  /// In en, this message translates to:
  /// **'Sync Record'**
  String get syncRecord;

  /// Menu label for syncing an already-synced record again.
  ///
  /// In en, this message translates to:
  /// **'Sync Again'**
  String get resyncRecord;

  /// Action in the history card menu that opens the file.
  ///
  /// In en, this message translates to:
  /// **'Open File'**
  String get openFile;

  /// Action in the history card menu that reveals the file in its folder.
  ///
  /// In en, this message translates to:
  /// **'Open File Folder'**
  String get openFileFolder;

  /// Warning toast shown when opening a file or link fails.
  ///
  /// In en, this message translates to:
  /// **'Open failed'**
  String get openFailed;

  /// Menu entry in the history card that opens tag management.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsManagement;

  /// Toast shown after content is copied successfully.
  ///
  /// In en, this message translates to:
  /// **'Copied Successfully'**
  String get copySuccess;

  /// Error toast shown when copying content fails.
  ///
  /// In en, this message translates to:
  /// **'Copied Failed'**
  String get copyFailed;

  /// Title of the clipboard detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Details'**
  String get clipboardContent;

  /// Confirmation text for bulk deletion; {length} is the number of selected items.
  ///
  /// In en, this message translates to:
  /// **'Delete selected {length} items?'**
  String multiDeleteAsk(String length);

  /// Toast shown after deleting history or file records completes.
  ///
  /// In en, this message translates to:
  /// **'Delete Completed'**
  String get deleteCompleted;

  /// Share action label and share text used by the preview menu and log detail.
  ///
  /// In en, this message translates to:
  /// **'Share File'**
  String get shareFile;

  /// Generic title of delete confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Delete Tips'**
  String get deleteTips;

  /// Confirmation text shown before deleting a single history record.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get clipListDeleteRecordDialogContent;

  /// Tooltip of the button that collapses the panel on wide screens and in the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get fold;

  /// Label or tooltip for expanding the collapsed panel on wide screens and in the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get unfold;

  /// Tooltip of the close button on dialogs and edit forms.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Label for the add-tag entry on history records and rules.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTag;

  /// Generic input hint indicating that a value is required.
  ///
  /// In en, this message translates to:
  /// **'Please Enter'**
  String get pleaseInput;

  /// Protocol label in the device list indicating a forward transport connection.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forward;

  /// Status label on a device card warning that the app versions are incompatible.
  ///
  /// In en, this message translates to:
  /// **'Version Incompatible'**
  String get notCompatible;

  /// Incompatible device version dialog; minimum {minName}/{minCode}, current {selfName}/{selfCode}.
  ///
  /// In en, this message translates to:
  /// **'Incompatible with the device\'\'s software version, device connection and data sync may not work properly.\nMinimum version required is {minName}({minCode})\nCurrent software version is {selfName}({selfCode})'**
  String notCompatibleDialogText(
    String minName,
    String minCode,
    String selfName,
    String selfCode,
  );

  /// Empty state text shown when a file browser or discovery list has no items.
  ///
  /// In en, this message translates to:
  /// **'No Data'**
  String get emptyData;

  /// Option title for Shizuku mode on the environment selection screen.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Mode'**
  String get shizukuMode;

  /// Description under the Shizuku option, noting no Root is needed but reactivation is required after a reboot.
  ///
  /// In en, this message translates to:
  /// **'No Root needed. Requires Shizuku and must be reactivated after a restart.'**
  String get shizukuModeDesc;

  /// Tips dialog opened from the info icon beside Shizuku mode about battery optimization.
  ///
  /// In en, this message translates to:
  /// **'To keep Shizuku authorized, exclude it from battery optimization and allow it to run in the background.'**
  String get shizukuModeBatteryOptimiseTips;

  /// Content of the dialog shown when a Shizuku permission request fails.
  ///
  /// In en, this message translates to:
  /// **'Shizuku request failed. Make sure Shizuku is running and try again.'**
  String get shizukuRequestFailedDialogText;

  /// Generic title of the dialog shown when a permission request fails.
  ///
  /// In en, this message translates to:
  /// **'Request Failed'**
  String get requestFailed;

  /// Title of the installer format selector in the app update flow.
  ///
  /// In en, this message translates to:
  /// **'Select Installer Type'**
  String get selectInstallerType;

  /// Option in the update download dialog to open the folder after the download finishes.
  ///
  /// In en, this message translates to:
  /// **'Open after download'**
  String get openPathAfterDownload;

  /// Hint under the installer selector noting that the portable ZIP supports automatic updates.
  ///
  /// In en, this message translates to:
  /// **'The portable ZIP also supports auto-updating upon download completion.'**
  String get updateFromZipTips;

  /// Toast shown after a permission request succeeds.
  ///
  /// In en, this message translates to:
  /// **'Request Success'**
  String get requestSuccess;

  /// Message shown when requesting clipboard permission without Shizuku or Root enabled.
  ///
  /// In en, this message translates to:
  /// **'Requesting clipboard permission requires Shizuku or Root'**
  String get clipboardPermissionRequestFailed;

  /// Option title for Root mode on the environment selection screen.
  ///
  /// In en, this message translates to:
  /// **'Root Mode'**
  String get rootMode;

  /// Description under the Root option, noting no reactivation is needed after a reboot.
  ///
  /// In en, this message translates to:
  /// **'Runs with Root. No reactivation needed after a restart.'**
  String get rootModeDesc;

  /// Loading text shown while waiting for a permission request result.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Request Result'**
  String get waitingRequestResult;

  /// Loading text shown while hot key settings are being applied.
  ///
  /// In en, this message translates to:
  /// **'Applying settings...'**
  String get applyingSettings;

  /// Content of the dialog shown when Root access is unavailable, suggesting Shizuku mode.
  ///
  /// In en, this message translates to:
  /// **'Root access was not found. You can use Shizuku mode instead.'**
  String get rootRequestFailedDialogText;

  /// Option title on the environment selection screen for ignoring clipboard permission.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get ignoreMode;

  /// Description under the ignore option, noting that only passive sync is available.
  ///
  /// In en, this message translates to:
  /// **'Clipboard cannot be monitored in the background, only passive sync is available'**
  String get ignoreModeDesc;

  /// Button label for requesting a permission on settings and guide pages.
  ///
  /// In en, this message translates to:
  /// **'Grant Access'**
  String get goAuthorize;

  /// Validation error shown when a required input such as a tag name is empty.
  ///
  /// In en, this message translates to:
  /// **'Cannot be empty'**
  String get cannotEmpty;

  /// Tooltip of the button that stops a file transfer task.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// Generic failure label used for rule execution results and log error toasts.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// Validation message shown when the forward server key is left empty.
  ///
  /// In en, this message translates to:
  /// **'Please Enter Key'**
  String get pleaseInputKey;

  /// Line in the forward server check result stating that whitelist devices have no restrictions.
  ///
  /// In en, this message translates to:
  /// **'No restrictions for whitelist devices'**
  String get forwardServerUnlimitedDevices;

  /// Label in the forward server check result identifying the server as a public one.
  ///
  /// In en, this message translates to:
  /// **'Public Forward Server'**
  String get publicForwardServer;

  /// Field label in the forward server check result for the file sync rate limit.
  ///
  /// In en, this message translates to:
  /// **'File Sync Rate Limit'**
  String get forwardServerSyncFileRateLimit;

  /// Line in the forward server check result stating file sync is unsupported.
  ///
  /// In en, this message translates to:
  /// **'This forward server does not support file sync.'**
  String get forwardServerCannotSyncFile;

  /// Line in the public forward server check result indicating there are no limits.
  ///
  /// In en, this message translates to:
  /// **'No Restrictions'**
  String get forwardServerNoLimits;

  /// Generic No Limit option for device count, lifespan, rate and record length settings.
  ///
  /// In en, this message translates to:
  /// **'No Limit'**
  String get noLimits;

  /// Measure word appended after a device connection count, meaning units.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceUnit;

  /// Time unit label for days, used in validity periods and durations.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// Time unit label for hours, used when displaying durations.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get hour;

  /// Time unit label for seconds, used when displaying durations.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get second;

  /// Remaining time state in the forward server check result meaning the key has not started counting.
  ///
  /// In en, this message translates to:
  /// **'Not Started'**
  String get forwardServerKeyNotStarted;

  /// Remaining time state in the forward server check result meaning the key is used up.
  ///
  /// In en, this message translates to:
  /// **'Exhausted'**
  String get exhausted;

  /// Field label in the forward server check result for the concurrent device connection limit.
  ///
  /// In en, this message translates to:
  /// **'Device Connection Limit'**
  String get forwardServerDeviceConnectionLimit;

  /// Field label in the forward server check result for the key validity period.
  ///
  /// In en, this message translates to:
  /// **'Validity Period'**
  String get forwardServerLifeSpan;

  /// Field label in the forward server check result for the remaining time.
  ///
  /// In en, this message translates to:
  /// **'Remaining Time'**
  String get forwardServerRemainingTime;

  /// Field label in the forward server check result for the rate limit.
  ///
  /// In en, this message translates to:
  /// **'Rate Limit'**
  String get forwardServerRateLimit;

  /// Section heading in the forward server check result that shows the server remark.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get forwardServerRemark;

  /// Title of the dialog for adding or editing a forward server.
  ///
  /// In en, this message translates to:
  /// **'Configure Forward Server'**
  String get configureForwardServerDialogTitle;

  /// Hint for the address field in the forward server edit dialog, accepting a domain or IP.
  ///
  /// In en, this message translates to:
  /// **'Domain / IP'**
  String get domainAndIp;

  /// Label for the host field in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// Switch label in the forward server edit dialog that enables access-key authentication.
  ///
  /// In en, this message translates to:
  /// **'Use Key'**
  String get useKey;

  /// Hint for the access key input in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Access Key'**
  String get accessKey;

  /// Label for the access key input prompting the user to enter a key.
  ///
  /// In en, this message translates to:
  /// **'Please Enter Access Key'**
  String get pleaseInputAccessKey;

  /// Test-connection button in the forward and notification server edit dialogs.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get checkConnection;

  /// Port validation error shown in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Please Enter a Valid Port'**
  String get pleaseInputValidPort;

  /// Host validation error requiring a valid domain or IPv4/v6 address.
  ///
  /// In en, this message translates to:
  /// **'Please Enter a Valid Domain or IPv4/v6 Address'**
  String get pleaseInputValidDomainOrIpv4_6;

  /// Label for the clipboard history entry in the home sidebar navigation.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get historyRecord;

  /// Page title shown at the top of the history page.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyPageTitle;

  /// Subtitle under the history page title summarizing search, filters, list and detail.
  ///
  /// In en, this message translates to:
  /// **'Clipboard history: search, filters, list and detail'**
  String get historyPageDesc;

  /// Placeholder in the history search field for searching clipboard content.
  ///
  /// In en, this message translates to:
  /// **'Search clipboard content'**
  String get historySearchPlaceholder;

  /// Tooltip for the multi-select button in the history toolbar.
  ///
  /// In en, this message translates to:
  /// **'Multi-select'**
  String get multiSelect;

  /// History page selection bar; {selected} is selected count and {loaded} is loaded count.
  ///
  /// In en, this message translates to:
  /// **'Selected {selected} / Loaded {loaded}'**
  String historySelectedOf(int selected, int loaded);

  /// Tooltip in the history toolbar to switch to the multi-column grid view.
  ///
  /// In en, this message translates to:
  /// **'Switch to grid'**
  String get historySwitchToGrid;

  /// Tooltip in the history toolbar to switch to the single-column list view.
  ///
  /// In en, this message translates to:
  /// **'Switch to list'**
  String get historySwitchToList;

  /// Label for the locate action in the history card button and menu.
  ///
  /// In en, this message translates to:
  /// **'Locate in Full History'**
  String get historyLocateAction;

  /// Title of the in-place history locate view.
  ///
  /// In en, this message translates to:
  /// **'History Locate'**
  String get historyLocateTitle;

  /// Menu label for returning to the preserved search results from locate mode.
  ///
  /// In en, this message translates to:
  /// **'Back to Search Results'**
  String get historyReturnToSearch;

  /// Toast shown when the locate target record no longer exists.
  ///
  /// In en, this message translates to:
  /// **'Record not found'**
  String get historyRecordNotFound;

  /// Label for the devices entry in the home sidebar navigation.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get myDevice;

  /// Home sidebar entry for file transfer, also the title of the transfer status popover.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get fileTransfer;

  /// Label for the app settings entry in the home sidebar and settings page.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get appSettings;

  /// Title in the Popups group of the Appearance & Preferences settings page for choosing where the history popup appears.
  ///
  /// In en, this message translates to:
  /// **'History Popup Position'**
  String get preferenceSettingsRecordsDialogLocation;

  /// Title in the Popups group of the Appearance & Preferences settings page that remembers the last history popup size.
  ///
  /// In en, this message translates to:
  /// **'Records Dialog Size'**
  String get preferenceSettingsRecordsDialogSize;

  /// Title in the Popups group of the Appearance & Preferences settings page for dismissing popups when they lose focus.
  ///
  /// In en, this message translates to:
  /// **'Auto-dismiss popups'**
  String get preferenceSettingsAutoClosePopupOnBlurTitle;

  /// Description for the auto-dismiss popups item in the Popups group of the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Dismisses popups when they lose focus.'**
  String get preferenceSettingsAutoClosePopupOnBlurDesc;

  /// Prefix for the current path in the file browser and the current value in the popup position setting.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// History popup position option that places the popup near the cursor.
  ///
  /// In en, this message translates to:
  /// **'Follow Cursor'**
  String get followMousePos;

  /// History popup position option that reuses the last popup position.
  ///
  /// In en, this message translates to:
  /// **'Remember last position'**
  String get rememberLastPos;

  /// Android title in the Appearance group of the Appearance & Preferences settings page controlling whether the app appears in recent tasks.
  ///
  /// In en, this message translates to:
  /// **'Show in Recent Tasks'**
  String get showOnRecentTasks;

  /// Description for the recent-tasks switch, hiding the app from recent tasks when off.
  ///
  /// In en, this message translates to:
  /// **'When off, hide the app from recent tasks.'**
  String get showOnRecentTasksDesc;

  /// Button on the compact device page opening the local IP info dialog.
  ///
  /// In en, this message translates to:
  /// **'Show Local IP Address'**
  String get showLocalIpAddress;

  /// Title of the local IP info dialog showing interface addresses and a QR code.
  ///
  /// In en, this message translates to:
  /// **'Local IP Info'**
  String get localIpAddress;

  /// Android title in the Connection group of the Sync & Connection settings page to disconnect sync after the screen stays off.
  ///
  /// In en, this message translates to:
  /// **'Screen-off Auto Disconnect'**
  String get syncAutoCloseSettingTitle;

  /// Description for the screen-off auto-disconnect switch in the Connection group; keep it off to stay connected in the background.
  ///
  /// In en, this message translates to:
  /// **'Disconnect sync after the screen stays off for 2-10 minutes. Leave this off to keep background connections.'**
  String get syncAutoCloseSettingDesc;

  /// Tooltip for the scan button in server config dialogs to import settings via QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan QRCode'**
  String get scan;

  /// Message in server config dialogs when camera permission is missing for scanning.
  ///
  /// In en, this message translates to:
  /// **'Please grant camera permission'**
  String get noCameraPermission;

  /// Message shown when photo library permission is missing in sync settings and preview.
  ///
  /// In en, this message translates to:
  /// **'Please grant photo permission'**
  String get noPhotoPermission;

  /// Dialog prompting the user to grant notification permission.
  ///
  /// In en, this message translates to:
  /// **'Please grant notification permission'**
  String get noNotificationPermission;

  /// Title of the photo permission item on the iOS permission settings page.
  ///
  /// In en, this message translates to:
  /// **'Photo Permission'**
  String get permissionSettingsIOSPhotosTitle;

  /// Description for the iOS photo permission item; images cannot be saved without it.
  ///
  /// In en, this message translates to:
  /// **'Without this permission, images cannot be saved to Photos.'**
  String get permissionSettingsIOSPhotosDesc;

  /// Page title for scanning a QR code to connect a device.
  ///
  /// In en, this message translates to:
  /// **'Scan to Connect'**
  String get qrCodeScannerPageTitle;

  /// Error toast when the scanned code is not a valid ClipShare connection QR code.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a ClipShare connection QR code. Please check.'**
  String get qrCodeScanError;

  /// Loading and button text in the add-device dialog while connecting.
  ///
  /// In en, this message translates to:
  /// **'Attempting to connect'**
  String get attemptingToConnect;

  /// Title of the card on the forward settings page showing server status.
  ///
  /// In en, this message translates to:
  /// **'Forward Status'**
  String get forwardServerStatus;

  /// Status text shown when the forward server is connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// Status label on device cards and detail drawer for a disconnected device.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// Status text shown while the forward server initializes.
  ///
  /// In en, this message translates to:
  /// **'Initializing'**
  String get initializing;

  /// Status label on device cards and detail drawer while the device is connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// Toggle label in the add-device dialog for connecting through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward Mode'**
  String get forwardMode;

  /// Field label for the device ID in the add-device dialog and device details.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get deviceId;

  /// Toast in the add-device flow when the forward server is not connected.
  ///
  /// In en, this message translates to:
  /// **'Not connected to the forward server'**
  String get forwardServerNotConnected;

  /// Settings section name leading to the data cleanup feature.
  ///
  /// In en, this message translates to:
  /// **'Clean Data'**
  String get dataCleanup;

  /// Android title in the Sync group of the Sync & Connection settings page to auto-sync screenshots after capture.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync Screenshots'**
  String get syncSettingsAutoCopyScreenShotTitle;

  /// Description for the auto-sync-screenshot switch in the Sync group, noting possible background delays on some systems.
  ///
  /// In en, this message translates to:
  /// **'Background sync may be delayed on some systems.'**
  String get syncSettingsAutoCopyScreenShotDesc;

  /// Title in the Appearance group of the Appearance & Preferences settings page for adaptive quick bar overlay width.
  ///
  /// In en, this message translates to:
  /// **'Auto Quick Bar Width'**
  String get quickBarOverlayAutoWidth;

  /// Description for the adaptive quick bar width switch: shrink the overlay when items overflow to avoid clipped items.
  ///
  /// In en, this message translates to:
  /// **'Shrink the compact quick bar overlay when items overflow to avoid clipped items.'**
  String get quickBarOverlayAutoWidthDesc;

  /// Section title of the filter card on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// Monday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// Tuesday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// Wednesday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// Thursday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// Friday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// Saturday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// Sunday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// Title of the clipboard service error notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get defaultClipboardServerNotificationCfgErrorTitle;

  /// Prefix for the Android clipboard service error notification body; empty means no prefix.
  ///
  /// In en, this message translates to:
  /// **''**
  String get defaultClipboardServerNotificationCfgErrorTextPrefix;

  /// Title of the clipboard listening stopped notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get defaultClipboardServerNotificationCfgStopListeningTitle;

  /// Body of the notification shown when clipboard listening stops.
  ///
  /// In en, this message translates to:
  /// **'Clipboard listening stopped'**
  String get defaultClipboardServerNotificationCfgStopListeningText;

  /// Title of the clipboard service running notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Service is running'**
  String get defaultClipboardServerNotificationCfgRunningTitle;

  /// Body of the clipboard service notification indicating Shizuku mode.
  ///
  /// In en, this message translates to:
  /// **'Shizuku mode is active'**
  String get defaultClipboardServerNotificationCfgShizukuRunningText;

  /// Body of the clipboard service notification indicating Root mode.
  ///
  /// In en, this message translates to:
  /// **'Root mode is active'**
  String get defaultClipboardServerNotificationCfgRootRunningText;

  /// Title of the Android notification shown when Shizuku disconnects.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get defaultClipboardServerNotificationCfgShizukuDisconnectedTitle;

  /// Body of the notification when Shizuku disconnects, prompting to check its status.
  ///
  /// In en, this message translates to:
  /// **'Shizuku disconnected. Check its status.'**
  String get defaultClipboardServerNotificationCfgShizukuDisconnectedText;

  /// Title of the Android notification while waiting for the clipboard service to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Service'**
  String get defaultClipboardServerNotificationCfgWaitingRunningTitle;

  /// Body of the notification while waiting for the clipboard service to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting for service to start'**
  String get defaultClipboardServerNotificationCfgWaitingRunningText;

  /// Success toast on the home page after a file transfer starts, pointing to the progress.
  ///
  /// In en, this message translates to:
  /// **'File transfer started. Check the send progress.'**
  String get startSendFileToast;

  /// Label for the folder name field in the file browser and folder type in the send list.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// Tooltip for the remove button in the file transfer pending list.
  ///
  /// In en, this message translates to:
  /// **'Remove from pending list'**
  String get removeFromPendingList;

  /// Section heading for online devices in the status bar popover and file transfer device picker.
  ///
  /// In en, this message translates to:
  /// **'Online devices'**
  String get onlineDevices;

  /// Protocol badge in the wide status bar device row for a device connected via forward sync.
  ///
  /// In en, this message translates to:
  /// **'Relay sync'**
  String get deviceProtocolRelay;

  /// Protocol badge in the wide status bar device row for a WebDAV storage device.
  ///
  /// In en, this message translates to:
  /// **'WebDAV'**
  String get deviceProtocolWebdav;

  /// Protocol badge in the wide status bar device row for an S3 storage device.
  ///
  /// In en, this message translates to:
  /// **'S3 storage'**
  String get deviceProtocolS3;

  /// Entry button at the bottom of the wide status bar device popover that opens device management.
  ///
  /// In en, this message translates to:
  /// **'Manage devices'**
  String get manageDevices;

  /// Empty-state text shown when no devices are online, in the status popover and device selector.
  ///
  /// In en, this message translates to:
  /// **'No online devices'**
  String get noOnlineDevices;

  /// Title of the pending files list.
  ///
  /// In en, this message translates to:
  /// **'Pending files'**
  String get pendingFiles;

  /// Tooltip for the button that clears the pending files list.
  ///
  /// In en, this message translates to:
  /// **'Clear pending list'**
  String get clearPendingFiles;

  /// Count line in the pending files list; {len} is the total number of files.
  ///
  /// In en, this message translates to:
  /// **'{len} files total'**
  String pendingFileLen(String len);

  /// Label for adding files through the system file picker.
  ///
  /// In en, this message translates to:
  /// **'Add Files'**
  String get addFilesFromSystem;

  /// Tooltip on the home floating button that opens the pending files panel.
  ///
  /// In en, this message translates to:
  /// **'View Pending Files'**
  String get viewPendingFiles;

  /// Action label for sending pending files, on the home send button and transfers popover.
  ///
  /// In en, this message translates to:
  /// **'Send Files'**
  String get sendFiles;

  /// Section header for choosing recipient devices in the send window.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get sendTo;

  /// Section header of the pending file area in the send window; {count} is the number of files.
  ///
  /// In en, this message translates to:
  /// **'Pending files ({count})'**
  String sendPendingCount(String count);

  /// Primary action button in the send window that queues the pending files.
  ///
  /// In en, this message translates to:
  /// **'Add to Send Queue'**
  String get joinSendQueue;

  /// Button in the send window that opens the system file picker.
  ///
  /// In en, this message translates to:
  /// **'Choose from device'**
  String get chooseFromLocal;

  /// Empty-state hint in the pending file list on mobile, prompting users to pick files; drag-and-drop is unavailable on mobile.
  ///
  /// In en, this message translates to:
  /// **'Select files to send'**
  String get chooseFileToSend;

  /// Title of the overlay shown while files are dragged over the send window.
  ///
  /// In en, this message translates to:
  /// **'Drop to send'**
  String get dropToSend;

  /// Subtitle of the overlay shown while files are dragged over the send window.
  ///
  /// In en, this message translates to:
  /// **'Multiple files at once'**
  String get dropMultipleHint;

  /// Dialog tip shown when the directory chosen in backup or sync settings is not writable.
  ///
  /// In en, this message translates to:
  /// **'The selected location is not writable. Choose another one.'**
  String get unWriteablePathTips;

  /// Title of the clipboard detection mode setting.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Detection Mode'**
  String get clipboardListeningWay;

  /// Info hint entry next to the clipboard detection mode setting.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get clipboardListeningWayTips;

  /// Clipboard detection mode option using hidden system APIs.
  ///
  /// In en, this message translates to:
  /// **'Hidden API'**
  String get clipboardListeningWithSystemHiddenApi;

  /// Clipboard detection mode option that relies on system logs.
  ///
  /// In en, this message translates to:
  /// **'System Logs'**
  String get clipboardListeningWithSystemLogs;

  /// Explanation dialog for clipboard detection modes, covering compatibility limits.
  ///
  /// In en, this message translates to:
  /// **'Two detection modes are available, but your device may not support both. The default uses system logs, which may not work on some devices.\n\nFor example, system log detection does not work on OriginOS. Choose the mode that fits your device.'**
  String get clipboardListeningWayTipsDetail;

  /// Confirmation dialog before switching clipboard listening mode; {way} is the target mode name.
  ///
  /// In en, this message translates to:
  /// **'Switch detection mode?\n\nNew mode: {way}'**
  String clipboardListeningWayToggleConfirmContent(String way);

  /// Title of the toggle in the Popups group of the Appearance & Preferences settings page that closes the popup with the same hotkey.
  ///
  /// In en, this message translates to:
  /// **'Hotkey Toggles Popup'**
  String get closeOnSameHotKeyTitle;

  /// Description for the hotkey switch: one hotkey both opens and closes the popup.
  ///
  /// In en, this message translates to:
  /// **'Use the popup hotkey to both open and close it.'**
  String get closeOnSameHotKeyDesc;

  /// Title of the setting for the history popup paste trigger.
  ///
  /// In en, this message translates to:
  /// **'History popup paste trigger'**
  String get clickToPasteTitle;

  /// Description of the setting showing single-click currently pastes.
  ///
  /// In en, this message translates to:
  /// **'Current: single-click'**
  String get clickToPasteDescSingle;

  /// Description of the setting showing double-click currently pastes.
  ///
  /// In en, this message translates to:
  /// **'Current: double-click'**
  String get clickToPasteDescDouble;

  /// History preview page button that saves the content to the local device.
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get saveToLocal;

  /// History preview page action that opens the content with another app.
  ///
  /// In en, this message translates to:
  /// **'Open with Other Apps'**
  String get openWithOtherApplications;

  /// Title of the toggle in the Sync group of the Sync & Connection settings page that scans for devices when the screen turns on.
  ///
  /// In en, this message translates to:
  /// **'Discover Devices on Wake'**
  String get enableAutoSyncOnScreenOpenedTitle;

  /// Description for the screen-on auto-sync switch in the Sync group, noting reconnection may fail when the network changes while the screen is off.
  ///
  /// In en, this message translates to:
  /// **'Scan for devices when the screen turns on. If screen-off auto-disconnect is on, network switches while off may not reconnect.'**
  String get enableAutoSyncOnScreenOpenedDesc;

  /// Discovery status text in the status bar while connecting to paired devices.
  ///
  /// In en, this message translates to:
  /// **'Connecting paired devices'**
  String get deviceDiscoveryStatusViaPaired;

  /// History page tooltip and action label for exporting records to Excel.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel'**
  String get export2Excel;

  /// Default file name for the exported history Excel file.
  ///
  /// In en, this message translates to:
  /// **'HistoryRecordsExport.xlsx'**
  String get export2ExcelFileName;

  /// Confirmation dialog before exporting history, noting that the current filters apply.
  ///
  /// In en, this message translates to:
  /// **'Export using the current filters?\nFile sync records will not be exported.'**
  String get historyOutputTips;

  /// Loading text shown while an export is running, in backups and history export.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get exporting;

  /// Action label for editing record content in history cards and the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Modify Content'**
  String get modifyContent;

  /// Confirmation dialog text before saving edited record content.
  ///
  /// In en, this message translates to:
  /// **'Confirm the update content?'**
  String get confirmModifyContent;

  /// Confirmation when leaving the rule or script detail page with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Leave this page?'**
  String get unsavedTips;

  /// Generic completion label, used for the authorized guide button and the log generation success toast.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Title of the download dialog and label of its download button.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// Dialog title and loading label shown while a download is in progress.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// System notification text when a device disconnects; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Device {devName} disconnected'**
  String devDisconnectNotifyContent(String devName);

  /// System notification text when a device connects; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Device {devName} connected'**
  String devConnectedNotifyContent(String devName);

  /// Name of the clipboard settings group in the settings page.
  ///
  /// In en, this message translates to:
  /// **'Clipboard'**
  String get clipboardSettingsGroupName;

  /// Title of the hotkey setting that takes over Win+V.
  ///
  /// In en, this message translates to:
  /// **'Take Over Win+V'**
  String get clipboardSettingsTakeOverWinVTitle;

  /// Description for the Win+V takeover switch; Win+V opens the history popup when enabled.
  ///
  /// In en, this message translates to:
  /// **'Use Win+V to open the history popup.'**
  String get clipboardSettingsTakeOverWinVDesc;

  /// Confirmation before taking over Win+V, noting the system hotkey change and Explorer restart.
  ///
  /// In en, this message translates to:
  /// **'Taking over Win+V changes the current user\'\'s system hotkey setting and restarts Explorer so it takes effect immediately. Continue?'**
  String get clipboardSettingsTakeOverWinVDialogContent;

  /// Title of the hotkey setting that restores Win+V on app exit.
  ///
  /// In en, this message translates to:
  /// **'Restore on App Exit'**
  String get clipboardSettingsRestoreWinVOnExitTitle;

  /// Description for the restore-Win+V switch, restoring the system shortcut on exit or uninstall.
  ///
  /// In en, this message translates to:
  /// **'Automatically restore Win+V when the app exits or is uninstalled.'**
  String get clipboardSettingsRestoreWinVOnExitDesc;

  /// Title of the clipboard setting that records the clipboard source.
  ///
  /// In en, this message translates to:
  /// **'Record Clipboard Source'**
  String get clipboardSettingsSourceRecordTitle;

  /// Android-only description under the source recording toggle, requiring Accessibility.
  ///
  /// In en, this message translates to:
  /// **'Requires Accessibility to help identify the source.'**
  String get clipboardSettingsSourceRecordAndroidDesc;

  /// Title of the Accessibility permission item in permission settings.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get permissionSettingsAccessibilityTitle;

  /// Description of the Accessibility permission item, used to help detect clipboard sources.
  ///
  /// In en, this message translates to:
  /// **'Enable this to help detect clipboard sources.'**
  String get permissionSettingsAccessibilityDesc;

  /// Dialog asking to grant Accessibility when source recording is enabled without it.
  ///
  /// In en, this message translates to:
  /// **'Accessibility is off, so manual copy sources cannot be detected. Grant Accessibility access now?'**
  String get noAccessibilityPermTips;

  /// Toast when a source app icon fails to load; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'Failed to load app icon ({appName})'**
  String appIconLoadError(String appName);

  /// Info hint entry next to the source recording toggle.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get clipboardSettingsSourceRecordTitleTooltip;

  /// Explanation dialog for source recording, noting the Accessibility dependency and possible misattribution.
  ///
  /// In en, this message translates to:
  /// **'Source detection uses Accessibility to identify the current app.\n\nDetection is not always accurate. Background copies and other cases may be attributed to the wrong app.'**
  String get clipboardSettingsSourceRecordDialogContent;

  /// Generic label for record source, used as the export column header and app icon label.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// Tooltip for the button that clears a record's source app, and the compact-screen More menu item.
  ///
  /// In en, this message translates to:
  /// **'Clear source'**
  String get clearSource;

  /// Confirmation dialog before clearing a record's source info.
  ///
  /// In en, this message translates to:
  /// **'Clear the source info for this record?'**
  String get clearSourceConfirmText;

  /// Generic success toast after a clear operation.
  ///
  /// In en, this message translates to:
  /// **'Cleared successfully'**
  String get clearSuccess;

  /// Warning toast when clearing record source fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear'**
  String get clearFailed;

  /// Toggle title in notification settings for device disconnect alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify when a device disconnects'**
  String get preferenceSettingsDevDisconnNotification;

  /// Toggle title in notification settings for device connect alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify when a device connects'**
  String get preferenceSettingsDevConnNotification;

  /// Toggle title in notification settings for received-file alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify after receiving files'**
  String get preferenceSettingsNotifyOnReceivedFile;

  /// Description for the received-file notification switch; tapping the notification opens the file.
  ///
  /// In en, this message translates to:
  /// **'Click notification to open file'**
  String get preferenceSettingsNotifyOnReceivedFileDesc;

  /// Body text of the system notification shown when a file is received.
  ///
  /// In en, this message translates to:
  /// **'File received'**
  String get receivedFileNotifyContent;

  /// Status label for a transfer waiting to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waitingTransfer;

  /// Status label for a canceled transfer.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get transferCanceled;

  /// Status label shown while the sender computes the file MD5 before sending, in the progress bar and the status bar transfer popover.
  ///
  /// In en, this message translates to:
  /// **'Calculating checksum'**
  String get transferCalculating;

  /// Status label shown while the receiver verifies the MD5 of a written file, in the progress bar and the status bar transfer popover.
  ///
  /// In en, this message translates to:
  /// **'Verifying integrity'**
  String get transferVerifying;

  /// Failure status label used instead of Failed when a received file's MD5 does not match the sender's.
  ///
  /// In en, this message translates to:
  /// **'File corrupted'**
  String get transferCorrupted;

  /// Button label that clears failed and canceled transfer records.
  ///
  /// In en, this message translates to:
  /// **'Clear failed & canceled'**
  String get clearFailedTransfers;

  /// Label for notification-type records and the notification settings section, also used in generated rule names.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// Title of the database version item on the About page.
  ///
  /// In en, this message translates to:
  /// **'Database Version'**
  String get aboutPageDatabaseVersionItemName;

  /// App update dialog text announcing a new version, followed by the version number.
  ///
  /// In en, this message translates to:
  /// **'New version available'**
  String get newVersionAvailable;

  /// Title of the hotkey action that shows the main window.
  ///
  /// In en, this message translates to:
  /// **'Show Main Window'**
  String get showMainWindow;

  /// Title of the hotkey action that exits the app.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitApp;

  /// Message shown when exiting via a hotkey; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'Exiting {appName} via hotkey'**
  String exitAppViaHotKey(String appName);

  /// Confirmation dialog before clearing a hotkey.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear this shortcut key?'**
  String get clearHotKeyConfirm;

  /// Input hint in the hotkey editor asking the user to press a key combination.
  ///
  /// In en, this message translates to:
  /// **'Press a hotkey'**
  String get pleaseEnterHotKey;

  /// Menu action label that syncs data with the device.
  ///
  /// In en, this message translates to:
  /// **'Sync Data'**
  String get syncData;

  /// Title of the toggle in the Sync group of the Sync & Connection settings page that auto-syncs missing data.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync Missing Data'**
  String get syncSettingsAutoSyncMissingDataTitle;

  /// Description under the auto-sync setting in the Sync group of the Sync & Connection settings page, explaining catch-up of data missed while offline.
  ///
  /// In en, this message translates to:
  /// **'After a device reconnects, sync data missed while it was offline.'**
  String get syncSettingsAutoSyncMissingDataDesc;

  /// Device page toast confirming that data synchronization has started.
  ///
  /// In en, this message translates to:
  /// **'Syncing data'**
  String get syncingData;

  /// Label for the clipboard content in rule match results and exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// Label for the record time in the history detail drawer and exported sheets.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// Label in record details showing the word count for text records.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get wordCount;

  /// Size label for non-text records in the history detail drawer, shown instead of word count.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get contentSize;

  /// Header for the record type column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// Label for the source device in the history detail drawer and exported sheets.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// Header of the pinned column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Is Pinned'**
  String get isPinned;

  /// Header of the content length column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Content Length'**
  String get contentLength;

  /// Label for the matched title in rule match results.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// Title of the toggle in notification settings that shows notifications from connected mobile devices.
  ///
  /// In en, this message translates to:
  /// **'Mobile Device Notifications'**
  String get preferenceSettingsShowMobileNotificationTitle;

  /// Description under the mobile notification toggle, noting that notification recording must be enabled on the source device.
  ///
  /// In en, this message translates to:
  /// **'Show connected mobile notifications here. Enable source-device history first.'**
  String get preferenceSettingsShowMobileNotificationDesc;

  /// Title of the notification history permission entry in permission settings.
  ///
  /// In en, this message translates to:
  /// **'Notification History Access'**
  String get permissionSettingsNotificationRecordTitle;

  /// Description for the notification history permission, warning that it may keep the app process from fully stopping.
  ///
  /// In en, this message translates to:
  /// **'Records notification history. On some devices it may keep the app from fully stopping; revoke it before stopping the app.'**
  String get permissionSettingsNotificationRecordDesc;

  /// Prompt shown when notification recording is enabled but notification history access is missing.
  ///
  /// In en, this message translates to:
  /// **'Notification History access is missing, so notification history cannot be recorded.'**
  String get noNotificationRecordPermTips;

  /// Title of the toggle in notification settings that records notification history.
  ///
  /// In en, this message translates to:
  /// **'Record Notification History'**
  String get recordNotification;

  /// Title of the crash log auto-upload toggle in log settings.
  ///
  /// In en, this message translates to:
  /// **'Auto-upload Crash Logs'**
  String get logSettingsAutoUploadCrashLogTitle;

  /// Description under the crash log auto-upload toggle, explaining it helps analyze crashes.
  ///
  /// In en, this message translates to:
  /// **'Upload crash logs after an app crash to help developers analyze issues.'**
  String get logSettingsAutoUploadCrashLogDesc;

  /// Help tip for the crash log upload toggle; ACRA uploads only data needed for analysis.
  ///
  /// In en, this message translates to:
  /// **'Uses ACRA to upload only the data needed for analysis, including the crash stack trace. Logs may be uploaded the next time the app starts.'**
  String get logSettingsAutoUploadCrashLogTips;

  /// Name of the backup and restore group in settings.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupRestore;

  /// Title of the backup setting card and the backup option.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// Title of the restore setting card and the restore option.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// Description of the backup setting card, explaining export of a backup file for later restore.
  ///
  /// In en, this message translates to:
  /// **'Export a backup file for restoring the database later.'**
  String get backupSettingDesc;

  /// Description of the restore setting card, explaining restoring data from a backup file.
  ///
  /// In en, this message translates to:
  /// **'Restore data from a backup file.'**
  String get restoreSettingDesc;

  /// Button label on the backup card that starts the backup.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startUp;

  /// Toast shown when the user cancels a backup or restore operation.
  ///
  /// In en, this message translates to:
  /// **'User cancelled'**
  String get userCancelled;

  /// Warning toast shown when a running backup is cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// Tip shown when backup export or upload fails, pointing the user to logs.
  ///
  /// In en, this message translates to:
  /// **'Export failed, see logs for details'**
  String get exportFailedAndViewLogs;

  /// Tip shown after a backup is exported successfully.
  ///
  /// In en, this message translates to:
  /// **'Export succeeded'**
  String get exportSuccess;

  /// Loading text shown in the progress dialog while importing a backup.
  ///
  /// In en, this message translates to:
  /// **'Importing'**
  String get importing;

  /// Title of the dialog shown when restoring from a backup fails.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// Title of the dialog shown after a backup is imported successfully.
  ///
  /// In en, this message translates to:
  /// **'Import succeeded'**
  String get importSuccess;

  /// Body of the dialog after a successful import, asking the user to restart the app to load new data.
  ///
  /// In en, this message translates to:
  /// **'Please restart the app manually to load the latest data and configuration'**
  String get restoreRestartPrompt;

  /// Loading text and accessibility label used by the generic loading dialog.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// Loading text shown on the word segmentation page while processing.
  ///
  /// In en, this message translates to:
  /// **'Segmenting'**
  String get segmenting;

  /// Language option meaning automatic selection based on the system language.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// Tooltip in the sync settings page noting that double-clicking the path opens it.
  ///
  /// In en, this message translates to:
  /// **'Double-click to open path'**
  String get doubleClick2OpenPath;

  /// Tooltip for the developer button on the about page and its search entry; also the database editor page title.
  ///
  /// In en, this message translates to:
  /// **'Edit Database'**
  String get editDb;

  /// Placeholder hint in the SQL input field of the database editor.
  ///
  /// In en, this message translates to:
  /// **'Enter SQL here...'**
  String get enterSQLHere;

  /// Caption above the optional table name chips in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Optional table names:'**
  String get optionalTables;

  /// Label and tooltip of the execute button in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Execute SQL'**
  String get execSQL;

  /// Confirmation prompt before running a SELECT without LIMIT, warning of possible performance issues.
  ///
  /// In en, this message translates to:
  /// **'This appears to be a SELECT statement without LIMIT clause. Large result sets may cause performance issues. Continue anyway?'**
  String get execSQLNoLimitTips;

  /// Tooltip for the toggle that enables or disables query LIMIT detection.
  ///
  /// In en, this message translates to:
  /// **'Toggle query LIMIT detection'**
  String get toggleSQLLimitCheck;

  /// Label for the result area in rule match output and the database editor.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// Title of the dialog shown when SQL execution fails in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Execution failed'**
  String get execFailed;

  /// Status label in forward settings showing the notification service state.
  ///
  /// In en, this message translates to:
  /// **'Notification Status'**
  String get notificationServerStatus;

  /// Explanation of the notification service, covering storage-based forward and privacy.
  ///
  /// In en, this message translates to:
  /// **'When storage is used as the forward method, devices cannot automatically tell when data needs to be synced.\nA notification service is used to notify devices about changes.\nYou can use either a self-hosted service or a public service.\nNotification messages do not contain sensitive data.'**
  String get notificationServerTips;

  /// Title of the WebDAV configuration entry in forward settings.
  ///
  /// In en, this message translates to:
  /// **'WebDAV Settings'**
  String get forwardSettingsWebDAVTitle;

  /// Title of the object storage configuration entry in forward settings.
  ///
  /// In en, this message translates to:
  /// **'S3 Settings'**
  String get forwardSettingsS3Title;

  /// Title of the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Configure WebDAV'**
  String get configureWebDAVServer;

  /// Validation error in the WebDAV dialog when the server URL is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter WebDAV server URL'**
  String get webdavServerUrlRequired;

  /// Validation error when the WebDAV URL lacks an http:// or https:// prefix.
  ///
  /// In en, this message translates to:
  /// **'URL must start with http:// or https://'**
  String get webdavUrlMustStartWithHttp;

  /// Validation error in the WebDAV dialog when the username is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter username'**
  String get usernameRequired;

  /// Validation error in the WebDAV dialog when the password is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter password'**
  String get passwordRequired;

  /// Validation error in WebDAV and S3 dialogs when the base directory is empty.
  ///
  /// In en, this message translates to:
  /// **'Please select base directory'**
  String get baseDirectoryRequired;

  /// Validation error when the base directory does not start with a slash.
  ///
  /// In en, this message translates to:
  /// **'Base directory must start with /'**
  String get baseDirectoryMustStartWithSlash;

  /// Label of the server URL field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// Label of the username field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// Label of the password field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Label of the storage path field in WebDAV and S3 configuration dialogs.
  ///
  /// In en, this message translates to:
  /// **'Storage Path'**
  String get storagePath;

  /// Hint text in the storage path picker, prompting selection of a base path.
  ///
  /// In en, this message translates to:
  /// **'Select Storage Path'**
  String get storagePathHint;

  /// Validation error shown when the server URL format is invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the correct URL'**
  String get pleaseInputCorrectURL;

  /// Validation error in WebDAV and S3 dialogs when the config name is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter config name'**
  String get nameRequired;

  /// Label of the config name field in WebDAV and S3 dialogs.
  ///
  /// In en, this message translates to:
  /// **'Config Name'**
  String get configName;

  /// Placeholder shown in forward settings when no WebDAV or S3 config is selected.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noConfig;

  /// Validation error in the S3 dialog when the endpoint is empty.
  ///
  /// In en, this message translates to:
  /// **'S3 endpoint is required'**
  String get s3EndpointRequired;

  /// Validation error in the S3 dialog when the Access Key is empty.
  ///
  /// In en, this message translates to:
  /// **'Access Key is required'**
  String get accessKeyRequired;

  /// Validation error in the S3 dialog when the Secret Key is empty.
  ///
  /// In en, this message translates to:
  /// **'Secret Key is required'**
  String get secretKeyRequired;

  /// Validation error in the S3 dialog when the bucket name is empty.
  ///
  /// In en, this message translates to:
  /// **'Bucket name is required'**
  String get bucketNameRequired;

  /// Title of the S3 storage configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Configure S3 Storage'**
  String get configureS3Storage;

  /// Label of the endpoint field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get endpoint;

  /// Label of the Access Key field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Access Key'**
  String get s3AccessKey;

  /// Label of the Secret Key field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Secret Key'**
  String get s3SecretKey;

  /// Label of the bucket name field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Bucket Name'**
  String get bucketName;

  /// Label of the region field in the S3 dialog, marked optional except for Aliyun OSS.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// Suffix appended to config labels marking a field as optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// Label of the storage type selector in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Storage Type'**
  String get objectStorageType;

  /// Display name of the storage type meaning the standard S3 protocol.
  ///
  /// In en, this message translates to:
  /// **'Standard S3 protocol'**
  String get standardS3Protocol;

  /// Object storage type option for Alibaba Cloud OSS.
  ///
  /// In en, this message translates to:
  /// **'Alibaba Cloud OSS'**
  String get aliyunOss;

  /// Validation error in the S3 configuration dialog when the endpoint domain is invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid domain'**
  String get pleaseInputCorrectDomain;

  /// Settings item and dialog title for the notification server configuration under forward settings.
  ///
  /// In en, this message translates to:
  /// **'Notification Server Settings'**
  String get notificationServerConfigure;

  /// Input label for the notification server address in its edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Notification Server Address'**
  String get notificationServerAddress;

  /// Validation error in the S3 configuration dialog when the region is missing.
  ///
  /// In en, this message translates to:
  /// **'Region is required'**
  String get regionRequired;

  /// Validation error for the notification server address, requiring a ws:// or wss:// URL.
  ///
  /// In en, this message translates to:
  /// **'Please enter the correct address (ws:// or wss://)'**
  String get pleaseInputCorrectWsURL;

  /// Title of the directory picker when choosing a storage path in storage configuration.
  ///
  /// In en, this message translates to:
  /// **'Select Storage Path'**
  String get selectStoragePath;

  /// Tooltip on the storage path field explaining that the value is read-only.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get readonly;

  /// Version label used for server version rows and the backup type name.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// Confirmation shown before switching the forward method, warning that current forward connections will be dropped.
  ///
  /// In en, this message translates to:
  /// **'Switch forward method? Current forward connections will be disconnected.'**
  String get changeForwardWayConfirm;

  /// Name of the S3-compatible object storage type used in storage and forward settings.
  ///
  /// In en, this message translates to:
  /// **'S3'**
  String get s3;

  /// Generic None label shown when no forward method or permission is set.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// Label of the server-based forward method and the forward server settings section.
  ///
  /// In en, this message translates to:
  /// **'Forward Server'**
  String get forwardServer;

  /// Prompt when backing up or restoring via WebDAV without a WebDAV configuration, asking to configure it first.
  ///
  /// In en, this message translates to:
  /// **'Configure WebDAV first'**
  String get forwardSettingsForwardEnableRequiredWebDAVText;

  /// Prompt when backing up or restoring via S3 without an S3 configuration, asking to configure it first.
  ///
  /// In en, this message translates to:
  /// **'Configure S3 first'**
  String get forwardSettingsForwardEnableRequiredS3Text;

  /// Title of the create folder dialog in the file browser, also used as a tip when creating the backup directory fails.
  ///
  /// In en, this message translates to:
  /// **'Create Folder'**
  String get createFolder;

  /// Validation error for an invalid folder name, requiring no special characters and under 255 characters.
  ///
  /// In en, this message translates to:
  /// **'Invalid name, cannot contain special characters and must be less than 255 characters'**
  String get invalidFolderName;

  /// Toast shown when creating a new folder fails.
  ///
  /// In en, this message translates to:
  /// **'Creation failed'**
  String get createFailed;

  /// Warning when the storage path is the root path, which cannot serve as the forward working directory.
  ///
  /// In en, this message translates to:
  /// **'The storage path cannot be the root path'**
  String get rootPathCannotEnableForward;

  /// Help text in the S3 configuration explaining compatible object storage services and supported providers.
  ///
  /// In en, this message translates to:
  /// **'Any object storage service compatible with the standard S3 protocol can be configured directly.\n\nTencent Cloud and Qiniu Cloud have been tested and work well.\n\nAlibaba Cloud OSS requires separate settings.'**
  String get s3TypeTips;

  /// Title of the forward method setting on the forward settings page.
  ///
  /// In en, this message translates to:
  /// **'Forward Method'**
  String get forwardWay;

  /// Backup and restore item label for app configuration.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get backupTypeConfig;

  /// Backup and restore item label for clipboard source.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Source'**
  String get backupTypeAppInfo;

  /// Backup and restore item label for paired device information.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get backupTypeDevice;

  /// Backup and restore item label for clipboard history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get backupTypeHistory;

  /// Backup and restore item label for history tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get backupTypeHistoryTag;

  /// Backup and restore item label for operation records.
  ///
  /// In en, this message translates to:
  /// **'Operation Record'**
  String get backupTypeOperationRecord;

  /// Backup and restore item label for sync records.
  ///
  /// In en, this message translates to:
  /// **'Sync Record'**
  String get backupTypeOperationSync;

  /// Title of the dialog for selecting items to include in a backup or restore.
  ///
  /// In en, this message translates to:
  /// **'Select Backup Items'**
  String get selectBackupItems;

  /// Device online status label used in device details and status filters.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// Device offline status label used in device details and status filters.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// Button on the final guide page to enter the app.
  ///
  /// In en, this message translates to:
  /// **'Enter App'**
  String get enterSoftware;

  /// Segment Words action in the history card context menu for splitting text.
  ///
  /// In en, this message translates to:
  /// **'Segment Words'**
  String get segmentWords;

  /// Button in the missing dictionary dialog to download files manually from Github.
  ///
  /// In en, this message translates to:
  /// **'Download from Github'**
  String get downloadFromGithub;

  /// Message in the missing dictionary dialog; {dirPath} is the folder where the files must be placed.
  ///
  /// In en, this message translates to:
  /// **'Jieba files not found.\nDownload them and copy them to:\n{dirPath}\nOnly dict.txt and prob_emit.txt are required.'**
  String notFoundJiebaFiles(String dirPath);

  /// Button in the missing dictionary dialog to download and install the dictionary.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get installJiebaDictFile;

  /// Error toast when downloading backup files or segmentation dictionaries fails.
  ///
  /// In en, this message translates to:
  /// **'Download failed!'**
  String get downloadFailed;

  /// Success toast after the segmentation dictionary files are installed.
  ///
  /// In en, this message translates to:
  /// **'Jieba files installed'**
  String get jiebaFileInstallSuccess;

  /// Security settings item and dialog title for the encryption key.
  ///
  /// In en, this message translates to:
  /// **'Encryption Key'**
  String get encryptKey;

  /// Validation error for the encryption key, requiring at least 8 characters with no whitespace.
  ///
  /// In en, this message translates to:
  /// **'Length must be at least 8 characters and cannot contain whitespace'**
  String get encryptKeyErrorTip;

  /// Confirmation shown when clearing the encryption key in the edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Confirm clear encryption key?'**
  String get confirmClearEncryptKey;

  /// Warning toast when authentication fails before editing the encryption key.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed'**
  String get authFailed;

  /// Name of the security setting switch that encrypts key exchange parameters.
  ///
  /// In en, this message translates to:
  /// **'Encrypt Key Exchange'**
  String get dhKeySettingName;

  /// Description of the key exchange encryption switch, requiring all connected devices to enable it with the same password.
  ///
  /// In en, this message translates to:
  /// **'All devices need this and the same password, or connection fails.'**
  String get dhKeySettingDesc;

  /// Detail dialog explaining key exchange encryption, its requirements and that it is optional.
  ///
  /// In en, this message translates to:
  /// **'Encrypts the Diffie-Hellman key exchange parameters used during device connection.\nWhen enabled, all connected devices must enable this and use the same password, or they cannot connect.\n\nLeaving it off is also acceptable.'**
  String get dhKeySettingTips;

  /// Title of the sync date range setting in the Sync group of the Sync & Connection settings page and its selection dialog.
  ///
  /// In en, this message translates to:
  /// **'Sync Date Range'**
  String get syncOutDateSettingTitle;

  /// Description of the sync date range setting in the Sync group, syncing only data within the selected period.
  ///
  /// In en, this message translates to:
  /// **'Sync only data in the selected time range.'**
  String get syncOutDateSettingDesc;

  /// Loading dialog text shown while a lengthy task such as generating logs runs.
  ///
  /// In en, this message translates to:
  /// **'Please wait...'**
  String get pleaseWait;

  /// Button on the logs page to generate Android native logs for today.
  ///
  /// In en, this message translates to:
  /// **'Generate Android native logs (today)'**
  String get generateTodayAndroidLog;

  /// Title of the setting to exclude network interfaces from device discovery.
  ///
  /// In en, this message translates to:
  /// **'Exclude Discovery NICs'**
  String get noDiscoveryIfsSettingTitle;

  /// Description of the excluded NIC setting, skipping selected interfaces during subnet scans.
  ///
  /// In en, this message translates to:
  /// **'Skip selected NICs during subnet scans.'**
  String get noDiscoveryIfsSettingDesc;

  /// Title of the discovery setting that limits subnet scans to manual triggers.
  ///
  /// In en, this message translates to:
  /// **'Manual Subnet Scan Only'**
  String get onlyManualDiscoverySubNetSettingTitle;

  /// Description of manual-only subnet scanning, with no automatic scans after network changes or screen wake.
  ///
  /// In en, this message translates to:
  /// **'No auto scans after network changes or screen wake; scan from Devices.'**
  String get onlyManualDiscoverySubNetSettingDesc;

  /// Title of the setting in the Connection group of the Sync & Connection settings page to keep existing connections on network switches.
  ///
  /// In en, this message translates to:
  /// **'Keep Existing Connections'**
  String get keepConnectionsOnNetworkSwitchTitle;

  /// Description in the Connection group of keeping connections on network switches, reconnecting only on specific network changes.
  ///
  /// In en, this message translates to:
  /// **'Reconnect only on Wi-Fi/mobile or online/offline changes; otherwise keep existing connections.'**
  String get keepConnectionsOnNetworkSwitchDesc;

  /// Not now button in permission or prompt dialogs that dismisses the request for this time.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// FAQ entry in the About page help secondary page; opens the external FAQ.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get faq;

  /// Android clipboard setting switch for sending a broadcast when data is added.
  ///
  /// In en, this message translates to:
  /// **'Send broadcast when adding data'**
  String get sendBroadcastOnAddData;

  /// Description of the broadcast switch, letting apps such as Tasker process clipboard changes.
  ///
  /// In en, this message translates to:
  /// **'Send a system broadcast on clipboard changes or synced data so apps like Tasker can process it.'**
  String get sendBroadcastOnAddDataDesc;

  /// Tooltip on the info icon indicating that a detailed explanation is available.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explain;

  /// Broadcast feature help dialog; {kOnHistoryChangedBroadcastAction} is the broadcast action.
  ///
  /// In en, this message translates to:
  /// **'The broadcast Action is: {kOnHistoryChangedBroadcastAction}\n\nThe current broadcast contains the following variables:\n1.type: Content type, valid values are: text, image, sms, file, notification\n2. content: Content, when it is an image or file, it is a local path; when it is a notification, it is JSON\n3. from_dev_id: Source device ID\n4. from_dev_name: Source device name'**
  String sendBroadcastOnAddDataTips(String kOnHistoryChangedBroadcastAction);

  /// Name of the switch in the Sync group of the Sync & Connection settings page to retry copying the latest data after unlock.
  ///
  /// In en, this message translates to:
  /// **'Retry Latest Copy After Unlock'**
  String get recopyOnScreenUnlockedTitle;

  /// Description in the Sync group of retrying copy after unlock when automatic copy fails while the screen is locked.
  ///
  /// In en, this message translates to:
  /// **'On some systems, auto-copy fails while locked. Retry copying the latest synced data after unlock.'**
  String get recopyOnScreenUnlockedTitleDesc;

  /// Title of the rules settings section and the rules management page.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rulesManagement;

  /// Name of the clipboard setting switch to skip recording excluded formats.
  ///
  /// In en, this message translates to:
  /// **'Skip Excluded Formats'**
  String get excludePrivateFormat;

  /// Description of the switch, skipping clipboard entries marked for exclusion.
  ///
  /// In en, this message translates to:
  /// **'Do not record clipboard entries marked for exclusion.'**
  String get excludePrivateFormatDesc;

  /// Explanation dialog for excluded formats, noting entries with the marker are not recorded.
  ///
  /// In en, this message translates to:
  /// **'When clipboard content contains the ExcludeClipboardContentFromMonitorProcessing marker, it will not be recorded.'**
  String get excludePrivateFormatTips;

  /// Label for the keep-last-days filter chip and day count input on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Keep Last'**
  String get retainDays;

  /// Only local checkbox in the history delete confirmation to remove only local records.
  ///
  /// In en, this message translates to:
  /// **'Only Local'**
  String get onlyLocal;

  /// Title of the picture-in-picture switch on the floating window settings page.
  ///
  /// In en, this message translates to:
  /// **'Enable Picture-in-Picture'**
  String get enablePIP;

  /// Description of the picture-in-picture switch, covering video playback and enhanced clipboard access.
  ///
  /// In en, this message translates to:
  /// **'Open received videos in Picture-in-Picture and improve clipboard detection.'**
  String get enablePIPTip;

  /// Title of the clipboard permission item on the permission settings page.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Permission'**
  String get permissionSettingsClipboardTitle;

  /// Description of the clipboard permission item, required on Android for background clipboard access.
  ///
  /// In en, this message translates to:
  /// **'Some Android systems allow clipboard access only while in use. Grant this to enable background clipboard access.'**
  String get permissionSettingsClipboardDesc;

  /// Backup source option indicating that backup files are stored locally.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// Connection type label indicating a direct device connection rather than via forward.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get directConnect;

  /// Title of the backup location dialog offering local, S3 or WebDAV as the backup source.
  ///
  /// In en, this message translates to:
  /// **'Backup Location'**
  String get selectBackupSource;

  /// Placeholder shown in the backup location list when the S3 or WebDAV account is not configured.
  ///
  /// In en, this message translates to:
  /// **'Not Configured'**
  String get notConfigured;

  /// Tip in the S3 and WebDAV config dialogs: backup and transfer files are kept in separate folders.
  ///
  /// In en, this message translates to:
  /// **'Backup files and transfer files are stored in different folders within the same directory.\nIf the storage path is set to /ClipShare\nthen the temporary transfer files are stored in /ClipShare/history, \nthe backup files are stored in /ClipShare/backup.'**
  String get storagePathTips;

  /// Progress dialog text while a backup archive is being uploaded to S3 or WebDAV.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get uploading;

  /// Notification settings switch title for flashing the tray icon on device connect or disconnect.
  ///
  /// In en, this message translates to:
  /// **'Flash Tray on Connect/Disconnect'**
  String get useTrayFlashingForConnectionTitle;

  /// Description under the tray flashing switch in notification settings; explains tray flashing works independently of the system notification switches.
  ///
  /// In en, this message translates to:
  /// **'Works independently of system notifications; flashes the tray icon when a device connects or disconnects.'**
  String get useTrayFlashingForConnectionDesc;

  /// Tray tooltip; {first} is the top line, {pairedCnt}/{unpairedCnt} are connected paired/unpaired counts.
  ///
  /// In en, this message translates to:
  /// **'{first}\nConnected to {pairedCnt} paired devices\nConnected to {unpairedCnt} unpaired devices'**
  String trayDevAliveTooltip(
    String first,
    String pairedCnt,
    String unpairedCnt,
  );

  /// Tooltip on the history card button to switch from original content to the extracted content.
  ///
  /// In en, this message translates to:
  /// **'Display Extracted Content'**
  String get displayExtractedContent;

  /// Tooltip on the history card button to switch back from extracted content to the original.
  ///
  /// In en, this message translates to:
  /// **'Display Original Content'**
  String get displayOriginContent;

  /// Autocomplete hint for params.isSyncDisabled; whether syncing this content is blocked.
  ///
  /// In en, this message translates to:
  /// **'Whether to prevent sync'**
  String get codePromptParamsContentIsSyncDisabled;

  /// Autocomplete hint for params.tags, the table of tags attached to the content.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get codePromptParamsContentTags;

  /// Autocomplete hint for params.extractedContent, the extracted text of the content.
  ///
  /// In en, this message translates to:
  /// **'Extracted content'**
  String get codePromptParamsContentExtracted;

  /// Autocomplete hint for params.content, the content body text.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get codePromptParamsContentDetail;

  /// Autocomplete hint for params.title, only meaningful for notification content.
  ///
  /// In en, this message translates to:
  /// **'Notification title (notification type only)'**
  String get codePromptParamsContentNotificationTitle;

  /// Autocomplete hint for params.source, a local path or app package name.
  ///
  /// In en, this message translates to:
  /// **'Source, such as a local path or app package name'**
  String get codePromptParamsContentSource;

  /// Autocomplete hint for params.sourceName, the display name of the source app.
  ///
  /// In en, this message translates to:
  /// **'Source display name, such as the app name'**
  String get codePromptParamsContentSourceName;

  /// Autocomplete hint for params.type, the content kind.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get codePromptParamsContentType;

  /// Autocomplete hint for ContentType.notification, the notification content kind.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get codePromptNotificationType;

  /// Autocomplete hint for ContentType.image, the image content kind.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get codePromptImageType;

  /// Autocomplete hint for ContentType.text, the text content kind.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get codePromptTextType;

  /// Autocomplete hint for ContentType.sms, the SMS content kind.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get codePromptSmsType;

  /// Autocomplete hint for json.encode, encoding a Lua table into a JSON string.
  ///
  /// In en, this message translates to:
  /// **'JSON encode'**
  String get codePromptJsonEncode;

  /// Autocomplete hint for json.decode, parsing a JSON string into a Lua table.
  ///
  /// In en, this message translates to:
  /// **'JSON decode'**
  String get codePromptJsonDecode;

  /// Autocomplete hint for log.error(); writes an error-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log an error-level message'**
  String get codePromptLogError;

  /// Autocomplete hint for log.warn(); writes a warning-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log a warning-level message'**
  String get codePromptLogWarn;

  /// Autocomplete hint for log.debug(); writes a debug-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log a debug-level message'**
  String get codePromptLogDebug;

  /// Autocomplete hint for log.info(); writes an info-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log an info-level message'**
  String get codePromptLogInfo;

  /// Autocomplete hint for the script ContentType table listing available content kinds.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get codePromptContentType;

  /// Autocomplete hint for the script json table providing JSON encoding and decoding.
  ///
  /// In en, this message translates to:
  /// **'JSON Module'**
  String get codePromptJson;

  /// Autocomplete hint for the script log table used to write leveled logs.
  ///
  /// In en, this message translates to:
  /// **'Log Module'**
  String get codePromptLog;

  /// Autocomplete hint for print() in scripts; prints output equivalent to logger.debug().
  ///
  /// In en, this message translates to:
  /// **'Print output, equivalent to logger.debug()'**
  String get codePromptPrint;

  /// Autocomplete hint for the Lua math table providing math functions.
  ///
  /// In en, this message translates to:
  /// **'Math Module'**
  String get codePromptMath;

  /// Autocomplete hint for the Lua string table providing string functions.
  ///
  /// In en, this message translates to:
  /// **'String Module'**
  String get codePromptString;

  /// Autocomplete hint for the Lua table library providing table manipulation functions.
  ///
  /// In en, this message translates to:
  /// **'Table manipulation Module'**
  String get codePromptTable;

  /// Autocomplete hint for the Lua utf8 table providing UTF-8 encoding functions.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 Module'**
  String get codePromptUtf8;

  /// Autocomplete hint for the Lua os table, limited to a safe subset of system functions.
  ///
  /// In en, this message translates to:
  /// **'OS Module (safe subset)'**
  String get codePromptOs;

  /// Autocomplete hint for the Lua type() function returning a value's type.
  ///
  /// In en, this message translates to:
  /// **'Get value type'**
  String get codePromptType;

  /// Autocomplete hint for tostring(), converting a value to a string.
  ///
  /// In en, this message translates to:
  /// **'Convert to string'**
  String get codePromptToString;

  /// Autocomplete hint for tonumber(), converting a value to a number.
  ///
  /// In en, this message translates to:
  /// **'Convert to number'**
  String get codePromptToNumber;

  /// Autocomplete hint for pairs(), iterating a table over key-value pairs.
  ///
  /// In en, this message translates to:
  /// **'Iterate table (key-value pairs)'**
  String get codePromptPairs;

  /// Autocomplete hint for ipairs(), iterating an array by numeric index.
  ///
  /// In en, this message translates to:
  /// **'Iterate array (numeric index)'**
  String get codePromptIpairs;

  /// Autocomplete hint for next(), returning the next element in a table.
  ///
  /// In en, this message translates to:
  /// **'Get next element'**
  String get codePromptNext;

  /// Autocomplete hint for pcall(), calling a function in protected mode.
  ///
  /// In en, this message translates to:
  /// **'Protected function call'**
  String get codePromptPcall;

  /// Autocomplete hint for xpcall(), a protected call with an error handler.
  ///
  /// In en, this message translates to:
  /// **'Protected call with error handler'**
  String get codePromptXpcall;

  /// Autocomplete hint for select(), accessing variadic arguments.
  ///
  /// In en, this message translates to:
  /// **'Access variadic arguments'**
  String get codePromptSelect;

  /// Autocomplete hint for assert(), checking a condition.
  ///
  /// In en, this message translates to:
  /// **'Assertion check'**
  String get codePromptAssert;

  /// Autocomplete hint for error(), raising an error.
  ///
  /// In en, this message translates to:
  /// **'Raise an error'**
  String get codePromptError;

  /// Autocomplete hint for math.abs(); returns the absolute value.
  ///
  /// In en, this message translates to:
  /// **'Absolute value'**
  String get codePromptMathAbs;

  /// Autocomplete hint for math.acos(); returns the arc cosine.
  ///
  /// In en, this message translates to:
  /// **'Arc cosine'**
  String get codePromptMathAcos;

  /// Autocomplete hint for math.asin(); returns the arc sine.
  ///
  /// In en, this message translates to:
  /// **'Arc sine'**
  String get codePromptMathAsin;

  /// Autocomplete hint for math.atan(); returns the arc tangent.
  ///
  /// In en, this message translates to:
  /// **'Arc tangent'**
  String get codePromptMathAtan;

  /// Autocomplete hint for math.ceil(); rounds a number up.
  ///
  /// In en, this message translates to:
  /// **'Round up'**
  String get codePromptMathCeil;

  /// Autocomplete hint for math.cos(); returns the cosine.
  ///
  /// In en, this message translates to:
  /// **'Cosine'**
  String get codePromptMathCos;

  /// Autocomplete hint for math.deg(); converts radians to degrees.
  ///
  /// In en, this message translates to:
  /// **'Radians to degrees'**
  String get codePromptMathDeg;

  /// Autocomplete hint for math.exp(); returns the exponential value.
  ///
  /// In en, this message translates to:
  /// **'Exponential'**
  String get codePromptMathExp;

  /// Autocomplete hint for math.floor(); rounds a number down.
  ///
  /// In en, this message translates to:
  /// **'Round down'**
  String get codePromptMathFloor;

  /// Autocomplete hint for math.fmod(); returns the remainder.
  ///
  /// In en, this message translates to:
  /// **'Remainder'**
  String get codePromptMathFmod;

  /// Autocomplete hint for math.huge, the largest float value.
  ///
  /// In en, this message translates to:
  /// **'Largest float value'**
  String get codePromptMathHuge;

  /// Autocomplete hint for math.log(); returns the logarithm.
  ///
  /// In en, this message translates to:
  /// **'Logarithm'**
  String get codePromptMathLog;

  /// Autocomplete hint for math.max(); returns the maximum value.
  ///
  /// In en, this message translates to:
  /// **'Maximum value'**
  String get codePromptMathMax;

  /// Autocomplete hint for math.maxinteger, the largest integer value.
  ///
  /// In en, this message translates to:
  /// **'Maximum integer'**
  String get codePromptMathMaxInteger;

  /// Autocomplete hint for math.min(); returns the minimum value.
  ///
  /// In en, this message translates to:
  /// **'Minimum value'**
  String get codePromptMathMin;

  /// Autocomplete hint for math.mininteger, the smallest integer value.
  ///
  /// In en, this message translates to:
  /// **'Minimum integer'**
  String get codePromptMathMinInteger;

  /// Autocomplete hint for math.modf(); splits a number into integer and fractional parts.
  ///
  /// In en, this message translates to:
  /// **'Integer and fractional parts'**
  String get codePromptMathModf;

  /// Autocomplete hint for math.pi, the pi constant.
  ///
  /// In en, this message translates to:
  /// **'Pi constant'**
  String get codePromptMathPi;

  /// Autocomplete hint for math.rad(); converts degrees to radians.
  ///
  /// In en, this message translates to:
  /// **'Degrees to radians'**
  String get codePromptMathRad;

  /// Autocomplete hint for math.random(); returns a random number.
  ///
  /// In en, this message translates to:
  /// **'Random number'**
  String get codePromptMathRandom;

  /// Autocomplete hint for math.randomseed(); sets the random seed.
  ///
  /// In en, this message translates to:
  /// **'Set random seed'**
  String get codePromptMathRandomSeed;

  /// Autocomplete hint for math.sin(); returns the sine.
  ///
  /// In en, this message translates to:
  /// **'Sine'**
  String get codePromptMathSin;

  /// Autocomplete hint for math.sqrt(); returns the square root.
  ///
  /// In en, this message translates to:
  /// **'Square root'**
  String get codePromptMathSqrt;

  /// Autocomplete hint for math.tan(); returns the tangent.
  ///
  /// In en, this message translates to:
  /// **'Tangent'**
  String get codePromptMathTan;

  /// Autocomplete hint for math.tointeger(); converts a value to an integer.
  ///
  /// In en, this message translates to:
  /// **'Convert to integer'**
  String get codePromptMathToInteger;

  /// Autocomplete hint for math.type(); returns the number subtype.
  ///
  /// In en, this message translates to:
  /// **'Number subtype'**
  String get codePromptMathType;

  /// Autocomplete hint for math.ult(); compares integers as unsigned values.
  ///
  /// In en, this message translates to:
  /// **'Unsigned integer comparison'**
  String get codePromptMathUlt;

  /// Autocomplete hint for string.byte(); returns character codes.
  ///
  /// In en, this message translates to:
  /// **'Character code'**
  String get codePromptStringByte;

  /// Autocomplete hint for string.char(); builds a string from character codes.
  ///
  /// In en, this message translates to:
  /// **'Create string from character codes'**
  String get codePromptStringChar;

  /// Autocomplete hint for string.dump(); dumps a function's bytecode.
  ///
  /// In en, this message translates to:
  /// **'Dump function bytecode'**
  String get codePromptStringDump;

  /// Autocomplete hint for string.len(); returns the string length.
  ///
  /// In en, this message translates to:
  /// **'String length'**
  String get codePromptStringLen;

  /// Autocomplete hint for string.sub(); returns a substring.
  ///
  /// In en, this message translates to:
  /// **'Substring'**
  String get codePromptStringSub;

  /// Completion hint for string.find, which searches for a substring.
  ///
  /// In en, this message translates to:
  /// **'Find substring'**
  String get codePromptStringFind;

  /// Completion hint for string.format, which formats a string.
  ///
  /// In en, this message translates to:
  /// **'Format string'**
  String get codePromptStringFormat;

  /// Completion hint for string.gmatch, which iterates over all matches.
  ///
  /// In en, this message translates to:
  /// **'Iterate matches'**
  String get codePromptStringGMatch;

  /// Completion hint for string.gsub, which replaces matched content.
  ///
  /// In en, this message translates to:
  /// **'Replace matches'**
  String get codePromptStringGSub;

  /// Completion hint for string.lower, which converts text to lowercase.
  ///
  /// In en, this message translates to:
  /// **'Convert to lowercase'**
  String get codePromptStringLower;

  /// Completion hint for string.match, which matches a pattern.
  ///
  /// In en, this message translates to:
  /// **'Match pattern'**
  String get codePromptStringMatch;

  /// Completion hint for string.pack, which packs values into a binary string.
  ///
  /// In en, this message translates to:
  /// **'Pack values into binary string'**
  String get codePromptStringPack;

  /// Completion hint for string.packsize, which returns the packed size.
  ///
  /// In en, this message translates to:
  /// **'Packed size'**
  String get codePromptStringPackSize;

  /// Completion hint for string.rep, which repeats a string.
  ///
  /// In en, this message translates to:
  /// **'Repeat string'**
  String get codePromptStringRep;

  /// Completion hint for string.reverse, which reverses a string.
  ///
  /// In en, this message translates to:
  /// **'Reverse string'**
  String get codePromptStringReverse;

  /// Completion hint for string.unpack, which unpacks a binary string.
  ///
  /// In en, this message translates to:
  /// **'Unpack binary string'**
  String get codePromptStringUnpack;

  /// Completion hint for string.upper, which converts text to uppercase.
  ///
  /// In en, this message translates to:
  /// **'Convert to uppercase'**
  String get codePromptStringUpper;

  /// Completion hint for table.insert, which inserts an element.
  ///
  /// In en, this message translates to:
  /// **'Insert element'**
  String get codePromptTableInsert;

  /// Completion hint for table.move, which moves elements between tables.
  ///
  /// In en, this message translates to:
  /// **'Move elements between tables'**
  String get codePromptTableMove;

  /// Completion hint for table.remove, which removes an element.
  ///
  /// In en, this message translates to:
  /// **'Remove element'**
  String get codePromptTableRemove;

  /// Completion hint for table.sort, which sorts a table.
  ///
  /// In en, this message translates to:
  /// **'Sort table'**
  String get codePromptTableSort;

  /// Completion hint for table.concat, which joins strings together.
  ///
  /// In en, this message translates to:
  /// **'Concatenate strings'**
  String get codePromptTableConcat;

  /// Completion hint for utf8.len, which returns the UTF-8 string length.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 string length'**
  String get codePromptUtf8Len;

  /// Completion hint for utf8.char, which creates a UTF-8 character.
  ///
  /// In en, this message translates to:
  /// **'Create UTF-8 character'**
  String get codePromptUtf8Char;

  /// Completion hint for utf8.charpattern, the UTF-8 character matching pattern.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 character pattern'**
  String get codePromptUtf8CharPattern;

  /// Completion hint for utf8.codes, which iterates UTF-8 code points.
  ///
  /// In en, this message translates to:
  /// **'Iterate UTF-8 code points'**
  String get codePromptUtf8Codes;

  /// Completion hint for utf8.codepoint, which returns UTF-8 code points.
  ///
  /// In en, this message translates to:
  /// **'Get UTF-8 code points'**
  String get codePromptUtf8CodePoint;

  /// Completion hint for utf8.offset, which returns the UTF-8 byte offset.
  ///
  /// In en, this message translates to:
  /// **'Get UTF-8 offset'**
  String get codePromptUtf8Offset;

  /// Completion hint for os.clock, which returns the CPU time used.
  ///
  /// In en, this message translates to:
  /// **'CPU time used'**
  String get codePromptOsClock;

  /// Completion hint for os.date, which returns the current date.
  ///
  /// In en, this message translates to:
  /// **'Get current date'**
  String get codePromptOsDate;

  /// Completion hint for os.time, which returns the timestamp.
  ///
  /// In en, this message translates to:
  /// **'Get timestamp'**
  String get codePromptOsTime;

  /// Completion hint for os.difftime, which returns a time difference.
  ///
  /// In en, this message translates to:
  /// **'Time difference'**
  String get codePromptOsDiffTime;

  /// Completion hint for _VERSION, the current Lua version.
  ///
  /// In en, this message translates to:
  /// **'Current Lua version'**
  String get codePromptLuaVersion;

  /// Completion hint for table.pack, which packs arguments into a table.
  ///
  /// In en, this message translates to:
  /// **'Pack arguments into a table'**
  String get codePromptTablePack;

  /// Completion hint for table.unpack, which unpacks a table into return values.
  ///
  /// In en, this message translates to:
  /// **'Unpack a table into multiple return values'**
  String get codePromptTableUnpack;

  /// Completion hint for params, the script parameters such as content, type and source.
  ///
  /// In en, this message translates to:
  /// **'Script parameters, including content, type, source, and other information'**
  String get codePromptScriptParams;

  /// Completion snippet inserting an if condition block.
  ///
  /// In en, this message translates to:
  /// **'If condition snippet'**
  String get codePromptIfSnippet;

  /// Completion snippet inserting an else branch.
  ///
  /// In en, this message translates to:
  /// **'Else snippet'**
  String get codePromptElseSnippet;

  /// Completion snippet inserting an elseif branch.
  ///
  /// In en, this message translates to:
  /// **'Else-if snippet'**
  String get codePromptElseIfSnippet;

  /// Completion snippet inserting a while loop.
  ///
  /// In en, this message translates to:
  /// **'While loop snippet'**
  String get codePromptWhileSnippet;

  /// Completion snippet inserting a repeat-until loop.
  ///
  /// In en, this message translates to:
  /// **'Repeat-until loop snippet'**
  String get codePromptRepeatSnippet;

  /// Completion snippet inserting a numeric for loop.
  ///
  /// In en, this message translates to:
  /// **'For numeric loop snippet'**
  String get codePromptForSnippet;

  /// Completion snippet inserting a for loop with step.
  ///
  /// In en, this message translates to:
  /// **'For loop with step snippet'**
  String get codePromptForStepSnippet;

  /// Completion snippet inserting an ipairs array iteration loop.
  ///
  /// In en, this message translates to:
  /// **'Ipairs iteration snippet'**
  String get codePromptIPairsSnippet;

  /// Completion snippet inserting a pairs table iteration loop.
  ///
  /// In en, this message translates to:
  /// **'Pairs table iteration snippet'**
  String get codePromptPairsSnippet;

  /// Completion snippet inserting a global function definition.
  ///
  /// In en, this message translates to:
  /// **'Function definition snippet'**
  String get codePromptFunctionSnippet;

  /// Completion snippet inserting a local function definition.
  ///
  /// In en, this message translates to:
  /// **'Local function definition snippet'**
  String get codePromptLocalFunctionSnippet;

  /// Completion hint for the android table exposing Android platform APIs.
  ///
  /// In en, this message translates to:
  /// **'Android platform'**
  String get codePromptPlatformAndroid;

  /// Completion hint for the notify function, which sends a notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get codePromptNotify;

  /// Completion hint for android.toast, which shows a Toast on Android.
  ///
  /// In en, this message translates to:
  /// **'Android toast message'**
  String get codePromptAndroidToast;

  /// Completion hint for android.sendHistoryChangedBroadcast, which broadcasts history changes on Android.
  ///
  /// In en, this message translates to:
  /// **'Android send history changed broadcast'**
  String get codePromptAndroidSendHistoryChangedBroadcast;

  /// Completion hint for the Platform table, used to check the current platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get codePromptPlatform;

  /// Completion hint for Platform.isAndroid, checking if the platform is Android.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Android'**
  String get codePromptPlatformIsAndroid;

  /// Completion hint for Platform.isIOS, checking if the platform is iOS.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is iOS'**
  String get codePromptPlatformIsIOS;

  /// Completion hint for Platform.isWindows, checking if the platform is Windows.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Windows'**
  String get codePromptPlatformIsWindows;

  /// Completion hint for Platform.isMacOS, checking if the platform is macOS.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is macOS'**
  String get codePromptPlatformIsMacOS;

  /// Completion hint for Platform.isLinux, checking if the platform is Linux.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Linux'**
  String get codePromptPlatformIsLinux;

  /// Autocomplete hint for the global app object in the rule script editor.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get codePromptApp;

  /// Completion hint for app.versionName, the app version name.
  ///
  /// In en, this message translates to:
  /// **'App version name'**
  String get codePromptAppVersionName;

  /// Completion hint for app.versionNumber, the app version number.
  ///
  /// In en, this message translates to:
  /// **'App version number'**
  String get codePromptAppVersionNumber;

  /// Completion hint for the self table holding current device information.
  ///
  /// In en, this message translates to:
  /// **'Current device'**
  String get codePromptDeviceSelf;

  /// Completion hint for self.devName, the current device name.
  ///
  /// In en, this message translates to:
  /// **'Current device name'**
  String get codePromptDeviceSelfName;

  /// Completion hint for self.devId, the current device ID.
  ///
  /// In en, this message translates to:
  /// **'Current device ID'**
  String get codePromptDeviceSelfId;

  /// Completion hint for the crypto table providing hash functions.
  ///
  /// In en, this message translates to:
  /// **'Cryptography'**
  String get codePromptCrypto;

  /// Completion hint for crypto.calcMD5, which computes an MD5 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute MD5 hash'**
  String get codePromptCryptoMD5;

  /// Completion hint for crypto.calcSHA256, which computes a SHA-256 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute SHA-256 hash'**
  String get codePromptCryptoSHA256;

  /// Completion hint for crypto.calcSHA1, which computes a SHA-1 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute SHA-1 hash'**
  String get codePromptCryptoSHA1;

  /// Completion hint for the base64 table providing Base64 encoding and decoding.
  ///
  /// In en, this message translates to:
  /// **'Base64'**
  String get codePromptBase64;

  /// Completion hint for base64.encode, which encodes content to Base64.
  ///
  /// In en, this message translates to:
  /// **'Encode Base64'**
  String get codePromptBase64Encode;

  /// Completion hint for base64.decode, which decodes Base64 content.
  ///
  /// In en, this message translates to:
  /// **'Decode Base64'**
  String get codePromptBase64Decode;

  /// Completion hint for the regex table providing regular expression matching.
  ///
  /// In en, this message translates to:
  /// **'Regular expression'**
  String get codePromptRegex;

  /// Completion hint for regex.match, returning all full matches as a list.
  ///
  /// In en, this message translates to:
  /// **'Match all full matches and return as a list'**
  String get codePromptRegexMatch;

  /// Completion hint for regex.matchGroups, returning all capture groups as a nested list.
  ///
  /// In en, this message translates to:
  /// **'Match all capture groups and return as a nested list'**
  String get codePromptRegexMatchGroups;

  /// Completion hint for the http table providing HTTP request helpers.
  ///
  /// In en, this message translates to:
  /// **'HTTP request Module'**
  String get codePromptHttp;

  /// Completion hint for the task table providing async task helpers.
  ///
  /// In en, this message translates to:
  /// **'Async task Module'**
  String get codePromptTask;

  /// Completion hint for async, wrapping a function so await can be used inside.
  ///
  /// In en, this message translates to:
  /// **'Wraps a function as async, allowing await inside'**
  String get codePromptAsync;

  /// Completion hint for await, waiting for an async task and returning its result.
  ///
  /// In en, this message translates to:
  /// **'Waits for an awaiter to complete and returns its result; can only be used inside an async function'**
  String get codePromptAwait;

  /// Completion hint for http.getAsync, sending an asynchronous GET request.
  ///
  /// In en, this message translates to:
  /// **'GET request method (async)'**
  String get codePromptHttpGet;

  /// Completion hint for http.postAsync, sending an asynchronous POST request.
  ///
  /// In en, this message translates to:
  /// **'POST request method (async)'**
  String get codePromptHttpPost;

  /// Completion hint for http.putAsync, sending an asynchronous PUT request.
  ///
  /// In en, this message translates to:
  /// **'PUT request method (async)'**
  String get codePromptPut;

  /// Completion hint for http.deleteAsync, sending an asynchronous DELETE request.
  ///
  /// In en, this message translates to:
  /// **'DELETE request method (async)'**
  String get codePromptDelete;

  /// Completion hint for task.create, which creates an async task.
  ///
  /// In en, this message translates to:
  /// **'Creates a task (awaiter)'**
  String get codePromptTaskCreate;

  /// Confirmation text shown when leaving the rules page with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'There are unsaved changes. Continue anyway?'**
  String get rulesPageUnsavedChangesConfirm;

  /// Validation message shown when a regex rule's match pattern is empty.
  ///
  /// In en, this message translates to:
  /// **'Rule content cannot be empty'**
  String get ruleItemContentRequired;

  /// Validation message shown when extraction is enabled but the extraction rule is empty.
  ///
  /// In en, this message translates to:
  /// **'Extraction rule cannot be empty'**
  String get ruleItemExtractRuleRequired;

  /// Validation message shown when no target platform is selected for a rule.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one platform'**
  String get ruleItemPlatformRequired;

  /// Validation message shown when a script-type rule has empty script content.
  ///
  /// In en, this message translates to:
  /// **'Script content cannot be empty'**
  String get ruleItemScriptContentRequired;

  /// Validation message shown when a rule has an unsupported type.
  ///
  /// In en, this message translates to:
  /// **'Unsupported operation'**
  String get ruleItemUnsupportedOperation;

  /// Rule trigger option meaning the rule runs after text is copied.
  ///
  /// In en, this message translates to:
  /// **'After copy'**
  String get ruleTriggerOnCopyText;

  /// Rule trigger option meaning the rule runs on a new notification.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get ruleTriggerOnNotificationText;

  /// Rule trigger option meaning the rule runs on a new SMS.
  ///
  /// In en, this message translates to:
  /// **'New SMS'**
  String get ruleTriggerOnSmsText;

  /// Placeholder for the regex input on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter a regular expression'**
  String get ruleDetailRegexHint;

  /// Label for the rule name field on the rule detail page and in the script test view.
  ///
  /// In en, this message translates to:
  /// **'Rule name: '**
  String get ruleDetailNameLabel;

  /// Placeholder for the rule name input on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter rule name'**
  String get ruleDetailNameHint;

  /// Section title for the platform selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get ruleDetailPlatformLabel;

  /// Section title for the trigger selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get ruleDetailTriggerLabel;

  /// Section title above the rule type tabs on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get ruleDetailRuleLabel;

  /// Regex option in the rule type segment on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Regex'**
  String get ruleDetailRegexTab;

  /// Script option in the rule type segment on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Script'**
  String get ruleDetailScriptTab;

  /// Tooltip for the auto-wrap button of the rule editor.
  ///
  /// In en, this message translates to:
  /// **'Auto wrap'**
  String get ruleDetailAutoWrapTooltip;

  /// Tooltip for the button that opens the rule editor in full screen.
  ///
  /// In en, this message translates to:
  /// **'Enter full-screen editor'**
  String get ruleDetailFullScreenTooltip;

  /// Rule mode option “Default” for standard content matching.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get ruleDetailModeDefault;

  /// Rule mode option “Blacklist”; matched content skips later actions.
  ///
  /// In en, this message translates to:
  /// **'Blacklist'**
  String get ruleDetailModeBlacklist;

  /// Rule mode option “Whitelist”; actions apply only to matched content.
  ///
  /// In en, this message translates to:
  /// **'Whitelist'**
  String get ruleDetailModeWhitelist;

  /// Title “Match rule” above the regex inputs on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Match rule:'**
  String get ruleDetailRegexLabel;

  /// Tip below the regex editor noting case-insensitive matching and first-match extraction only.
  ///
  /// In en, this message translates to:
  /// **'Regex is case-insensitive by default; the extraction rule only extracts the first match.'**
  String get ruleDetailRegexTip;

  /// Title of the extraction rule input area, paired with an enable switch.
  ///
  /// In en, this message translates to:
  /// **'Extract rule:'**
  String get ruleDetailExtractContent;

  /// Section title for the rule mode selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule mode'**
  String get ruleDetailModeLabel;

  /// Section title for the action settings on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get ruleDetailActionLabel;

  /// Title of the dialog for adding an action tag on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get ruleDetailAddTagDialogTitle;

  /// Action checkbox label meaning later rules are skipped once this rule matches.
  ///
  /// In en, this message translates to:
  /// **'Stop following rules'**
  String get ruleDetailFinalRule;

  /// Tooltip for the run-test button on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Run test'**
  String get ruleDetailRunTestTooltip;

  /// Page title of the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule details'**
  String get ruleDetailPageTitle;

  /// Validation error for a script module whose code contains syntax errors.
  ///
  /// In en, this message translates to:
  /// **'Contains syntax errors. Please fix them'**
  String get ruleModulesDetailSyntaxError;

  /// Validation error shown when a script module has no display name.
  ///
  /// In en, this message translates to:
  /// **'Display name cannot be empty'**
  String get scriptModulesDetailDisplayNameRequired;

  /// Validation error shown when a script module has no module name.
  ///
  /// In en, this message translates to:
  /// **'Module name cannot be empty'**
  String get scriptModulesDetailModuleNameRequired;

  /// Validation error shown when a script module name duplicates an existing module.
  ///
  /// In en, this message translates to:
  /// **'Module name must be unique'**
  String get scriptModulesDetailModuleNameDuplicated;

  /// Validation error shown when a script module has no content.
  ///
  /// In en, this message translates to:
  /// **'Content cannot be empty'**
  String get scriptModuleDetailContentRequired;

  /// Label above the display name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Display name: '**
  String get scriptModuleDetailDisplayNameLabel;

  /// Placeholder for the display name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter display name'**
  String get scriptModuleDetailDisplayNameHint;

  /// Label for the module name input, also used as the prefix of the invalid-name error.
  ///
  /// In en, this message translates to:
  /// **'Module name'**
  String get scriptModuleDetailModuleNameLabel;

  /// Tooltip on the module name input of a new module, noting it becomes immutable after saving.
  ///
  /// In en, this message translates to:
  /// **'Module name cannot be changed after saving'**
  String get scriptModuleDetailModuleNameImmutableTooltip;

  /// Placeholder for the module name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Module name'**
  String get scriptModuleDetailModuleNameHint;

  /// Error text stating that a script module name has an invalid format.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, and underscores are allowed, and it cannot start with a number'**
  String get scriptModuleDetailNameInvalid;

  /// Page title of the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Module details'**
  String get scriptModuleDetailPageTitle;

  /// Confirmation text before deleting a script module, warning that dependent scripts will stop working.
  ///
  /// In en, this message translates to:
  /// **'Delete it? If other scripts use it, they will stop working.'**
  String get ruleListDeleteModuleConfirm;

  /// Tooltip on the exit-selection-mode button in the rule list, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Exit selection mode'**
  String get ruleListExitSelectionModeTooltip;

  /// Tooltip on a rule card drag handle explaining why reordering is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Save data or clear the search input before reordering'**
  String get ruleCardDragDisabledTooltip;

  /// Tooltip on the rule card drag handle for reordering rules.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get ruleCardDragTooltip;

  /// Tooltip for toggling the run panel in the script editor.
  ///
  /// In en, this message translates to:
  /// **'Run panel'**
  String get scriptEditTestViewPanelTooltip;

  /// Tooltip for the run button in the script editor.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get scriptEditTestViewRunTooltip;

  /// Tooltip for leaving full-screen script editing.
  ///
  /// In en, this message translates to:
  /// **'Exit full-screen editor'**
  String get scriptEditTestViewExitFullScreenTooltip;

  /// Params tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Params'**
  String get scriptTestPanelParamsTab;

  /// Compile info tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Compile info'**
  String get scriptTestPanelCompileInfoTab;

  /// Output tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get scriptTestPanelOutputTab;

  /// Run result tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Run result'**
  String get scriptTestPanelRunResultTab;

  /// Tooltip for the collapse button of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get scriptTestPanelCollapseTooltip;

  /// Compile message indicating that no code was found to compile.
  ///
  /// In en, this message translates to:
  /// **'Code not found'**
  String get ruleCompileCodeNotFound;

  /// Compile message indicating that the code is empty.
  ///
  /// In en, this message translates to:
  /// **'Code is empty'**
  String get ruleCompileCodeEmpty;

  /// Message shown after a script compiles successfully.
  ///
  /// In en, this message translates to:
  /// **'Compile succeeded.'**
  String get ruleCompileSuccess;

  /// Compile failure message in the rule script module editor; {message} is the failure reason.
  ///
  /// In en, this message translates to:
  /// **'Compile failed:\n{message}'**
  String ruleCompileFailedPrefix(String message);

  /// Compile error stating that a script module must return a table.
  ///
  /// In en, this message translates to:
  /// **'The Module return value must be a table.'**
  String get scriptModuleCompileReturnTableRequired;

  /// Generic success status used for rule test results and paste results.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// Label for the error field in rule test results, followed by the error message.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// Label for the extracted content field in rule test results.
  ///
  /// In en, this message translates to:
  /// **'Extracted'**
  String get extracted;

  /// Generic “tags” label used for the quick bar tag group and rule result tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// Label for the flags field in rule test results, listing final and dropped markers.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get flags;

  /// Marker in rule test results showing the final-rule flag.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get finalRule;

  /// Marker in rule test results showing that the content was dropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get dropped;

  /// Rule action option and result marker meaning sync is blocked when matched.
  ///
  /// In en, this message translates to:
  /// **'Prevent Sync'**
  String get syncDisabled;

  /// Name of the rules entity, used as the rules tab title and backup type label.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// Name of the script modules entity, used as a backup type label.
  ///
  /// In en, this message translates to:
  /// **'Script Modules'**
  String get scriptModules;

  /// Title of the script modules tab on the rules page.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get modules;

  /// Generic fallback shown when a value or status cannot be recognized.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// Tooltip on the rule card trigger badge indicating a copy trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: Copy'**
  String get triggerOnCopy;

  /// Tooltip on the rule card trigger badge indicating a notification trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: Notification'**
  String get triggerOnNotification;

  /// Tooltip on the rule card trigger badge indicating an SMS trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: SMS'**
  String get triggerOnSms;

  /// Body of the info dialog beside the modules tab, explaining module purpose and table return requirement.
  ///
  /// In en, this message translates to:
  /// **'You can import pure Lua libraries, or encapsulate some frequently used methods for scripts to call. The return value must be a table.\nThe sandbox environment is the same as in the script.'**
  String get modulesTip;

  /// Title of the auto text recognition on captured images switch in clipboard settings.
  ///
  /// In en, this message translates to:
  /// **'Auto OCR on images'**
  String get autoOcrImageTitle;

  /// Description of the auto text recognition on captured images switch in clipboard settings.
  ///
  /// In en, this message translates to:
  /// **'Recognize text in captured images automatically; results are searchable and require the OCR model.'**
  String get autoOcrImageDesc;

  /// Image history context menu and preview page action that starts text recognition.
  ///
  /// In en, this message translates to:
  /// **'Recognize text'**
  String get ocrRecognize;

  /// Image history context menu action shown when a recognition result already exists.
  ///
  /// In en, this message translates to:
  /// **'Recognize text again'**
  String get ocrRecognizeAgain;

  /// Tooltip of the in-progress indicator while an image is being recognized.
  ///
  /// In en, this message translates to:
  /// **'Recognizing text'**
  String get ocrRecognizing;

  /// Prompt shown when the OCR model is missing; {settings} is the settings entry label and {section} the model resources section name.
  ///
  /// In en, this message translates to:
  /// **'OCR model files not found. Install them in \"{settings} → {section}\". For a higher-accuracy model, import it manually in \"{settings} → {section}\".'**
  String ocrModelMissing(String settings, String section);

  /// Title of the max content length setting in clipboard settings.
  ///
  /// In en, this message translates to:
  /// **'Max content length'**
  String get recordMaxLength;

  /// Hint under the record length setting warning that oversized content may break search.
  ///
  /// In en, this message translates to:
  /// **'Can save 2 MB+ content, but search may fail.'**
  String get recordMaxLengthTips;

  /// Label of the input field in the record length limit dialog.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// Validation message for the record length field requiring zero or a larger value.
  ///
  /// In en, this message translates to:
  /// **'Must >= 0'**
  String get mustBeNonNegative;

  /// Settings section title for the general group.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsSectionGeneral;

  /// Title of the appearance and preferences section in the settings section list.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Preferences'**
  String get settingsSectionAppearancePreference;

  /// Subtitle under the appearance and preferences settings section.
  ///
  /// In en, this message translates to:
  /// **'Theme, language & window behavior'**
  String get settingsSectionAppearancePreferenceSubtitle;

  /// Title of the sync and connection settings section.
  ///
  /// In en, this message translates to:
  /// **'Sync & Connection'**
  String get settingsSectionSync;

  /// Name of the appearance group on the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearancePreferenceSettingsAppearanceGroupName;

  /// Name of the startup group on the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get appearancePreferenceSettingsStartupGroupName;

  /// Name of the popup group on the Appearance & Preferences settings page.
  ///
  /// In en, this message translates to:
  /// **'Popups'**
  String get appearancePreferenceSettingsPopupGroupName;

  /// Name of the connection group on the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get syncSettingsConnectionGroupName;

  /// Name of the file storage group on the Sync & Connection settings page.
  ///
  /// In en, this message translates to:
  /// **'File Storage'**
  String get syncSettingsStoreGroupName;

  /// Empty state shown when no settings match the search query.
  ///
  /// In en, this message translates to:
  /// **'No matching settings'**
  String get settingsSearchNoMatch;

  /// Subtitle under the alerts and reminders settings section.
  ///
  /// In en, this message translates to:
  /// **'Alerts & reminders'**
  String get settingsSectionNotificationSubtitle;

  /// Subtitle under the clipboard capture and history settings section.
  ///
  /// In en, this message translates to:
  /// **'Capture & history'**
  String get settingsSectionClipboardSubtitle;

  /// Subtitle under the app permissions settings section, covering floating window and notification access.
  ///
  /// In en, this message translates to:
  /// **'App permissions'**
  String get settingsSectionPermissionSubtitle;

  /// Subtitle under the floating window and keep-alive settings section.
  ///
  /// In en, this message translates to:
  /// **'Floating window and keep-alive'**
  String get settingsSectionFloatWindowSubtitle;

  /// Subtitle under the devices and connections settings section.
  ///
  /// In en, this message translates to:
  /// **'Devices & connections'**
  String get settingsSectionDiscoverySubtitle;

  /// Subtitle under the forwarding and storage settings section.
  ///
  /// In en, this message translates to:
  /// **'Relay & storage'**
  String get settingsSectionForwardSubtitle;

  /// Subtitle under the authentication and encryption settings section.
  ///
  /// In en, this message translates to:
  /// **'Auth & encryption'**
  String get settingsSectionSecuritySubtitle;

  /// Subtitle under the popup and window shortcut settings section.
  ///
  /// In en, this message translates to:
  /// **'Popup & window shortcuts'**
  String get settingsSectionHotKeySubtitle;

  /// Subtitle of the Sync & Connection settings section.
  ///
  /// In en, this message translates to:
  /// **'Connection, sync & saving'**
  String get settingsSectionSyncSubtitle;

  /// Subtitle under the history and record cleanup settings section.
  ///
  /// In en, this message translates to:
  /// **'Clean history and records'**
  String get settingsSectionDataCleanupSubtitle;

  /// Subtitle under the rules and scripts settings section.
  ///
  /// In en, this message translates to:
  /// **'Rules & scripts'**
  String get settingsSectionRulesSubtitle;

  /// Subtitle under the import and export settings section.
  ///
  /// In en, this message translates to:
  /// **'Import & export'**
  String get settingsSectionBackupSubtitle;

  /// Subtitle under the app info settings section.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get settingsSectionAboutLogSubtitle;

  /// Subtitle under the usage statistics settings section.
  ///
  /// In en, this message translates to:
  /// **'Usage insights'**
  String get settingsSectionStatisticsSubtitle;

  /// Overview summary on the settings page indicating all required permissions are granted on Android and iOS.
  ///
  /// In en, this message translates to:
  /// **'All granted'**
  String get settingsOverviewPermissionNormal;

  /// Permission summary in settings overview; {count} is the number of pending permission items.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String settingsOverviewPermissionIssueCount(String count);

  /// Status text of the promoted forward entry in the settings overview when forwarding is disabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOverviewForwardClosed;

  /// Title of the prompt shown when the notification service version is too low, used for both dialog and system notification.
  ///
  /// In en, this message translates to:
  /// **'Incompatible version'**
  String get storageWsVersionIncompatibleTitle;

  /// Body of the notification service version warning; {version} is current and {minVersion} the minimum required.
  ///
  /// In en, this message translates to:
  /// **'Current notification service version: {version}. Minimum required: {minVersion}. Please upgrade it before using storage sync.'**
  String storageWsVersionIncompatibleDialogContent(
    String version,
    String minVersion,
  );

  /// Paste failure message indicating that no target window can receive the pasted content.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: no target window was found that can receive the paste action.'**
  String get noTargetWindow;

  /// Paste failure message indicating the target process cannot be opened for inspection.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the target process could not be opened for inspection.'**
  String get openTargetProcessFailed;

  /// Paste failure message when the target process integrity level cannot be read; elevation may be needed.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the target process integrity level could not be read. Elevated privileges may be required.'**
  String get inspectTargetFailed;

  /// Paste failure message when the app's own process integrity level cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the current process integrity level could not be read.'**
  String get inspectSelfFailed;

  /// Paste failure message indicating the target window has higher privileges, so elevation may be required.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: elevated privileges may be required.'**
  String get targetIntegrityHigher;

  /// Section header for the date range group in the history filter panel.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// Section header for the sync status group in the history filter panel.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get syncStatus;

  /// Sync status filter option in history showing only synced records.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// Sync status filter option in history showing only unsynced records.
  ///
  /// In en, this message translates to:
  /// **'Unsynced'**
  String get unsynced;

  /// Button chip in the history filter that opens a dialog for the remaining options.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// Button in the history filter dialog that clears the current filter conditions.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// Title of the dialog for selecting source apps.
  ///
  /// In en, this message translates to:
  /// **'Select source'**
  String get pickSource;

  /// Title of the tag picker dialog in the history filter, supporting search and tag creation.
  ///
  /// In en, this message translates to:
  /// **'Select tags'**
  String get pickTags;

  /// Title of the device picker dialog in the history filter for filtering records by device.
  ///
  /// In en, this message translates to:
  /// **'Select devices'**
  String get pickDevices;

  /// Empty state text in selection dialogs such as source and tag pickers when the search finds no matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatch;

  /// Create-row label in picker dialogs; {name} is the new item name.
  ///
  /// In en, this message translates to:
  /// **'Create \"{name}\"'**
  String createNamed(String name);

  /// Short history label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get compactNavHistory;

  /// Short devices label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get compactNavDevices;

  /// Short transfer label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get compactNavTransfer;

  /// Short settings label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get compactNavSettings;

  /// Title of the scripts tab on the rules page and label of the script backup type.
  ///
  /// In en, this message translates to:
  /// **'Scripts'**
  String get scripts;

  /// Label of the custom scripts submenu in the history menu.
  ///
  /// In en, this message translates to:
  /// **'Custom Scripts'**
  String get customScripts;

  /// Menu item that opens the script management page from the history menu.
  ///
  /// In en, this message translates to:
  /// **'Manage Scripts…'**
  String get manageScripts;

  /// Page title of the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Script Details'**
  String get scriptDetailPageTitle;

  /// Label above the script name input on the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get scriptDetailNameLabel;

  /// Placeholder for the script name input on the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter script name'**
  String get scriptDetailNameHint;

  /// Label above the script description input on the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get scriptDetailDescriptionLabel;

  /// Placeholder for the optional script description input on the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Optional description of what the script does'**
  String get scriptDetailDescriptionHint;

  /// Label above the supported history types selector on the script detail page.
  ///
  /// In en, this message translates to:
  /// **'Supported Types'**
  String get scriptDetailSupportedTypesLabel;

  /// Validation error shown when a script has an empty name.
  ///
  /// In en, this message translates to:
  /// **'Script name cannot be empty'**
  String get scriptNameRequired;

  /// Validation error shown when no supported history type is selected for a script.
  ///
  /// In en, this message translates to:
  /// **'Select at least one supported type'**
  String get scriptSupportedTypesRequired;

  /// Validation error shown when a script has empty script content.
  ///
  /// In en, this message translates to:
  /// **'Script content cannot be empty'**
  String get scriptContentRequired;

  /// Tooltip on history types that scripts do not support yet.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get scriptTypeNotSupported;

  /// Default name of a newly created script, with {index} being the next script number.
  ///
  /// In en, this message translates to:
  /// **'Script {index}'**
  String scriptDefaultName(String index);

  /// Error shown when a script returns an empty, non-object, or otherwise invalid result.
  ///
  /// In en, this message translates to:
  /// **'Invalid script result'**
  String get scriptInvalidResult;

  /// Error shown when a script returns a history type different from the original record.
  ///
  /// In en, this message translates to:
  /// **'History type cannot be changed'**
  String get scriptTypeImmutable;

  /// Error shown when a script result does not contain a string content field.
  ///
  /// In en, this message translates to:
  /// **'Script content must be a string'**
  String get scriptContentInvalid;

  /// Error shown when a script result contains a non-boolean persist field.
  ///
  /// In en, this message translates to:
  /// **'Script persist must be a boolean'**
  String get scriptPersistInvalid;

  /// Error shown when a script returns notification content that is not a valid JSON object.
  ///
  /// In en, this message translates to:
  /// **'Notification content must be a valid JSON object'**
  String get scriptNotificationContentInvalid;

  /// Running indicator shown on a history card and menu item while a script is executing, with {name} being the script name.
  ///
  /// In en, this message translates to:
  /// **'Running \"{name}\"…'**
  String scriptRunningIndicator(String name);

  /// Menu hint shown when no enabled script supports the history type, and error when a script no longer supports the type.
  ///
  /// In en, this message translates to:
  /// **'No scripts for this type'**
  String get scriptNoAvailable;

  /// Feedback indicating a script result was saved back to the history record.
  ///
  /// In en, this message translates to:
  /// **'Saved to history'**
  String get scriptSaved;

  /// Feedback indicating a script result was applied temporarily without saving to history.
  ///
  /// In en, this message translates to:
  /// **'Applied temporarily (not saved)'**
  String get scriptAppliedTemp;

  /// Feedback indicating a script result did not change the history content.
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get scriptNoChanges;

  /// Error toast shown when a script fails, with {message} being the error message.
  ///
  /// In en, this message translates to:
  /// **'Script failed: {message}'**
  String scriptExecFailed(String message);

  /// Toast shown when a script finishes successfully.
  ///
  /// In en, this message translates to:
  /// **'Script executed successfully'**
  String get scriptExecSuccess;

  /// Menu item that discards the temporary script result on a history record.
  ///
  /// In en, this message translates to:
  /// **'Revert Temporary Result'**
  String get scriptRevertTemporary;

  /// Badge shown on a history card when its content comes from a temporary script result.
  ///
  /// In en, this message translates to:
  /// **'Temporary'**
  String get scriptTemporaryTag;

  /// Tooltip on the temporary badge explaining the result is not saved to history.
  ///
  /// In en, this message translates to:
  /// **'Not saved to history'**
  String get scriptTemporaryTooltip;

  /// Confirmation dialog text asking whether to delete a script, with {name} being the script name.
  ///
  /// In en, this message translates to:
  /// **'Delete script \"{name}\"?'**
  String scriptListDeleteConfirm(String name);

  /// Option label for a script result that saves back to the history record.
  ///
  /// In en, this message translates to:
  /// **'Save to history'**
  String get scriptPersistTrue;

  /// Option label for a script result that is shown temporarily without saving.
  ///
  /// In en, this message translates to:
  /// **'Temporary only'**
  String get scriptPersistFalse;

  /// Title of the test content input in the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Test content'**
  String get scriptTestContentLabel;

  /// Placeholder for the test content input in the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Enter test content'**
  String get scriptTestContentPlaceholder;

  /// Title of the settings section that manages local model files such as tokenizer dictionaries.
  ///
  /// In en, this message translates to:
  /// **'Model Resources'**
  String get settingsSectionModelResources;

  /// Subtitle of the model resources settings section, shown in the settings overview and navigation.
  ///
  /// In en, this message translates to:
  /// **'Segmentation dictionaries, OCR models'**
  String get settingsSectionModelResourcesSubtitle;

  /// Display name of the Jieba tokenizer resource in the model resources settings page.
  ///
  /// In en, this message translates to:
  /// **'Text Segmentation'**
  String get modelResourceJiebaTitle;

  /// Description of the Jieba tokenizer resource shown when its panel is expanded.
  ///
  /// In en, this message translates to:
  /// **'Jieba dictionary files used for text segmentation'**
  String get modelResourceJiebaDescription;

  /// Status tag text shown when all required model files are present.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get modelResourceInstalled;

  /// Status tag text shown when one or more required model files are missing.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get modelResourceNotInstalled;

  /// Action button that downloads and installs the model resource archive.
  ///
  /// In en, this message translates to:
  /// **'Download & Install'**
  String get modelResourceDownloadInstall;

  /// Action button that lets the user pick local model files to import.
  ///
  /// In en, this message translates to:
  /// **'Import from Local'**
  String get modelResourceImportLocal;

  /// Action button that rechecks whether the model files exist.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get modelResourceRecheck;

  /// Label shown next to a required model file that does not exist.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get modelResourceFileMissing;

  /// Toast shown when the picked local files do not match any required model file name.
  ///
  /// In en, this message translates to:
  /// **'No matching files selected'**
  String get modelResourceImportNoMatch;

  /// Confirmation dialog text before removing installed files of a model resource, with {name} being the resource name.
  ///
  /// In en, this message translates to:
  /// **'Remove all installed files for \"{name}\"?'**
  String modelResourceClearConfirm(String name);

  /// Success toast shown after a model resource is installed.
  ///
  /// In en, this message translates to:
  /// **'Model files installed'**
  String get modelResourceInstallSuccess;

  /// Action button that removes installed model resource files.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get modelResourceClear;

  /// Status tag text shown while the model resource files are being checked.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get modelResourceChecking;

  /// Display name of the local OCR model resource in the model resources settings page.
  ///
  /// In en, this message translates to:
  /// **'Text Recognition (OCR)'**
  String get modelResourcePpocrTitle;

  /// Label of the directory row in a model resource panel, placed before the copy button and path.
  ///
  /// In en, this message translates to:
  /// **'Install path:'**
  String get modelResourceInstallPath;

  /// Description of the OCR model resource shown when its panel is expanded.
  ///
  /// In en, this message translates to:
  /// **'PP-OCRv6 detection and recognition models that read text from images'**
  String get modelResourcePpocrDescription;

  /// Model choice notice in the OCR resource panel, explaining the default tiny model and the memory cost of larger models.
  ///
  /// In en, this message translates to:
  /// **'The tiny model is installed by default and handles everyday screenshot text. For higher accuracy, download a larger model from HuggingFace and replace the files in this directory; larger models use more memory and take noticeably longer per recognition.'**
  String get modelResourcePpocrNotice;

  /// Action button that opens the manual download page of a model resource.
  ///
  /// In en, this message translates to:
  /// **'Manual download'**
  String get modelResourceManualDownload;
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
