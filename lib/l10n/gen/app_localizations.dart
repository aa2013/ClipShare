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

  /// 字数单位，拼接在数字后表示字或词 / Word-count unit appended after a number.
  ///
  /// In en, this message translates to:
  /// **'words'**
  String get unitWord;

  /// 通用对话框的取消按钮文案 / Cancel button label used across app dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancelText;

  /// 权限申请弹窗中前往系统授权页的按钮 / Button in permission dialogs that opens the system authorization page.
  ///
  /// In en, this message translates to:
  /// **'Grant Access'**
  String get dialogAuthorizationButtonText;

  /// Android 上请求悬浮窗权限的弹窗标题 / Title of the Android floating window permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Request Floating Window Permission'**
  String get floatPermRequestDialogTitle;

  /// 悬浮窗权限弹窗正文，说明 Android 10 起需借悬浮窗后台读取剪贴板 / Body of the floating window permission dialog explaining Android 10+ background clipboard access limits.
  ///
  /// In en, this message translates to:
  /// **'Because Android 10+ blocks background clipboard access, the app reads clipboard changes indirectly through system logs and floating window access.\n\nTap OK to open the floating window permission page.'**
  String get floatPermRequestDialogContent;

  /// 必要权限缺失时权限提示弹窗的标题 / Title of the dialog shown when a required permission is missing.
  ///
  /// In en, this message translates to:
  /// **'Required Permission Missing'**
  String get requiredPermDialogTitle;

  /// 必要权限缺失弹窗正文，提醒未授予悬浮窗将无法后台读取剪贴板 / Content of the missing-permission dialog warning that background clipboard access needs floating window access.
  ///
  /// In en, this message translates to:
  /// **'Grant floating window access, or the clipboard cannot be read in the background.'**
  String get floatPermMissingDialogContent;

  /// Shizuku 权限请求弹窗的标题 / Title of the Shizuku permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Permission Request'**
  String get shizukuPermRequestDialogTitle;

  /// Shizuku 权限弹窗正文，说明高版本 Android 需借助其后台读取剪贴板 / Body of the Shizuku permission dialog explaining why Shizuku is needed for background clipboard reads.
  ///
  /// In en, this message translates to:
  /// **'Due to restrictions on Android 10 and above, Shizuku is required to read the clipboard in the background. Otherwise, the app can only passively receive clipboard data and cannot automatically sync.'**
  String get shizukuPermRequestDialogContent;

  /// Shizuku 权限弹窗的取消选项，选择后不再提示 / Cancel option in the Shizuku permission dialog that suppresses future prompts.
  ///
  /// In en, this message translates to:
  /// **'Don\'\'t Show Again'**
  String get shizukuDontShowAgain;

  /// 确认不再提示对话框的提示文案 / Text of the confirmation dialog asking to confirm hiding the Shizuku prompt.
  ///
  /// In en, this message translates to:
  /// **'Confirm Don\'\'t Show Again?'**
  String get shizukuDontShowAgainConfirm;

  /// 通知权限请求弹窗的标题 / Title of the notification permission request dialog.
  ///
  /// In en, this message translates to:
  /// **'Request Notification Permission'**
  String get notificationPermRequestDialogTitle;

  /// 通知权限请求弹窗正文，说明用于发送系统通知 / Body of the notification permission dialog explaining that it is used for system notifications.
  ///
  /// In en, this message translates to:
  /// **'Used to send system notifications.'**
  String get notificationPermRequestDialogContent;

  /// 引导步骤与权限弹窗中电池优化项的标题 / Title of the battery optimization item in the guide and permission dialog.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get batteryOptimization;

  /// 电池优化权限弹窗正文，建议关闭优化并手动设置自启动 / Body of the battery optimization dialog advising disabling optimization and enabling auto-start manually.
  ///
  /// In en, this message translates to:
  /// **'Turn off battery optimization to improve background keep-alive.\nIf tapping [Grant Access] does not respond, open the setting manually in your phone settings.'**
  String get batteryOptimizationPermRequestDialogContent;

  /// 引导步骤与工作模式选择页的标题 / Title of the working mode selection page and its guide step.
  ///
  /// In en, this message translates to:
  /// **'Select Work Mode'**
  String get selectWorkMode;

  /// 权限引导最后完成步骤的标题 / Title of the final completed step in the permission guide.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// 引导流程结束页的说明，表示全部设置已完成 / Description on the final guide page indicating setup is complete.
  ///
  /// In en, this message translates to:
  /// **'Setup complete.'**
  String get completedGuideDesc;

  /// 引导流程中悬浮窗权限步骤的标题 / Title of the floating window permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Floating Window Permission'**
  String get floatPermGuideTitle;

  /// 引导流程悬浮窗步骤说明，{appName} 为应用名称 / Description of the floating window step in the guide; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'On newer Android versions, {appName} needs floating window access to read the clipboard in the background. After enabling it, you can open clipboard history from the screen edge and drag to select items.'**
  String floatPermGuideDesc(String appName);

  /// 引导流程中通知权限步骤的标题 / Title of the notification permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Notification Permission'**
  String get notificationPermGuideTitle;

  /// 引导流程通知权限步骤说明，开启通知以启动前台服务 / Description of the notification step in the guide, enabling notifications to start the foreground service.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications to start the foreground service.'**
  String get notificationPermGuideDesc;

  /// 引导流程中存储权限步骤的标题 / Title of the storage permission step in the setup guide.
  ///
  /// In en, this message translates to:
  /// **'Storage Permission'**
  String get storagePermGuideTitle;

  /// 引导流程存储权限步骤说明，同步图片和文件需要该权限 / Description of the storage step in the guide, required for syncing images and files.
  ///
  /// In en, this message translates to:
  /// **'Storage permission is required to sync images and files, otherwise files cannot be saved.'**
  String get storagePermGuideDesc;

  /// 引导流程电池优化步骤说明，建议关闭优化并加锁、允许自启 / Guide step text for battery optimization, advising disabling optimization, task locking and auto-start.
  ///
  /// In en, this message translates to:
  /// **'To improve background keep-alive, exclude the app from battery optimization.\nAlso lock it in recent tasks and allow auto-start in your phone manager.\nIf tapping [Grant Access] does not respond, open the setting manually in your phone settings.'**
  String get batteryOptimizationPermGuideDesc;

  /// 关于页中打开使用说明的入口名称 / Label of the guide entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get aboutPageInstructionsItemName;

  /// 关于页中加入 QQ 群的入口名称 / Label of the join QQ group entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'Join QQ Group'**
  String get aboutPageJoinQQGroupItemName;

  /// 关于页中打开官网的入口名称 / Label of the official website entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'Official Website'**
  String get aboutPageWebsiteItemName;

  /// 关于页中打开更新日志的入口名称 / Label of the changelog entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get aboutPageLogsItemName;

  /// 关于页中展示软件版本的条目名称 / Label of the app version entry on the About page.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get aboutPageVersionItemName;

  /// 解锁验证页与系统生物识别弹窗的标题 / Title of the verification sheet and the system biometric prompt.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get authenticationPageTitle;

  /// 超时或亮屏后重新验证时系统生物识别弹窗的提示文案 / Reason shown in the biometric prompt when re-verifying after a timeout or screen wake.
  ///
  /// In en, this message translates to:
  /// **'Timeout Verification'**
  String get authenticationPageBackendTimeoutVerificationTitle;

  /// 验证页底部面板中切换到密码验证的按钮 / Button in the verification sheet to switch to password verification.
  ///
  /// In en, this message translates to:
  /// **'Use Password'**
  String get authenticationPageUsePassword;

  /// 验证页中开始系统生物识别验证的按钮 / Button on the verification page that starts biometric authentication.
  ///
  /// In en, this message translates to:
  /// **'Start Verification'**
  String get authenticationPageStartVerification;

  /// Android 生物识别弹窗中的标题，表示需要验证 / Title in the Android biometric prompt indicating authentication is required.
  ///
  /// In en, this message translates to:
  /// **'Authentication Required'**
  String get authenticationPageRequireAuthentication;

  /// 设备卡片右键菜单与详情抽屉中的重命名操作 / Rename action in the device card context menu and detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// 设备已连接时右键菜单与详情抽屉中的断开连接操作 / Disconnect action in the device context menu and detail drawer when connected.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get devicePageDisconnect;

  /// 设备未连接时右键菜单与详情抽屉中的重新连接操作 / Reconnect action in the device context menu and detail drawer when disconnected.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get devicePageReconnect;

  /// 设备卡片与详情抽屉连接徽标显示的重新连接状态 / Reconnecting status shown by the connection badge on device cards and the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get devicePageReconnecting;

  /// 设备页手动重连成功提示，{devName} 为设备名称 / Device page toast after a successful manual reconnect; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Reconnected to {devName}'**
  String deviceReconnectSuccess(String devName);

  /// 设备重连失败提示，{devName} 为设备名称 / Toast shown when reconnecting to a device fails; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Failed to reconnect to {devName}'**
  String deviceReconnectFailed(String devName);

  /// 取消配对确认弹窗的正文 / Body of the confirmation dialog asking whether to unpair the device.
  ///
  /// In en, this message translates to:
  /// **'Do you want to unpair?'**
  String get devicePageUnpairedDialogContent;

  /// 设备右键菜单与详情抽屉中的取消配对操作 / Unpair action in the device context menu and detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get devicePageUnpairedButtonText;

  /// 输入配对码弹窗的标题 / Title of the dialog for entering the pairing code.
  ///
  /// In en, this message translates to:
  /// **'Enter Pairing Code'**
  String get devicePagePairingDialogTitle;

  /// 配对超时提示，出现在配对弹窗内与错误提示中 / Pairing timeout message shown in the pairing dialog and as an error toast.
  ///
  /// In en, this message translates to:
  /// **'Pairing timed out!'**
  String get devicePagePairingTimeoutText;

  /// 配对码错误时的错误提示 / Error toast shown when the entered pairing code is wrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong pairing code!'**
  String get devicePagePairingErrorText;

  /// 配对码弹窗中提交配对的按钮 / Button in the pairing code dialog that submits the pairing.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get devicePagePairingDialogConfirmText;

  /// 设备页「我的设备」分区标题，列出已配对设备 / Section title on the device page listing paired devices.
  ///
  /// In en, this message translates to:
  /// **'My Devices'**
  String get devicePageMyDevicesTitle;

  /// 设备页发现分区中转状态提示中表示中转连接的标签 / Label in the device page forward status tooltip denoting a forward connection.
  ///
  /// In en, this message translates to:
  /// **'Forward Connection'**
  String get devicePageForwardServerText;

  /// 设备页发现设备分区的标题，附已发现数量 / Section title for discovered devices on the device page, followed by a count.
  ///
  /// In en, this message translates to:
  /// **'Discover Devices'**
  String get devicePageDiscoverDevicesTitle;

  /// 发现设备分区中重新发现按钮的提示 / Tooltip of the rediscover button in the discovery section.
  ///
  /// In en, this message translates to:
  /// **'Rediscover'**
  String get devicePageRediscoverTooltip;

  /// 发现设备分区中手动添加设备按钮的提示 / Tooltip of the add-device-manually button in the discovery section.
  ///
  /// In en, this message translates to:
  /// **'Add Device Manually'**
  String get devicePageManuallyTooltip;

  /// 发现设备过程中停止发现按钮的提示 / Tooltip of the stop-discovery button shown while discovering.
  ///
  /// In en, this message translates to:
  /// **'Stop Discovering'**
  String get devicePageStopDiscoveringTooltip;

  /// 设备详情抽屉面板的标题 / Title of the device details drawer panel.
  ///
  /// In en, this message translates to:
  /// **'Device Details'**
  String get deviceDetailTitle;

  /// 设备名称编辑框失焦后询问是否保存的弹窗正文 / Dialog text asking whether to save the edited device name after the field loses focus.
  ///
  /// In en, this message translates to:
  /// **'Save the new device name?'**
  String get confirmRenameText;

  /// 设备详情抽屉中在线状态字段的标签 / Label for the online status row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get deviceStatusLabel;

  /// 设备详情抽屉中协议字段的标签 / Label for the protocol row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get deviceProtocolLabel;

  /// 设备详情抽屉中当前连接地址字段的标签 / Label for the current connection address row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Current Address'**
  String get deviceCurrentAddressLabel;

  /// 设备详情抽屉中内网地址字段的标签 / Label for the LAN address row in the device detail drawer.
  ///
  /// In en, this message translates to:
  /// **'LAN Address'**
  String get deviceInternalAddressLabel;

  /// 短信类历史记录自动添加的标签名 / Tag name automatically added to SMS history records.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get sms;

  /// 首页顶栏同步进度标签，后接已同步数与总数 / Home app bar syncing label, followed by synced and total counts.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get homeAppBarSyncingProgressText;

  /// 应用选择与标签编辑等页面搜索框的占位提示 / Search field hint used in page pickers such as app selection and tag editing.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// 返回上一级或关闭子页面的图标按钮提示 / Tooltip for the icon button that goes back or closes a sub-page.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// 调试专用：标题栏切换小屏/宽屏窗口的按钮提示 / Debug-only tooltip for the title bar button that switches between compact and wide window layouts.
  ///
  /// In en, this message translates to:
  /// **'Toggle compact/wide layout'**
  String get debugToggleScreenSize;

  /// 日志记录页面顶部的标题 / Title at the top of the log records page.
  ///
  /// In en, this message translates to:
  /// **'Log Records'**
  String get logPageAppBarTitle;

  /// 筛选项，表示不过滤并包含全部分类 / Filter option meaning no restriction and covering all categories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// Android 历史悬浮窗中文本类型条目的标签 / Type label for text entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// Android 历史悬浮窗中图片类型条目的标签 / Type label for image entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// Android 历史悬浮窗中文件类型条目的标签 / Type label for file entries in the Android history floating window.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// 打开更多筛选条件弹窗的入口与弹窗标题 / Entry and dialog title for additional filter options.
  ///
  /// In en, this message translates to:
  /// **'More Filters'**
  String get moreFilter;

  /// 日期筛选与数据清理中的开始日期占位或标签 / Start date placeholder or label used in date filters and data cleanup.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// 日期筛选与数据清理中的结束日期占位或标签 / End date placeholder or label used in date filters and data cleanup.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// 数据清理与日期范围选择弹窗中的日期筛选分区标题 / Section title for date filtering in data cleanup and the date range picker.
  ///
  /// In en, this message translates to:
  /// **'Filter by Date'**
  String get filterByDate;

  /// 数据清理过滤器中的内容类型筛选分区标题 / Section title for content type filtering in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by Type'**
  String get filterByContentType;

  /// 规则详情与数据清理过滤器中的来源筛选分区标题 / Section title for source filtering in rule details and the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by Source'**
  String get filterBySource;

  /// 数据清理过滤器中保留置顶数据开关的标签 / Label of the keep-pinned-data switch in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Keep Pinned Data'**
  String get saveTopData;

  /// 数据清理过滤器中同时移除本地文件开关的标签 / Label of the remove-local-files switch in the data cleanup filter.
  ///
  /// In en, this message translates to:
  /// **'Remove local files'**
  String get removeLocalFiles;

  /// 数据清理页保存当前过滤器配置的按钮 / Button that saves the current filter preset on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveFilterConfig;

  /// 数据清理页保存自动清理配置的按钮 / Button that saves the auto-clean settings on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveAutoCleanConfig;

  /// 数据清理页手动清理卡片的开始清理按钮 / Action button on the manual cleanup card that starts cleaning with the current filter.
  ///
  /// In en, this message translates to:
  /// **'Start cleanup'**
  String get startClean;

  /// 过滤器未查询到数据时的提示 / Message shown when the current filter matches no data.
  ///
  /// In en, this message translates to:
  /// **'No data matched the filter'**
  String get noDataFromFilter;

  /// 手动清理的确认弹窗正文，{cnt} 为命中条数 / Confirmation before manual cleanup; {cnt} is the number of matched items.
  ///
  /// In en, this message translates to:
  /// **'{cnt} items found. This cannot be undone.\nContinue?'**
  String filterCleaningConfirmation(String cnt);

  /// 清理设备同步记录前的警告弹窗正文 / Warning dialog text shown before clearing device sync records.
  ///
  /// In en, this message translates to:
  /// **'Clearing device sync records will resync data after the next connection.'**
  String get syncRecordsCleaningConfirmation;

  /// 数据清理页清理所选设备同步记录的按钮 / Button on the data cleanup page that clears selected device sync records.
  ///
  /// In en, this message translates to:
  /// **'Clear Selected Sync Records'**
  String get syncRecordsCleanBtn;

  /// 清理设备操作记录前的警告弹窗正文 / Warning dialog text shown before clearing device operation records.
  ///
  /// In en, this message translates to:
  /// **'Clearing device operation records will stop unsynced data from auto-syncing again.'**
  String get optionRecordsCleaningConfirmation;

  /// 数据清理页清理所选设备操作记录的按钮 / Button on the data cleanup page that clears selected device operation records.
  ///
  /// In en, this message translates to:
  /// **'Clear Selected Operation Records'**
  String get optionRecordsCleanBtn;

  /// 自动清理配置中的清理频率分区标题 / Section title for the cleaning frequency in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get autoCleanFrequency;

  /// 自动清理配置中的执行时间分区标题 / Section title for the run time in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Run time'**
  String get execTime;

  /// 自动清理配置中下次清理时间的提示前缀 / Prefix before the next scheduled cleaning time in the auto-clean settings.
  ///
  /// In en, this message translates to:
  /// **'Next cleaning time: '**
  String get nextExecTime;

  /// Cron 表达式非法时的错误提示 / Error message shown when the cron expression is invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Unix cron expression'**
  String get errorCronTips;

  /// 自动清理 Cron 模式下打开未来执行时间浮层的按钮文案 / Button label that opens the upcoming run times in the auto-clean cron mode.
  ///
  /// In en, this message translates to:
  /// **'Next 5'**
  String get upcomingExecTimes;

  /// 未来执行时间浮层的标题 / Title of the popover that lists the upcoming run times.
  ///
  /// In en, this message translates to:
  /// **'Next 5 run times'**
  String get upcomingExecTimesTitle;

  /// 数据清理筛选卡的说明弹窗，提示留空即全选，日期范围不会随配置保存 / Tip dialog on the data cleanup filter card: empty filters mean all options, dates are not saved.
  ///
  /// In en, this message translates to:
  /// **'If a filter is left empty, all options are included.\nThe date range is not saved in filter presets.'**
  String get filterTips;

  /// 数据清理页自动清理配置卡片的标题 / Title of the auto-clean configuration card on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Auto-clean'**
  String get autoCleanConfigTitle;

  /// 自动清理周期选项，表示每天执行一次清理 / Auto-clean schedule option meaning the task runs every day.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// 自动清理周期选项，表示每周执行一次清理 / Auto-clean schedule option meaning the task runs once a week.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// 删除成功提示中的数量单位，表示删除的条数 / Unit appended to the count in the delete success toast, meaning items.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get deleteItemsUnit;

  /// 执行需要目标的操作但未勾选设备时的提示 / Prompt shown when an action requires devices that have not been selected yet.
  ///
  /// In en, this message translates to:
  /// **'Select devices first'**
  String get pleaseSelectDevices;

  /// 保存设置或规则完成后的成功提示 / Success toast shown after settings or rules are saved.
  ///
  /// In en, this message translates to:
  /// **'Saved!'**
  String get saveSuccess;

  /// 数据清理应用过滤器预设前的提示，要求先保存配置 / Prompt asking to save a filter preset before applying it in data cleanup.
  ///
  /// In en, this message translates to:
  /// **'Save a filter preset first'**
  String get pleaseSaveFilterConfig;

  /// 数据清理页「手动清理」分类名，指按过滤器条件清理历史 / Name of the manual cleanup category on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Manual cleanup'**
  String get manualClean;

  /// 数据清理页「设备记录清理」分类名 / Name of the device records category on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Device records'**
  String get deviceRecordsClean;

  /// 设备记录清理行右侧的清理按钮 / Button label on a device records row that starts the cleanup.
  ///
  /// In en, this message translates to:
  /// **'Clean up'**
  String get cleanUp;

  /// 「保留置顶数据」开关下方的说明 / Description under the switch that keeps pinned data.
  ///
  /// In en, this message translates to:
  /// **'Pinned items are excluded from this cleanup'**
  String get saveTopDataDesc;

  /// 「同时移除本地文件」开关下方的说明 / Description under the switch that also removes local files.
  ///
  /// In en, this message translates to:
  /// **'Delete the local files of removed images and files'**
  String get removeLocalFilesDesc;

  /// 保留最近 N 天模式下的说明，{n} 为填写的天数 / Hint in keep-last-N-days mode; {n} is the entered number of days.
  ///
  /// In en, this message translates to:
  /// **'Clean data older than {n} days'**
  String cleanDataBeforeDaysHint(String n);

  /// 「启用自动清理」开关的标题 / Title of the switch that enables auto-clean.
  ///
  /// In en, this message translates to:
  /// **'Enable auto-clean'**
  String get enableAutoClean;

  /// 「启用自动清理」开关下方的说明 / Description under the switch that enables auto-clean.
  ///
  /// In en, this message translates to:
  /// **'Clean local history in batches on a schedule'**
  String get enableAutoCleanDesc;

  /// 自动清理按每周执行时，星期选择行的标签 / Label of the weekday row when auto-clean runs weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get weekday;

  /// 保存规则、脚本模块等配置失败时的错误提示 / Error toast shown when saving rules or script modules fails.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get saveFailed;

  /// 修改剪贴记录来源后的成功提示 / Success toast shown after the clipboard record source is changed.
  ///
  /// In en, this message translates to:
  /// **'Updated!'**
  String get updateSuccess;

  /// 修改剪贴记录来源失败时的警告提示 / Warning toast shown when changing the clipboard record source fails.
  ///
  /// In en, this message translates to:
  /// **'Update failed!'**
  String get updateFailed;

  /// 通用对话框的确认按钮文案 / Confirm button label used in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// 快捷键编辑弹窗底部的清除按钮及其提示，用于清空当前快捷键 / Clear button and tooltip in the hotkey editor dialog, resetting the current hotkey.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// 设置页搜索框的占位提示 / Placeholder hint in the settings search field.
  ///
  /// In en, this message translates to:
  /// **'Search settings...'**
  String get settingsSearchHint;

  /// 数据清理筛选卡中设备筛选分组的标题 / Section title for the device filter group on the data cleanup filter card.
  ///
  /// In en, this message translates to:
  /// **'Filter by Device'**
  String get filterByDevice;

  /// 数据清理筛选卡中标签筛选分组的标题 / Section title for the tag filter group on the data cleanup filter card.
  ///
  /// In en, this message translates to:
  /// **'Filter by Tag'**
  String get filterByTag;

  /// Android 环境状态卡片加载中的占位文字 / Loading text shown while the Android environment status card loads.
  ///
  /// In en, this message translates to:
  /// **'Loading environment status...'**
  String get envStatusLoadingText;

  /// Android 环境状态卡片中 Shizuku 工作模式的名称 / Status title for the Shizuku working mode on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Mode'**
  String get shizukuModeStatusTitle;

  /// Shizuku 模式运行状态的说明，{version} 为 API 版本号 / Shizuku mode status text; {version} is the API version.
  ///
  /// In en, this message translates to:
  /// **'Service is running, API {version}'**
  String shizukuModeRunningDesc(String version);

  /// Android 环境状态卡片中 Root 工作模式的名称 / Status title for the Root working mode on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Root Mode'**
  String get rootModeStatusTitle;

  /// Root 模式已授权且服务运行中的状态说明 / Status text indicating Root mode is authorized and the service is running.
  ///
  /// In en, this message translates to:
  /// **'Authorized. Service is running.'**
  String get rootModeRunningDesc;

  /// 环境状态卡片中的警告，服务未运行导致部分功能不可用 / Warning on the environment card that the service is stopped and some features are unavailable.
  ///
  /// In en, this message translates to:
  /// **'Service is not running. Some features are unavailable.'**
  String get serverNotRunningDesc;

  /// Android 环境状态卡片中表示已忽略权限的状态标题 / Status title showing the permission has been ignored on the Android environment card.
  ///
  /// In en, this message translates to:
  /// **'Permission Ignored'**
  String get envPermissionIgnored;

  /// 权限被忽略时说明部分功能可能不可用 / Text noting that some features may be unavailable while the permission is ignored.
  ///
  /// In en, this message translates to:
  /// **'Some features may be unavailable'**
  String get envPermissionIgnoredDesc;

  /// Android 10 以下设备的环境状态说明，无需特殊权限 / Environment status for devices below Android 10, which need no special permission.
  ///
  /// In en, this message translates to:
  /// **'No Special Permission Required'**
  String get noSpecialPermissionRequired;

  /// Android 环境状态卡片上切换工作模式按钮的提示 / Tooltip for the button that switches the Android working mode.
  ///
  /// In en, this message translates to:
  /// **'Switch Working Mode'**
  String get switchWorkingMode;

  /// 通用设置中的开机启动开关标题 / Title of the run-at-startup switch in general settings.
  ///
  /// In en, this message translates to:
  /// **'Run at Startup'**
  String get commonSettingsRunAtStartup;

  /// 通用设置中的启动时最小化窗口开关标题 / Title of the start-minimized switch in general settings.
  ///
  /// In en, this message translates to:
  /// **'Start Minimized'**
  String get commonSettingsRunMinimize;

  /// 设置分组中的悬浮窗入口名称 / Name of the floating window settings entry in the settings sections.
  ///
  /// In en, this message translates to:
  /// **'Floating Window'**
  String get floatWindow;

  /// 悬浮窗设置中显示历史记录悬浮窗的开关标题 / Switch title in floating window settings that shows the history floating panel.
  ///
  /// In en, this message translates to:
  /// **'Show History Panel'**
  String get commonSettingsShowHistoriesFloatWindow;

  /// 该开关旁的说明，提示双击或向左拖把手打开历史面板 / Hint beside the switch: double-tap or drag the handle left to open the history panel.
  ///
  /// In en, this message translates to:
  /// **'Double-tap or drag the handle left to open the history panel.'**
  String get commonSettingsShowHistoriesFloatWindowTips;

  /// 传给 Android 历史记录悬浮窗的窗口标题 / Window title passed to the Android clipboard history floating panel.
  ///
  /// In en, this message translates to:
  /// **'Clipboard History'**
  String get historyFloatTitle;

  /// 传给 Android 悬浮窗的记录数模板，{count} 为记录条数 / Count template passed to the Android float panel; {count} is the number of records.
  ///
  /// In en, this message translates to:
  /// **'\'{count}\' records'**
  String get historyFloatCountTemplate;

  /// Android 悬浮窗中图片无法加载时显示的占位文字 / Placeholder text in the Android float panel when a history image is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get historyFloatImageUnavailable;

  /// 悬浮窗把手宽度滑块的标签，{width} 为宽度值 / Slider label for the floating window handle width; {width} is the width value.
  ///
  /// In en, this message translates to:
  /// **'Handle Width: {width}'**
  String commonSettingsHistoriesFloatWindowHandleWidthValue(String width);

  /// 悬浮窗设置中把手颜色选项的标题 / Title of the handle color option in floating window settings.
  ///
  /// In en, this message translates to:
  /// **'Handle Color'**
  String get commonSettingsHistoriesFloatWindowHandleColor;

  /// 把手颜色选项下方的说明，颜色修改会实时同步到悬浮窗 / Description under the handle color option noting that color changes sync to the floating window in real time.
  ///
  /// In en, this message translates to:
  /// **'Pick a floating window color. Changes sync in real time.'**
  String get commonSettingsHistoriesFloatWindowHandleColorTips;

  /// 悬浮窗把手设置中的开关标题，让所选颜色的透明度作用于整个把手 / Switch title in handle settings applying the selected color alpha to the whole handle.
  ///
  /// In en, this message translates to:
  /// **'Apply alpha to whole handle'**
  String get commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandle;

  /// 悬浮窗把手透明度开关的说明，开启后边框、竖条和内部装饰层一起跟随颜色透明度 / Description for the handle alpha switch: border, grip and inner overlay follow the color alpha together.
  ///
  /// In en, this message translates to:
  /// **'When enabled, the handle border, grip, and inner overlay follow the selected color alpha together.'**
  String get commonSettingsHistoriesFloatWindowHandleAlphaToWholeHandleTips;

  /// 悬浮窗设置中增强后台保活开关的标题 / Title of the background keep-alive enhancement switch in floating window settings.
  ///
  /// In en, this message translates to:
  /// **'Boost Background Keep-alive'**
  String get commonSettingsEnhanceBackgroundKeepAliveTitle;

  /// 后台保活增强开关的说明，显示 1 像素悬浮窗以增强部分机型的后台保活 / Description for the background keep-alive switch, showing a 1 px floating window on some devices.
  ///
  /// In en, this message translates to:
  /// **'Show a 1 px floating window to improve background keep-alive on some devices.'**
  String get commonSettingsEnhanceBackgroundKeepAliveDesc;

  /// 悬浮窗设置中锁定悬浮窗位置的开关标题 / Switch title in floating window settings that locks the floating panel position.
  ///
  /// In en, this message translates to:
  /// **'Lock Floating Window Position'**
  String get commonSettingsLockHistoriesFloatWindowPosition;

  /// 偏好设置中记住上次窗口大小开关的标题 / Title of the remember-last-window-size switch in preference settings.
  ///
  /// In en, this message translates to:
  /// **'Remember Last Window Size'**
  String get preferenceSettingsRememberWindowSize;

  /// 偏好设置说明中的已记录窗口大小标签前缀 / Label prefix for the recorded window size in the preference settings description.
  ///
  /// In en, this message translates to:
  /// **'Recorded Value'**
  String get preferenceSettingsWindowSizeRecordValue;

  /// 偏好设置说明中的默认窗口大小标签前缀 / Label prefix for the default window size in the preference settings description.
  ///
  /// In en, this message translates to:
  /// **'Default Value'**
  String get preferenceSettingsWindowSizeDefaultValue;

  /// 外观设置中主题选项的标题 / Title of the theme option in appearance settings.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get commonSettingsTheme;

  /// 外观设置中渐变效果开关的标题 / Title of the gradient-effects switch in appearance settings.
  ///
  /// In en, this message translates to:
  /// **'Gradient Effects'**
  String get commonSettingsGradientEffect;

  /// 外观设置中毛玻璃效果开关的标题 / Title of the frosted-glass-effects switch in appearance settings.
  ///
  /// In en, this message translates to:
  /// **'Frosted Glass Effects'**
  String get commonSettingsGlassEffect;

  /// 外观设置中托盘菜单样式选项的标题 / Title of the tray-menu-style option in appearance settings.
  ///
  /// In en, this message translates to:
  /// **'Tray Menu Style'**
  String get commonSettingsTrayMenuStyle;

  /// 托盘菜单样式选项的系统原生菜单取值 / Value of the tray-menu-style option for the native system menu.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get trayMenuStyleFollowSystem;

  /// 托盘菜单样式选项的应用主题菜单取值 / Value of the tray-menu-style option for the in-app themed menu.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get trayMenuStyleAppTheme;

  /// 设置页分区列表中外观分区的标题，包含主题与视觉效果 / Title of the appearance section in the settings section list, covering the theme and visual effects.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// 通用设置中语言选项的标题 / Title of the language option in general settings.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// 设置搜索中语言选择项的显示名，用于打开语言选择 / Searchable label of the language selection entry in settings search.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// 主题模式选项，表示跟随系统设置 / Theme mode option meaning the theme follows the system setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeAuto;

  /// 主题模式选项，表示亮色外观 / Theme mode option meaning the light appearance.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// 主题模式选项，表示暗色外观 / Theme mode option meaning the dark appearance.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// 设置中的权限分组名称 / Group name of the permission settings section.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionSettingsGroupName;

  /// 权限设置中通知权限项的标题 / Title of the notification permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'Notification Permission'**
  String get permissionSettingsNotificationTitle;

  /// 通知权限项的说明，用于启动前台服务，仅 Android 显示 / Description of the notification permission item, required to start the foreground service.
  ///
  /// In en, this message translates to:
  /// **'Required to start the foreground service.'**
  String get permissionSettingsNotificationDesc;

  /// 权限设置中悬浮窗权限项的标题 / Title of the floating window permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'Floating Window Permission'**
  String get permissionSettingsFloatTitle;

  /// 悬浮窗权限项的说明，高版本 Android 通过悬浮窗获取剪贴板焦点 / Description of the floating window permission, used on newer Android to read the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Used on newer Android versions to read the clipboard through a floating window.'**
  String get permissionSettingsFloatDesc;

  /// 权限设置中电池优化项的标题 / Title of the battery optimization item in settings.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get permissionSettingsBatteryOptimiseTitle;

  /// 电池优化项的说明，加入白名单避免被后台系统杀死 / Description of the battery optimization item, excluding the app from background kills.
  ///
  /// In en, this message translates to:
  /// **'Exclude the app from battery optimization to reduce background kills.'**
  String get permissionSettingsBatteryOptimiseDesc;

  /// 权限设置中短信读取权限项的标题 / Title of the SMS access permission item in settings.
  ///
  /// In en, this message translates to:
  /// **'SMS Access'**
  String get permissionSettingsSmsTitle;

  /// 短信读取权限项的说明，开启短信同步后需要授予该权限 / Description of the SMS permission item, requested after SMS sync is enabled.
  ///
  /// In en, this message translates to:
  /// **'SMS sync is enabled. Please grant SMS access.'**
  String get permissionSettingsSmsDesc;

  /// 发现设置页的分组名称 / Group name of the discovery settings page.
  ///
  /// In en, this message translates to:
  /// **'Discovery'**
  String get discoveringSettingsGroupName;

  /// 发现设置中本机设备名称项的标题 / Title of the local device name item in discovery settings.
  ///
  /// In en, this message translates to:
  /// **'Device Name'**
  String get discoveringSettingsLocalDeviceName;

  /// 复制设备 ID 后的提示 / Toast shown after the device ID is copied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied'**
  String get discoveringSettingsDeviceNameCopyTip;

  /// 发现设置中复制设备 ID 按钮的提示文字 / Tooltip for the copy device ID button in discovery settings.
  ///
  /// In en, this message translates to:
  /// **'Copy Device ID'**
  String get copyDeviceId;

  /// 修改设备名称弹窗的标题 / Dialog title for renaming the device.
  ///
  /// In en, this message translates to:
  /// **'Rename Device'**
  String get modifyDeviceName;

  /// 修改设备名称弹窗中输入框的标签 / Input label in the rename-device dialog.
  ///
  /// In en, this message translates to:
  /// **'Device Name'**
  String get deviceName;

  /// 修改设备名称后的提示，需重启软件才能生效 / Notice after renaming the device that a restart is required to apply it.
  ///
  /// In en, this message translates to:
  /// **'Restart to apply changes'**
  String get modifyDeviceNameCompletedTooltip;

  /// 端口字段的标签，用于发现设置与中转服务器配置 / Label of the port field in discovery settings and the forward server dialog.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// 发现设置中端口项的说明，{port} 为默认端口，修改后可能无法自动发现 / Port description in discovery settings; {port} is the default port and changing it may break auto-discovery.
  ///
  /// In en, this message translates to:
  /// **'Default: {port}. Changing it may break auto-discovery.'**
  String discoveringSettingsPortDesc(String port);

  /// 修改端口弹窗的标题 / Dialog title for changing the discovery port.
  ///
  /// In en, this message translates to:
  /// **'Change Port'**
  String get modifyPort;

  /// 修改端口弹窗中输入框的校验提示，要求端口在 0-65535 之间 / Validation error in the change-port dialog requiring a port between 0 and 65535.
  ///
  /// In en, this message translates to:
  /// **'Port number range 0-65535'**
  String get modifyPortErrorText;

  /// 修改端口后的提示，需重启软件才能生效 / Notice after changing the port that a restart is required to apply it.
  ///
  /// In en, this message translates to:
  /// **'Restart to apply changes'**
  String get discoveringSettingsModifyPortCompletedTooltip;

  /// 发现设置中可被发现开关的标题 / Switch title in discovery settings allowing this device to be discovered.
  ///
  /// In en, this message translates to:
  /// **'Discoverable'**
  String get allowDiscovering;

  /// 可被发现开关的说明，允许其它设备自动发现本机 / Description of the discoverable switch: other devices can find this device automatically.
  ///
  /// In en, this message translates to:
  /// **'Can be automatically discovered by other devices'**
  String get discoveringSettingsAllowDiscoveringDesc;

  /// 发现设置中的调试开关标题，仅通过中转发现设备 / Debug switch title in discovery settings that discovers devices only through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward-only Discovery (Debug)'**
  String get discoveringSettingsOnlyForwardDiscoveringTitle;

  /// 开发环境专用发现开关的说明，仅在开发构建中可见 / Description for the developer-only discovery switch, shown only in development builds.
  ///
  /// In en, this message translates to:
  /// **'Visible only in development builds'**
  String get discoveringSettingsOnlyForwardDiscoveringDesc;

  /// 发现设置页心跳检测间隔设置项的标题，用于设定设备存活检查周期 / Title of the heartbeat interval setting in discovery settings, which controls how often device liveness is checked.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsHeartbeatIntervalTitle;

  /// 心跳检测间隔设置项的说明，提示默认 30 秒且 0 表示不检测 / Description under the heartbeat interval setting, noting the 30s default and that 0 disables the check.
  ///
  /// In en, this message translates to:
  /// **'Device online check. Default: 30s; 0 disables it.'**
  String get discoveringSettingsHeartbeatIntervalDesc;

  /// 心跳检测间隔说明图标的悬停提示标题 / Tooltip title for the info icon that explains the heartbeat interval.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get discoveringSettingsHeartbeatIntervalTooltip;

  /// 通用启用开关的标签，例如规则详情中的数据提取开关 / Generic label for enable switches, such as the data extraction toggle in rule details.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// 心跳间隔为 0 时显示的选项文本，表示不做存活检测 / Option text shown when the heartbeat interval is 0, meaning liveness checks are off.
  ///
  /// In en, this message translates to:
  /// **'Don\'\'t Detect'**
  String get dontDetect;

  /// 启用心跳检测时弹出的说明正文，解释换网后无法检测掉线 / Dialog body shown when enabling heartbeat checks, explaining that offline cannot be detected after a network switch.
  ///
  /// In en, this message translates to:
  /// **'When a device switches networks, its offline status cannot be detected automatically.\nEnable heartbeat checks to verify device availability at intervals.'**
  String get discoveringSettingsHeartbeatIntervalDialogContent;

  /// 修改心跳间隔对话框的标题 / Title of the dialog for editing the heartbeat interval.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsModifyHeartbeatDialogTitle;

  /// 修改心跳间隔对话框中输入框的标签 / Label of the input field in the heartbeat interval edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Heartbeat Interval'**
  String get discoveringSettingsModifyHeartbeatDialogInputLabel;

  /// 心跳间隔输入框的辅助说明，提示单位为秒且 0 表示禁用检测 / Helper text under the heartbeat interval input, noting the unit is seconds and 0 disables checks.
  ///
  /// In en, this message translates to:
  /// **'Seconds. 0 disables it.'**
  String get discoveringSettingsModifyHeartbeatDialogInputErrorText;

  /// 设置页中转设置分组的分组名称 / Group name for the forward settings section on the settings page.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forwardSettingsGroupName;

  /// 中转设置页启用中转服务的开关标题 / Title of the toggle that enables the forward service in forward settings.
  ///
  /// In en, this message translates to:
  /// **'Use Forward Service'**
  String get forwardSettingsForwardTitle;

  /// 中转服务开关旁下载按钮的提示，引导下载中转程序 / Tooltip on the download button next to the forward service toggle, guiding users to get the forward program.
  ///
  /// In en, this message translates to:
  /// **'Download Forward Service'**
  String get forwardSettingsForwardDownloadTooltip;

  /// 中转服务开关下方的说明，说明可通过中转服务器在公网同步数据 / Description under the forward service toggle, explaining that data can sync over the internet through a forward server.
  ///
  /// In en, this message translates to:
  /// **'Sync over the internet through a forward server.'**
  String get forwardSettingsForwardDesc;

  /// 未设置中转服务器地址就启用中转服务时出现的提示 / Message shown when enabling the forward service before a forward server address is set.
  ///
  /// In en, this message translates to:
  /// **'Set the forward server address first.'**
  String get forwardSettingsForwardEnableRequiredText;

  /// 中转服务器地址设置项的标题 / Title of the forward server address setting.
  ///
  /// In en, this message translates to:
  /// **'Forward Server Address'**
  String get forwardSettingsForwardAddressTitle;

  /// 中转服务器地址设置项的说明，提醒使用可信地址 / Description under the forward server address setting, advising a trusted address.
  ///
  /// In en, this message translates to:
  /// **'Use a trusted server or host your own.'**
  String get forwardSettingsForwardAddressDesc;

  /// 设置页中打开某项配置的按钮文本，如发现与中转设置 / Button label for opening a configuration, such as discovery or forward settings.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get configure;

  /// 设置项旁修改按钮的文本，如更改中转服务器地址 / Button label for changing a value, such as the forward server address.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// 设置页安全分组的分组名称 / Group name for the security settings section.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securitySettingsGroupName;

  /// 安全设置页启用安全认证的开关标题 / Title of the authentication toggle in security settings.
  ///
  /// In en, this message translates to:
  /// **'Enable Authentication'**
  String get securitySettingsEnableSecurityTitle;

  /// 安全认证开关下方的说明，提示使用密码或生物识别且需先创建应用密码 / Description under the authentication toggle, noting password or biometrics and the need to create an app password first.
  ///
  /// In en, this message translates to:
  /// **'Use password or biometrics.Please create an app password first'**
  String get securitySettingsEnableSecurityDesc;

  /// 尚未创建应用密码就启用安全认证时弹出的提示内容 / Dialog content shown when authentication is enabled before an app password exists.
  ///
  /// In en, this message translates to:
  /// **'Please create an app password first'**
  String get securitySettingsEnableSecurityAppPwdRequiredDialogContent;

  /// 应用密码创建提示对话框的确认按钮，引导前往创建应用密码 / Confirm button in the app-password prompt dialog, leading to password creation.
  ///
  /// In en, this message translates to:
  /// **'Create Now'**
  String get securitySettingsEnableSecurityAppPwdRequiredDialogOkText;

  /// 安全设置页中应用密码设置项的分组标题 / Section title for the app password setting in security settings.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get securitySettingsEnableSecurityAppPwdModifyTitle;

  /// 应用密码设置项的说明，当前尚未创建密码时显示 / Description under the app password setting, shown when no password has been created yet.
  ///
  /// In en, this message translates to:
  /// **'Create App Password'**
  String get createAppPwd;

  /// 应用密码设置项的说明，已有密码时显示 / Description under the app password setting, shown when an app password already exists.
  ///
  /// In en, this message translates to:
  /// **'Change App Password'**
  String get changeAppPwd;

  /// 文件浏览器新建文件夹按钮及新建文件夹弹窗的确认按钮 / Label for the new-folder button and the confirm button of the new-folder dialog in the file browser.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// 安全设置页密码重新验证设置项的标题 / Title of the password recheck setting in security settings.
  ///
  /// In en, this message translates to:
  /// **'Password Recheck'**
  String get securitySettingsReverificationTitle;

  /// 密码重新验证设置项说明，应用退到后台一段时间后需再次验证密码 / Description of the password recheck setting, requiring the password again after the app stays in background for a while.
  ///
  /// In en, this message translates to:
  /// **'Ask for the password again after the app stays in the background for a while.'**
  String get securitySettingsReverificationDesc;

  /// 安全设置中重新验证间隔的当前值，{value} 为分钟数 / Current re-verification interval in security settings; {value} is the number of minutes.
  ///
  /// In en, this message translates to:
  /// **'{value} minutes'**
  String securitySettingsReverificationValue(String value);

  /// 快捷键设置分组的分组名称，也用于修改快捷键弹窗标题 / Group name for hotkey settings, also used in the hotkey edit dialog title.
  ///
  /// In en, this message translates to:
  /// **'Hotkeys'**
  String get hotKeySettingsGroupName;

  /// 快捷键设置中历史弹窗快捷键卡片的标题 / Title of the history popup hotkey card in hotkey settings.
  ///
  /// In en, this message translates to:
  /// **'History Popup'**
  String get hotKeySettingsHistoryTitle;

  /// 历史记录快捷键设置项的说明，可在屏幕任意位置唤起历史弹窗 / Description of the history hotkey setting, which opens the history popup from anywhere on screen.
  ///
  /// In en, this message translates to:
  /// **'Open the history popup from anywhere on screen'**
  String get hotKeySettingsHistoryDesc;

  /// 历史记录快捷键旁的信息提示，表示已接管系统 Win+V / Info tooltip next to the history hotkey, indicating that Win+V is taken over.
  ///
  /// In en, this message translates to:
  /// **'Win+V is taken over'**
  String get hotKeySettingsHistoryTakeOverWinVTooltip;

  /// 快捷键编辑弹窗的校验错误提示，要求一个控制键加一个普通键 / Validation error in the hotkey editor, requiring one modifier key plus one non-modifier key.
  ///
  /// In en, this message translates to:
  /// **'A hotkey must include one modifier and one non-modifier key.'**
  String get hotKeySettingsCombinationInvalidText;

  /// 保存快捷键前的确认对话框文本，{keys} 为待保存的快捷键组合 / Confirmation dialog before saving a hotkey; {keys} is the hotkey combination to save.
  ///
  /// In en, this message translates to:
  /// **'Save hotkey \"{keys}\"?'**
  String hotKeySettingsSaveKeysDialogText(String keys);

  /// 快捷键保存失败提示，{err} 为错误信息 / Toast shown when saving a hotkey fails; {err} is the error message.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {err}'**
  String hotKeySettingsSaveKeysFailedText(String err);

  /// 快捷键设置页文件发送功能的分组标题 / Section title for the send-file feature on the hotkey settings page.
  ///
  /// In en, this message translates to:
  /// **'Send File'**
  String get sendFile;

  /// 文件发送快捷键设置项的说明，表示将所选文件发送到其他设备 / Description of the send-file hotkey setting, sending selected files to other devices.
  ///
  /// In en, this message translates to:
  /// **'Send selected files to other devices;'**
  String get hotKeySettingsFileDesc;

  /// 设置页同步分组的分组名称 / Group name for the sync settings section.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSettingsGroupName;

  /// 规则触发方式切换为短信时的授权提示，需先授予短信读取权限 / Prompt when a rule trigger is switched to SMS, asking to grant SMS read access first.
  ///
  /// In en, this message translates to:
  /// **'Grant SMS access first.'**
  String get syncSettingsSmsPermissionRequired;

  /// 同步设置页将图片保存到系统相册的开关标题 / Title of the toggle that saves images to the system gallery in sync settings.
  ///
  /// In en, this message translates to:
  /// **'Save Images to Pictures'**
  String get syncSettingsStoreImg2PicturesTitle;

  /// 保存图片开关下方的说明，{appName} 为应用名称，图片存入 Pictures/{appName} / Helper text under the save-images toggle; {appName} is the app name, images go to Pictures/{appName}.
  ///
  /// In en, this message translates to:
  /// **'Saved to Pictures/{appName}'**
  String syncSettingsStoreImg2PicturesDesc(String appName);

  /// 保存图片到相册缺少存储读写权限时的提示 / Message shown when storage access is missing for saving images to the gallery.
  ///
  /// In en, this message translates to:
  /// **'Storage access required.'**
  String get syncSettingsStoreImg2PicturesNoPermText;

  /// 用户取消存储权限授权后的提示 / Message shown after the user cancels the storage permission request.
  ///
  /// In en, this message translates to:
  /// **'Permission request canceled.'**
  String get syncSettingsStoreImg2PicturesCancelPerm;

  /// 同步设置页图片存储路径设置项的标题 / Title of the image storage path setting in sync settings.
  ///
  /// In en, this message translates to:
  /// **'Image Storage Path'**
  String get syncSettingsStoreImagePathTitle;

  /// 同步设置页文件存储路径设置项的标题 / Title of the file storage path setting in sync settings.
  ///
  /// In en, this message translates to:
  /// **'File Storage Path'**
  String get syncSettingsStoreFilePathTitle;

  /// 通用「选择」按钮，用于打开目录或项目选择器 / Generic Select button that opens a directory or item picker.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selection;

  /// 同步设置页自动复制图片开关的标题 / Title of the auto-copy-images toggle in sync settings.
  ///
  /// In en, this message translates to:
  /// **'Copy Images Automatically'**
  String get syncSettingsAutoCopyImgTitle;

  /// 自动复制图片开关的说明，其他设备复制的图片本机也会自动复制 / Description of the auto-copy-images toggle, copying images copied on other devices locally as well.
  ///
  /// In en, this message translates to:
  /// **'When enabled, images copied on other devices are also copied locally.'**
  String get syncSettingsAutoCopyImgDesc;

  /// 设置页日志分组的分组名称 / Group name for the logs settings section.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logSettingsGroupName;

  /// 日志设置页启用日志记录的开关标题 / Title of the toggle that enables logging in log settings.
  ///
  /// In en, this message translates to:
  /// **'Enable Logging'**
  String get logSettingsEnableTitle;

  /// 日志记录开关的说明，{size} 为当前日志占用大小 / Description for the log recording switch; {size} is the current log size.
  ///
  /// In en, this message translates to:
  /// **'Uses extra storage. Current logs: {size}'**
  String logSettingsEnableDesc(String size);

  /// 日志页打开日志文件夹按钮的提示文本 / Tooltip on the button that opens the log folder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get openFolder;

  /// 历史预览页打开文件所在位置的菜单项 / Menu item in the history preview page that reveals the file location.
  ///
  /// In en, this message translates to:
  /// **'Open File Location'**
  String get openFilePos;

  /// 通用提示对话框的默认标题与无障碍标签 / Default title and accessibility label of the generic tips dialog.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tips;

  /// 日志列表页删除日志文件确认对话框的正文 / Body of the confirmation dialog for deleting log files in the log list.
  ///
  /// In en, this message translates to:
  /// **'Delete log files?'**
  String get logSettingsDeleteLogFilesDialogContent;

  /// 设置页统计分组的分组名称 / Group name for the statistics settings section.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statisticsSettingsGroupName;

  /// 设置页关于分组的名称，也用于开源许可页标题 / Name of the about section in settings, also used as the licenses page title.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// 快捷键等操作失败时错误对话框的标题 / Title of the error dialog shown when an operation such as saving a hotkey fails.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorDialogTitle;

  /// 本机设备的默认显示名，在设备列表与数据库中标识当前设备 / Default display name of the current device, used in device lists and the database.
  ///
  /// In en, this message translates to:
  /// **'Self'**
  String get selfDeviceName;

  /// 通用保存按钮文本，用于标签、存储配置等表单 / Generic save button label, used for tags, storage config and other forms.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// 脚本编辑页保存按钮切换为已保存状态后的提示文本 / Tooltip shown when the save button in the script editor switches to the saved state.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// Android 接收外部文件时类型不支持、无法保存的提示 / Message on Android when a received external file has an unsupported type and cannot be saved.
  ///
  /// In en, this message translates to:
  /// **'Unsupported Type'**
  String get saveFileNotSupportDialogText;

  /// 统计页同步比例饼图中本地记录的图例名称 / Legend label for local records in the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get pieDataStatisticsLocalItemLabel;

  /// 统计页同步比例饼图中已同步记录的图例名称 / Legend label for synced records in the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get pieDataStatisticsSyncItemLabel;

  /// 统计页统计范围筛选区的标题，也用作日期范围选择器的默认标题 / Section title for the statistics range filter, also the default title of the date range picker.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get statisticsPageFilterRangeText;

  /// 统计页刷新按钮的悬停提示 / Tooltip for the refresh button on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// 统计页按记录类型统计图表的标题 / Title of the chart showing record counts by type on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Type'**
  String get statisticsPageHistoryTypeCntTitle;

  /// 统计页同步比例饼图的标题 / Title of the sync ratio pie chart on the statistics page.
  ///
  /// In en, this message translates to:
  /// **'Sync Ratio'**
  String get statisticsPageSyncRatePie;

  /// 统计页按设备统计记录数量的图表标题 / Title of the chart showing record counts by device.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Device'**
  String get statisticsPageHistoryCntForDevice;

  /// 统计页按标签统计记录数量的图表标题 / Title of the chart showing record counts by tag.
  ///
  /// In en, this message translates to:
  /// **'Record Count by Tag'**
  String get statisticsPageHistoryTagCnt;

  /// 传输队列弹窗的标题，也用作状态栏入口标签，展示进行中的收发任务 / Title of the transfer queue dialog, also used as the status bar entry label for active transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfer Queue'**
  String get transferQueue;

  /// 文件传输队列弹窗的发送页签，{count} 为发送任务数 / Send tab in the transfer queue dialog; {count} is the number of outgoing tasks.
  ///
  /// In en, this message translates to:
  /// **'Sending ({count})'**
  String transferQueueSendTab(int count);

  /// 传输队列弹窗的接收标签页，{count} 为接收任务数量 / Receiving tab in the transfer queue dialog; {count} is the number of receiving tasks.
  ///
  /// In en, this message translates to:
  /// **'Receiving ({count})'**
  String transferQueueReceiveTab(int count);

  /// 传输队列发送标签页为空时显示的占位文本 / Empty state text shown in the sending tab of the transfer queue.
  ///
  /// In en, this message translates to:
  /// **'No active sends'**
  String get transferQueueEmptySend;

  /// 传输队列接收标签页为空时显示的占位文本 / Empty state text shown in the receiving tab of the transfer queue.
  ///
  /// In en, this message translates to:
  /// **'No files being received'**
  String get transferQueueEmptyReceive;

  /// 传输队列中发送任务的目标设备说明，{name} 为设备名称 / Describes the target device of a sending task in the transfer queue; {name} is the device name.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String transferQueueTo(String name);

  /// 传输队列中接收任务的来源设备说明，{name} 为设备名称 / Describes the source device of a receiving task in the transfer queue; {name} is the device name.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String transferQueueFrom(String name);

  /// 状态栏传输浮层在没有进行中任务时显示的提示 / Hint in the status bar transfers popover when no transfers are running.
  ///
  /// In en, this message translates to:
  /// **'No active transfers'**
  String get noActiveTransfers;

  /// 待发送文件列表为空时的占位提示，引导拖拽文件 / Empty-state hint in the pending file list prompting users to drag files in.
  ///
  /// In en, this message translates to:
  /// **'Drag files here to send'**
  String get dragFileToSend;

  /// 删除操作进行时的加载弹窗文案 / Loading text shown in the progress dialog while deletion runs.
  ///
  /// In en, this message translates to:
  /// **'Deleting...'**
  String get deleting;

  /// 规则或历史记录删除失败时的错误提示 / Error toast shown when deleting a rule or history entry fails.
  ///
  /// In en, this message translates to:
  /// **'Delete Failed'**
  String get deletionFailed;

  /// 历史记录多选状态的取消选择操作标签 / Label for leaving multi-select mode on the history page.
  ///
  /// In en, this message translates to:
  /// **'Deselect'**
  String get deselect;

  /// 通用删除操作标签，用于规则、脚本卡片与多选工具栏 / Generic delete action label for rules, script cards and selection toolbars.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// 删除确认弹窗中的第三个操作，删除记录并同时删除本地文件 / Third action in the delete dialog that also removes local files.
  ///
  /// In en, this message translates to:
  /// **'Delete with Files'**
  String get deleteWithFiles;

  /// 更新日志页加载失败时显示的提示 / Message shown when the changelog page fails to load.
  ///
  /// In en, this message translates to:
  /// **'Failed to Read Update Log!'**
  String get failedToReadUpdateLog;

  /// 新手引导页跳过当前步骤的按钮文案 / Skip button label on the onboarding guide page.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipGuide;

  /// 新手引导页返回上一步的按钮文案 / Button label for going back one step in the onboarding guide.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousGuide;

  /// 新手引导页进入下一步的按钮文案 / Button label for advancing to the next onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextGuide;

  /// 新手引导最后一步的完成按钮文案 / Finish button label on the last onboarding step.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finishGuide;

  /// 图片预览页图片缺失或已删除时的空状态提示 / Empty-state text on the preview page when the image is missing or deleted.
  ///
  /// In en, this message translates to:
  /// **'Image does not exist or has been deleted'**
  String get previewPageNoSuchFile;

  /// 预览页操作菜单中复制文件路径的选项 / Menu option in the preview page that copies the file path.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get copyPath;

  /// 复制文件路径成功后的提示 / Toast confirming that the file path was copied.
  ///
  /// In en, this message translates to:
  /// **'Path copied'**
  String get copyPathSuccess;

  /// 标签搜索无结果时创建新标签的选项，{tag} 为输入的标签名 / Option creating a new tag from the keyword; {tag} is the entered name.
  ///
  /// In en, this message translates to:
  /// **'Create \"{tag}\" Tag'**
  String tagEditPageCrateTagItem(String tag);

  /// 更新日志页面顶部标题，展示各版本变更 / Title of the changelog page that lists release changes.
  ///
  /// In en, this message translates to:
  /// **'Changelog'**
  String get updateLogPageAppBarTitle;

  /// 规则删除成功后的提示 / Toast confirming that a rule was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted Successfully'**
  String get deleteSuccess;

  /// 标签数据加载失败时的错误提示 / Error message shown when tag data fails to load.
  ///
  /// In en, this message translates to:
  /// **'Failed to Load'**
  String get failedToLoad;

  /// 规则页与待发送文件列表中的添加按钮文案 / Add button label used for new rules and pending files.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// 通用修改操作标签，用于编辑备份配置或快捷键 / Generic Modify label for editing backup configs or hot keys.
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get modify;

  /// 历史页导出记录的操作入口提示 / Export action label on the history page.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get output;

  /// 历史记录导出成功后的提示 / Toast confirming that history records were exported.
  ///
  /// In en, this message translates to:
  /// **'Exported Successfully!'**
  String get outputSuccess;

  /// 历史记录导出失败时的警告与弹窗标题 / Warning toast or dialog title when history export fails.
  ///
  /// In en, this message translates to:
  /// **'Export Failed'**
  String get outputFailed;

  /// 列表多选工具栏的全选操作 / Select-all action in list multi-select toolbars.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// 列表多选工具栏的取消全选操作 / Action clearing the current list selection.
  ///
  /// In en, this message translates to:
  /// **'Cancel Select All'**
  String get cancelSelectAll;

  /// 中转服务器拒绝文件同步时的弹窗正文 / Dialog text shown when the forward server rejects file sync.
  ///
  /// In en, this message translates to:
  /// **'This forward server does not allow file sync.'**
  String get forwardServerNotAllowedSendFile;

  /// 文件发送失败时弹窗的标题 / Title of the send failure dialog.
  ///
  /// In en, this message translates to:
  /// **'Send Failed'**
  String get sendFailed;

  /// 中转服务器返回无法识别的结果时的提示标题 / Title shown for unrecognized responses from the forward server.
  ///
  /// In en, this message translates to:
  /// **'Unknown Result'**
  String get forwardServerUnknownResult;

  /// 中转服务器连接或校验失败时的弹窗标题 / Dialog title when connecting to or checking the forward server fails.
  ///
  /// In en, this message translates to:
  /// **'Forward Server Connection Failed'**
  String get forwardServerConnectFailed;

  /// 设备配对请求的系统通知内容，后接配对码 / System notification content announcing a pairing request, followed by its code.
  ///
  /// In en, this message translates to:
  /// **'New Pairing Request'**
  String get devicePairingRequestNotificationContent;

  /// 设备配对请求弹窗的标题 / Title of the device pairing request dialog.
  ///
  /// In en, this message translates to:
  /// **'Pairing Request'**
  String get devicePairingRequestDialogTitle;

  /// 配对弹窗中提示请求来源与验证码，{devName} 为设备名称 / Pairing dialog text naming the requester; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Pairing request from {devName}\nCode:'**
  String pairingCodeDialogContent(String devName);

  /// 配对请求弹窗中拒绝本次配对的按钮 / Button in the pairing dialog that rejects the current pairing.
  ///
  /// In en, this message translates to:
  /// **'Cancel This Pairing'**
  String get cancelCurrentPairing;

  /// 设备发现过程中显示的状态，表示正在通过广播搜索设备 / Discovery status indicating that a broadcast search is running.
  ///
  /// In en, this message translates to:
  /// **'Broadcast Discovery'**
  String get deviceDiscoveryStatusViaBroadcast;

  /// 设备发现过程中显示的状态，表示正在扫描局域网 / Discovery status indicating that a local network scan is running.
  ///
  /// In en, this message translates to:
  /// **'Network Scan'**
  String get deviceDiscoveryStatusViaScan;

  /// 设备发现过程中显示的状态，表示正在通过中转服务搜索 / Discovery status indicating that discovery goes through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward Discovery'**
  String get deviceDiscoveryStatusViaForward;

  /// 发现新版本时的更新弹窗标题 / Title of the update dialog shown when a new version is found.
  ///
  /// In en, this message translates to:
  /// **'New Version'**
  String get newVersionDialogTitle;

  /// 更新弹窗中忽略该版本的按钮 / Button in the update dialog that ignores this version.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get newVersionDialogSkipText;

  /// 更新弹窗中开始下载新版本的按钮 / Button in the update dialog that starts downloading the new version.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get newVersionDialogOkText;

  /// 链接类规则使用的默认标签名称 / Default tag name applied to link rules.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get defaultLinkTagName;

  /// 历史记录筛选或标记中的未知内容类型 / Fallback label for an unrecognized history content type.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownHistoryContentType;

  /// 历史记录筛选中的全部类型选项 / History filter option that shows all content types.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allHistoryContentType;

  /// 首页侧边栏快捷栏区域的标题 / Section title of the quick access bar in the home sidebar.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get sidebarQuickAccess;

  /// 快捷栏管理弹窗的标题与管理入口提示 / Title of the quick bar manager dialog and its entry tooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage quick bar'**
  String get sidebarQuickAccessManage;

  /// 快捷栏添加条目弹窗的标题 / Title of the dialog for adding quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get sidebarQuickAccessAddTitle;

  /// 快捷栏管理中的添加按钮与确认按钮文案 / Add button and confirm label used in quick bar management.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get sidebarQuickAccessAdd;

  /// 快捷栏添加弹窗中内容类型分组的标题 / Group header for content types in the add quick bar item dialog.
  ///
  /// In en, this message translates to:
  /// **'Content types'**
  String get sidebarQuickAccessTypeGroup;

  /// 快捷栏没有可管理条目时的空状态提示 / Empty state when there are no quick bar items to manage.
  ///
  /// In en, this message translates to:
  /// **'Nothing to manage'**
  String get sidebarQuickAccessManageEmpty;

  /// 快捷栏添加弹窗搜索无匹配项时的提示 / Empty text when a quick bar search returns no matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get sidebarQuickAccessNoMatch;

  /// 快捷栏条目上移出快捷栏的按钮提示 / Tooltip on a quick bar item that removes it from the bar.
  ///
  /// In en, this message translates to:
  /// **'Remove from quick bar'**
  String get sidebarQuickAccessRemove;

  /// 快捷栏条目配色选项中的默认配色 / Default color tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get sidebarQuickAccessToneDefault;

  /// 快捷栏条目配色选项中打开自定义颜色的入口 / Option opening a custom color for a quick bar item.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get sidebarQuickAccessToneCustom;

  /// 快捷栏条目配色选项中的品牌色 / Brand color tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get sidebarQuickAccessToneBrand;

  /// 快捷栏条目配色选项中的蓝色 / Blue tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get sidebarQuickAccessToneInfo;

  /// 快捷栏条目配色选项中的绿色 / Green tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get sidebarQuickAccessToneSuccess;

  /// 快捷栏条目配色选项中的黄色 / Amber tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get sidebarQuickAccessToneWarning;

  /// 快捷栏条目配色选项中的红色 / Red tone option for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get sidebarQuickAccessToneDanger;

  /// 快捷栏自定义配色弹窗的标题 / Title of the custom color picker for quick bar items.
  ///
  /// In en, this message translates to:
  /// **'Pick a color'**
  String get sidebarQuickAccessColorPickerTitle;

  /// 首页侧边栏二维码按钮的提示，展示本机 IP 供其他设备连接 / Tooltip for the home sidebar QR button that shows local IP info for connecting.
  ///
  /// In en, this message translates to:
  /// **'Local IP Info'**
  String get sidebarQrConnect;

  /// 历史记录内容类型中的文本 / History content type label for text entries.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textHistoryContentType;

  /// 历史记录内容类型中的图片 / History content type label for images.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get imageHistoryContentType;

  /// 历史记录内容类型中的富文本 / History content type label for rich text.
  ///
  /// In en, this message translates to:
  /// **'Rich Text'**
  String get richTextHistoryContentType;

  /// 历史记录内容类型中的短信 / History content type label for SMS messages.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get smsHistoryContentType;

  /// 历史记录内容类型中的文件 / History content type label for files.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get fileHistoryContentType;

  /// 通用对话框的确认按钮文案 / Confirm button label in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get dialogConfirmText;

  /// 通用对话框第三个中立操作按钮的文案 / Label for the optional neutral action in shared dialogs.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get dialogNeutralText;

  /// 设置项恢复默认值的按钮与提示 / Button or tooltip that restores a setting to its default.
  ///
  /// In en, this message translates to:
  /// **'Restore Default'**
  String get dialogRestoreDefaultText;

  /// 链接预览浮层中直接打开链接的按钮 / Button in the link preview sheet that opens the URL.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// 长按文本弹出的链接预览浮层标题 / Title of the bottom sheet previewing a detected link.
  ///
  /// In en, this message translates to:
  /// **'Open Link'**
  String get openLink;

  /// 相对时间显示，不足一分钟的时间显示为刚刚 / Relative time label shown for timestamps under one minute old.
  ///
  /// In en, this message translates to:
  /// **'Just Now'**
  String get moment;

  /// 历史记录卡片的相对时间后缀，显示为“N 分钟前” / Relative-time suffix on history records, rendered as N minutes ago.
  ///
  /// In en, this message translates to:
  /// **'minutes ago'**
  String get minutesAgo;

  /// 历史记录卡片的相对时间后缀，显示为“N 小时前” / Relative-time suffix on history records, rendered as N hours ago.
  ///
  /// In en, this message translates to:
  /// **'hours ago'**
  String get hoursAgo;

  /// 中转服务器连接检测失败时提示弹窗的标题 / Title of the dialog shown when a forward server connection test fails.
  ///
  /// In en, this message translates to:
  /// **'Connection Failed'**
  String get connectFailed;

  /// 中转或通知服务器连接检测成功时提示弹窗的标题 / Title of the dialog confirming a successful forward or notification server connection test.
  ///
  /// In en, this message translates to:
  /// **'Connection Successful'**
  String get connectSuccess;

  /// 添加设备对话框中连接按钮的文案 / Label of the connect button in the add device dialog.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// 添加设备对话框的标题 / Title of the dialog for adding a new device.
  ///
  /// In en, this message translates to:
  /// **'Add Device'**
  String get addDeviceDialogTitle;

  /// 添加设备时 IP 地址格式错误的校验提示 / Validation message shown when the entered IP address is not a valid IPv4/v6 address.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid IPv4/v6 address'**
  String get errorFormatIp;

  /// 设置应用密码界面密码输入框的提示文案 / Hint text of the password field on the app password setup screen.
  ///
  /// In en, this message translates to:
  /// **'Enter Password'**
  String get inputPassword;

  /// 设置应用密码时再次输入密码框的提示文案 / Hint text of the confirm password field when setting the app password.
  ///
  /// In en, this message translates to:
  /// **'Enter Again'**
  String get inputAgain;

  /// 两次密码输入不一致时显示的校验错误提示 / Validation error shown when the two entered passwords do not match.
  ///
  /// In en, this message translates to:
  /// **'Incorrect input. Try again.'**
  String get inputErrorAndAgain;

  /// 重新验证时长选项中的“立即”，表示切后台后马上重验 / Reverification delay option meaning the app re-authenticates immediately after returning from background.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get immediately;

  /// 时间单位“分钟”，用于时长数值与时间单位选择器 / Time unit label for minutes, used with duration values and unit selectors.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get minute;

  /// 手动检查更新后无新版本时的成功提示 / Success toast shown when a manual update check finds no newer version.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get alreadyNewestAppVersion;

  /// 设置页中检查更新按钮的文案 / Label of the button that checks for app updates.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get checkUpdate;

  /// 历史卡片菜单中的置顶操作 / Action in the history card menu that pins the record to the top.
  ///
  /// In en, this message translates to:
  /// **'Pin to Top'**
  String get topUp;

  /// 历史列表回到顶部按钮的提示 / Tooltip of the back-to-top button in the history list.
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get backToTop;

  /// 历史卡片菜单中取消置顶的操作 / Action in the history card menu that unpins a pinned record.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Top'**
  String get cancelTopUp;

  /// 编辑器右键菜单与分词页中复制内容的操作名称 / Action label for copying content, used in the editor context menu and word segmentation page.
  ///
  /// In en, this message translates to:
  /// **'Copy Content'**
  String get copyContent;

  /// 历史列表多选时合并复制所选记录的按钮提示 / Tooltip of the button that merges and copies the selected history records.
  ///
  /// In en, this message translates to:
  /// **'Copy Merged Content'**
  String get copyMergedContent;

  /// 历史卡片菜单中的同步该记录操作 / Action in the history card menu that syncs the record to other devices.
  ///
  /// In en, this message translates to:
  /// **'Sync Record'**
  String get syncRecord;

  /// 已同步记录的菜单项文案，用于再次同步 / Menu label for syncing an already-synced record again.
  ///
  /// In en, this message translates to:
  /// **'Sync Again'**
  String get resyncRecord;

  /// 历史卡片菜单中打开文件的操作 / Action in the history card menu that opens the file.
  ///
  /// In en, this message translates to:
  /// **'Open File'**
  String get openFile;

  /// 历史卡片菜单中打开文件所在文件夹的操作 / Action in the history card menu that reveals the file in its folder.
  ///
  /// In en, this message translates to:
  /// **'Open File Folder'**
  String get openFileFolder;

  /// 打开文件或链接失败时显示的警告提示 / Warning toast shown when opening a file or link fails.
  ///
  /// In en, this message translates to:
  /// **'Open failed'**
  String get openFailed;

  /// 历史卡片菜单中进入标签管理的入口 / Menu entry in the history card that opens tag management.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsManagement;

  /// 复制内容成功后的提示 / Toast shown after content is copied successfully.
  ///
  /// In en, this message translates to:
  /// **'Copied Successfully'**
  String get copySuccess;

  /// 复制内容失败后的错误提示 / Error toast shown when copying content fails.
  ///
  /// In en, this message translates to:
  /// **'Copied Failed'**
  String get copyFailed;

  /// 剪贴板详情抽屉的标题 / Title of the clipboard detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Details'**
  String get clipboardContent;

  /// 批量删除确认文案，{length} 为选中的条数 / Confirmation text for bulk deletion; {length} is the number of selected items.
  ///
  /// In en, this message translates to:
  /// **'Delete selected {length} items?'**
  String multiDeleteAsk(String length);

  /// 删除历史记录或文件记录完成后的提示 / Toast shown after deleting history or file records completes.
  ///
  /// In en, this message translates to:
  /// **'Delete Completed'**
  String get deleteCompleted;

  /// 分享文件操作与分享文本，用于预览页菜单和日志详情 / Share action label and share text used by the preview menu and log detail.
  ///
  /// In en, this message translates to:
  /// **'Share File'**
  String get shareFile;

  /// 删除确认对话框的通用标题 / Generic title of delete confirmation dialogs.
  ///
  /// In en, this message translates to:
  /// **'Delete Tips'**
  String get deleteTips;

  /// 历史列表中删除单条记录的确认文案 / Confirmation text shown before deleting a single history record.
  ///
  /// In en, this message translates to:
  /// **'Delete this record?'**
  String get clipListDeleteRecordDialogContent;

  /// 宽屏首页与详情抽屉中收起面板的按钮提示 / Tooltip of the button that collapses the panel on wide screens and in the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get fold;

  /// 宽屏首页与详情抽屉中展开面板的提示 / Label or tooltip for expanding the collapsed panel on wide screens and in the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get unfold;

  /// 关闭对话框或编辑表单的按钮提示 / Tooltip of the close button on dialogs and edit forms.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// 历史记录与规则中添加标签的入口文案 / Label for the add-tag entry on history records and rules.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTag;

  /// 通用输入框占位提示，表示此处需要输入内容 / Generic input hint indicating that a value is required.
  ///
  /// In en, this message translates to:
  /// **'Please Enter'**
  String get pleaseInput;

  /// 设备列表中表示中转传输协议的标签 / Protocol label in the device list indicating a forward transport connection.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forward;

  /// 设备卡片上提示版本不兼容的状态标签 / Status label on a device card warning that the app versions are incompatible.
  ///
  /// In en, this message translates to:
  /// **'Version Incompatible'**
  String get notCompatible;

  /// 设备版本不兼容弹窗，最低版本 {minName}/{minCode}，当前版本 {selfName}/{selfCode} / Incompatible device version dialog; minimum {minName}/{minCode}, current {selfName}/{selfCode}.
  ///
  /// In en, this message translates to:
  /// **'Incompatible with the device\'\'s software version, device connection and data sync may not work properly.\nMinimum version required is {minName}({minCode})\nCurrent software version is {selfName}({selfCode})'**
  String notCompatibleDialogText(
    String minName,
    String minCode,
    String selfName,
    String selfCode,
  );

  /// 文件浏览器与发现页无内容时的空状态文案 / Empty state text shown when a file browser or discovery list has no items.
  ///
  /// In en, this message translates to:
  /// **'No Data'**
  String get emptyData;

  /// 环境选择页中 Shizuku 运行模式的选项标题 / Option title for Shizuku mode on the environment selection screen.
  ///
  /// In en, this message translates to:
  /// **'Shizuku Mode'**
  String get shizukuMode;

  /// Shizuku 模式选项下的说明，提示无需 Root 但重启后需重新激活 / Description under the Shizuku option, noting no Root is needed but reactivation is required after a reboot.
  ///
  /// In en, this message translates to:
  /// **'No Root needed. Requires Shizuku and must be reactivated after a restart.'**
  String get shizukuModeDesc;

  /// Shizuku 模式旁信息图标弹出的电池优化提示 / Tips dialog opened from the info icon beside Shizuku mode about battery optimization.
  ///
  /// In en, this message translates to:
  /// **'To keep Shizuku authorized, exclude it from battery optimization and allow it to run in the background.'**
  String get shizukuModeBatteryOptimiseTips;

  /// Shizuku 权限请求失败弹窗的内容说明 / Content of the dialog shown when a Shizuku permission request fails.
  ///
  /// In en, this message translates to:
  /// **'Shizuku request failed. Make sure Shizuku is running and try again.'**
  String get shizukuRequestFailedDialogText;

  /// 权限请求失败弹窗的通用标题 / Generic title of the dialog shown when a permission request fails.
  ///
  /// In en, this message translates to:
  /// **'Request Failed'**
  String get requestFailed;

  /// 应用更新安装包格式选择区域的标题 / Title of the installer format selector in the app update flow.
  ///
  /// In en, this message translates to:
  /// **'Select Installer Type'**
  String get selectInstallerType;

  /// 更新下载对话框中下载完成后打开文件夹的选项 / Option in the update download dialog to open the folder after the download finishes.
  ///
  /// In en, this message translates to:
  /// **'Open after download'**
  String get openPathAfterDownload;

  /// 安装包格式选择下方关于 zip 便携版可自动更新的说明 / Hint under the installer selector noting that the portable ZIP supports automatic updates.
  ///
  /// In en, this message translates to:
  /// **'The portable ZIP also supports auto-updating upon download completion.'**
  String get updateFromZipTips;

  /// 权限请求成功后的提示 / Toast shown after a permission request succeeds.
  ///
  /// In en, this message translates to:
  /// **'Request Success'**
  String get requestSuccess;

  /// 未配置 Shizuku 或 Root 时尝试请求剪贴板权限的提示 / Message shown when requesting clipboard permission without Shizuku or Root enabled.
  ///
  /// In en, this message translates to:
  /// **'Requesting clipboard permission requires Shizuku or Root'**
  String get clipboardPermissionRequestFailed;

  /// 环境选择页中 Root 运行模式的选项标题 / Option title for Root mode on the environment selection screen.
  ///
  /// In en, this message translates to:
  /// **'Root Mode'**
  String get rootMode;

  /// Root 模式选项下的说明，提示重启后无需重新激活 / Description under the Root option, noting no reactivation is needed after a reboot.
  ///
  /// In en, this message translates to:
  /// **'Runs with Root. No reactivation needed after a restart.'**
  String get rootModeDesc;

  /// 请求权限期间加载弹窗显示的等待文案 / Loading text shown while waiting for a permission request result.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Request Result'**
  String get waitingRequestResult;

  /// 应用快捷键设置时加载弹窗显示的文案 / Loading text shown while hot key settings are being applied.
  ///
  /// In en, this message translates to:
  /// **'Applying settings...'**
  String get applyingSettings;

  /// 未获取到 Root 权限弹窗的内容，建议改用 Shizuku / Content of the dialog shown when Root access is unavailable, suggesting Shizuku mode.
  ///
  /// In en, this message translates to:
  /// **'Root access was not found. You can use Shizuku mode instead.'**
  String get rootRequestFailedDialogText;

  /// 环境选择页中忽略剪贴板权限的选项标题 / Option title on the environment selection screen for ignoring clipboard permission.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get ignoreMode;

  /// 忽略模式选项下的说明，提示只能被动同步 / Description under the ignore option, noting that only passive sync is available.
  ///
  /// In en, this message translates to:
  /// **'Clipboard cannot be monitored in the background, only passive sync is available'**
  String get ignoreModeDesc;

  /// 权限设置与引导页中去申请权限的按钮 / Button label for requesting a permission on settings and guide pages.
  ///
  /// In en, this message translates to:
  /// **'Grant Access'**
  String get goAuthorize;

  /// 添加标签等必填输入框为空时的校验错误 / Validation error shown when a required input such as a tag name is empty.
  ///
  /// In en, this message translates to:
  /// **'Cannot be empty'**
  String get cannotEmpty;

  /// 文件传输列表中停止任务的按钮提示 / Tooltip of the button that stops a file transfer task.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// 通用失败状态文案，用于规则执行结果与日志错误提示 / Generic failure label used for rule execution results and log error toasts.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// 中转服务器密钥为空时的校验提示 / Validation message shown when the forward server key is left empty.
  ///
  /// In en, this message translates to:
  /// **'Please Enter Key'**
  String get pleaseInputKey;

  /// 中转服务器检测结果中表示白名单设备无限制的一行 / Line in the forward server check result stating that whitelist devices have no restrictions.
  ///
  /// In en, this message translates to:
  /// **'No restrictions for whitelist devices'**
  String get forwardServerUnlimitedDevices;

  /// 中转服务器检测结果中标识该服务器为公开服务器的文案 / Label in the forward server check result identifying the server as a public one.
  ///
  /// In en, this message translates to:
  /// **'Public Forward Server'**
  String get publicForwardServer;

  /// 中转服务器检测结果中文件同步速率限制的字段名 / Field label in the forward server check result for the file sync rate limit.
  ///
  /// In en, this message translates to:
  /// **'File Sync Rate Limit'**
  String get forwardServerSyncFileRateLimit;

  /// 中转服务器检测结果中提示不支持文件同步的一行 / Line in the forward server check result stating file sync is unsupported.
  ///
  /// In en, this message translates to:
  /// **'This forward server does not support file sync.'**
  String get forwardServerCannotSyncFile;

  /// 公开中转服务器检测结果中表示无限制的一行 / Line in the public forward server check result indicating there are no limits.
  ///
  /// In en, this message translates to:
  /// **'No Restrictions'**
  String get forwardServerNoLimits;

  /// 通用「无限制」选项，用于设备数、有效期、频率与记录长度等设置 / Generic No Limit option for device count, lifespan, rate and record length settings.
  ///
  /// In en, this message translates to:
  /// **'No Limit'**
  String get noLimits;

  /// 设备连接数后面的量词“台” / Measure word appended after a device connection count, meaning units.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceUnit;

  /// 时间单位“天”，用于有效期与时长显示 / Time unit label for days, used in validity periods and durations.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// 时间单位“小时”，用于时长数值显示 / Time unit label for hours, used when displaying durations.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get hour;

  /// 时间单位“秒”，用于时长数值显示 / Time unit label for seconds, used when displaying durations.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get second;

  /// 中转服务器检测结果中剩余时间的“未开始计时”状态 / Remaining time state in the forward server check result meaning the key has not started counting.
  ///
  /// In en, this message translates to:
  /// **'Not Started'**
  String get forwardServerKeyNotStarted;

  /// 中转服务器检测结果中剩余时间的“已耗尽”状态 / Remaining time state in the forward server check result meaning the key is used up.
  ///
  /// In en, this message translates to:
  /// **'Exhausted'**
  String get exhausted;

  /// 中转服务器检测结果中的设备同时连接限制字段名 / Field label in the forward server check result for the concurrent device connection limit.
  ///
  /// In en, this message translates to:
  /// **'Device Connection Limit'**
  String get forwardServerDeviceConnectionLimit;

  /// 中转服务器检测结果中的有效期字段名 / Field label in the forward server check result for the key validity period.
  ///
  /// In en, this message translates to:
  /// **'Validity Period'**
  String get forwardServerLifeSpan;

  /// 中转服务器检测结果中的剩余时间字段名 / Field label in the forward server check result for the remaining time.
  ///
  /// In en, this message translates to:
  /// **'Remaining Time'**
  String get forwardServerRemainingTime;

  /// 中转服务器检测结果中的速率限制字段名 / Field label in the forward server check result for the rate limit.
  ///
  /// In en, this message translates to:
  /// **'Rate Limit'**
  String get forwardServerRateLimit;

  /// 中转服务器检测结果中显示服务器备注的分节标题 / Section heading in the forward server check result that shows the server remark.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get forwardServerRemark;

  /// 添加或编辑中转服务器对话框的标题 / Title of the dialog for adding or editing a forward server.
  ///
  /// In en, this message translates to:
  /// **'Configure Forward Server'**
  String get configureForwardServerDialogTitle;

  /// 中转服务器编辑弹窗的地址输入框提示，可填域名或 IP / Hint for the address field in the forward server edit dialog, accepting a domain or IP.
  ///
  /// In en, this message translates to:
  /// **'Domain / IP'**
  String get domainAndIp;

  /// 中转服务器编辑弹窗的主机字段标签 / Label for the host field in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get host;

  /// 中转服务器编辑弹窗的开关标签，启用访问密钥鉴权 / Switch label in the forward server edit dialog that enables access-key authentication.
  ///
  /// In en, this message translates to:
  /// **'Use Key'**
  String get useKey;

  /// 中转服务器编辑弹窗中访问密钥输入框的提示 / Hint for the access key input in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Access Key'**
  String get accessKey;

  /// 访问密钥输入框的标签，提示输入密钥 / Label for the access key input prompting the user to enter a key.
  ///
  /// In en, this message translates to:
  /// **'Please Enter Access Key'**
  String get pleaseInputAccessKey;

  /// 中转与通知服务器编辑弹窗中的测试连接按钮 / Test-connection button in the forward and notification server edit dialogs.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get checkConnection;

  /// 中转服务器编辑弹窗的端口校验错误提示 / Port validation error shown in the forward server edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Please Enter a Valid Port'**
  String get pleaseInputValidPort;

  /// 主机地址格式校验错误，要求合法域名或 IPv4/v6 / Host validation error requiring a valid domain or IPv4/v6 address.
  ///
  /// In en, this message translates to:
  /// **'Please Enter a Valid Domain or IPv4/v6 Address'**
  String get pleaseInputValidDomainOrIpv4_6;

  /// 首页侧边导航中的历史记录入口标签 / Label for the clipboard history entry in the home sidebar navigation.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get historyRecord;

  /// 历史页顶部的页面标题 / Page title shown at the top of the history page.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyPageTitle;

  /// 历史页标题下的摘要，说明可搜索、筛选、查看列表与详情 / Subtitle under the history page title summarizing search, filters, list and detail.
  ///
  /// In en, this message translates to:
  /// **'Clipboard history: search, filters, list and detail'**
  String get historyPageDesc;

  /// 历史页搜索框的占位提示，用于搜索剪贴板内容 / Placeholder in the history search field for searching clipboard content.
  ///
  /// In en, this message translates to:
  /// **'Search clipboard content'**
  String get historySearchPlaceholder;

  /// 历史页工具栏多选按钮的提示 / Tooltip for the multi-select button in the history toolbar.
  ///
  /// In en, this message translates to:
  /// **'Multi-select'**
  String get multiSelect;

  /// 历史页多选状态条，{selected} 为已选数，{loaded} 为已加载数 / History page selection bar; {selected} is selected count and {loaded} is loaded count.
  ///
  /// In en, this message translates to:
  /// **'Selected {selected} / Loaded {loaded}'**
  String historySelectedOf(int selected, int loaded);

  /// 历史页工具栏提示，切换到多列网格视图 / Tooltip in the history toolbar to switch to the multi-column grid view.
  ///
  /// In en, this message translates to:
  /// **'Switch to grid'**
  String get historySwitchToGrid;

  /// 历史页工具栏提示，切换到单列列表视图 / Tooltip in the history toolbar to switch to the single-column list view.
  ///
  /// In en, this message translates to:
  /// **'Switch to list'**
  String get historySwitchToList;

  /// 历史卡片按钮与菜单中的定位操作文案 / Label for the locate action in the history card button and menu.
  ///
  /// In en, this message translates to:
  /// **'Locate in Full History'**
  String get historyLocateAction;

  /// 历史定位态的页面标题 / Title of the in-place history locate view.
  ///
  /// In en, this message translates to:
  /// **'History Locate'**
  String get historyLocateTitle;

  /// 定位态菜单中返回原搜索结果的文案 / Menu label for returning to the preserved search results from locate mode.
  ///
  /// In en, this message translates to:
  /// **'Back to Search Results'**
  String get historyReturnToSearch;

  /// 定位目标记录已不存在时的提示 / Toast shown when the locate target record no longer exists.
  ///
  /// In en, this message translates to:
  /// **'Record not found'**
  String get historyRecordNotFound;

  /// 首页侧边导航中的设备入口标签 / Label for the devices entry in the home sidebar navigation.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get myDevice;

  /// 首页侧边导航的文件传输入口，也用作传输状态弹层标题 / Home sidebar entry for file transfer, also the title of the transfer status popover.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get fileTransfer;

  /// 首页侧边导航与设置页的应用设置入口标签 / Label for the app settings entry in the home sidebar and settings page.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get appSettings;

  /// 设置页中的偏好分区名称，包含历史弹窗等选项 / Settings section name for preference options such as history popup behavior.
  ///
  /// In en, this message translates to:
  /// **'Preference'**
  String get preference;

  /// 偏好设置项标题，选择历史记录弹窗的显示位置 / Preference setting title for choosing where the history popup appears.
  ///
  /// In en, this message translates to:
  /// **'History Popup Position'**
  String get preferenceSettingsRecordsDialogLocation;

  /// 偏好设置项标题，开启后记住上次历史弹窗尺寸 / Preference setting title that remembers the last history popup size.
  ///
  /// In en, this message translates to:
  /// **'Records Dialog Size'**
  String get preferenceSettingsRecordsDialogSize;

  /// 偏好设置项标题，控制弹窗失去焦点时自动关闭 / Preference setting title for dismissing popups when they lose focus.
  ///
  /// In en, this message translates to:
  /// **'Auto-dismiss popups'**
  String get preferenceSettingsAutoClosePopupOnBlurTitle;

  /// 自动关闭弹窗偏好项的说明文字 / Description text for the auto-dismiss popups preference item.
  ///
  /// In en, this message translates to:
  /// **'Dismisses popups when they lose focus.'**
  String get preferenceSettingsAutoClosePopupOnBlurDesc;

  /// 文件浏览器当前路径的前缀，也用于偏好项当前值前缀 / Prefix for the current path in the file browser and the current value in preference items.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// 历史弹窗位置选项，表示跟随鼠标位置显示 / History popup position option that places the popup near the cursor.
  ///
  /// In en, this message translates to:
  /// **'Follow Cursor'**
  String get followMousePos;

  /// 历史弹窗位置选项，表示记住上次弹窗位置 / History popup position option that reuses the last popup position.
  ///
  /// In en, this message translates to:
  /// **'Remember last position'**
  String get rememberLastPos;

  /// Android 偏好设置项标题，控制应用是否显示在最近任务中 / Android preference title controlling whether the app appears in recent tasks.
  ///
  /// In en, this message translates to:
  /// **'Show in Recent Tasks'**
  String get showOnRecentTasks;

  /// 最近任务显示开关的说明，关闭后从最近任务中隐藏应用 / Description for the recent-tasks switch, hiding the app from recent tasks when off.
  ///
  /// In en, this message translates to:
  /// **'When off, hide the app from recent tasks.'**
  String get showOnRecentTasksDesc;

  /// 设备页小屏上的入口按钮，打开本机 IP 信息弹窗 / Button on the compact device page opening the local IP info dialog.
  ///
  /// In en, this message translates to:
  /// **'Show Local IP Address'**
  String get showLocalIpAddress;

  /// 本机 IP 信息弹窗的标题，展示网卡地址与连接二维码 / Title of the local IP info dialog showing interface addresses and a QR code.
  ///
  /// In en, this message translates to:
  /// **'Local IP Info'**
  String get localIpAddress;

  /// Android 设置项标题，息屏一段时间后自动断开同步连接 / Android setting title to disconnect sync after the screen stays off.
  ///
  /// In en, this message translates to:
  /// **'Screen-off Auto Disconnect'**
  String get syncAutoCloseSettingTitle;

  /// 息屏自动断开同步开关的说明，关闭后可保持后台连接 / Description for the screen-off auto-disconnect switch; keep it off to stay connected in the background.
  ///
  /// In en, this message translates to:
  /// **'Disconnect sync after the screen stays off for 2-10 minutes. Leave this off to keep background connections.'**
  String get syncAutoCloseSettingDesc;

  /// 服务器配置弹窗中的扫码按钮提示，扫描二维码导入配置 / Tooltip for the scan button in server config dialogs to import settings via QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan QRCode'**
  String get scan;

  /// 服务器配置弹窗扫码时相机权限缺失的提示 / Message in server config dialogs when camera permission is missing for scanning.
  ///
  /// In en, this message translates to:
  /// **'Please grant camera permission'**
  String get noCameraPermission;

  /// 同步设置与预览页中相册权限缺失的提示 / Message shown when photo library permission is missing in sync settings and preview.
  ///
  /// In en, this message translates to:
  /// **'Please grant photo permission'**
  String get noPhotoPermission;

  /// 通知权限缺失时提示用户授权 / Dialog prompting the user to grant notification permission.
  ///
  /// In en, this message translates to:
  /// **'Please grant notification permission'**
  String get noNotificationPermission;

  /// iOS 权限设置页的相册权限项标题 / Title of the photo permission item on the iOS permission settings page.
  ///
  /// In en, this message translates to:
  /// **'Photo Permission'**
  String get permissionSettingsIOSPhotosTitle;

  /// iOS 相册权限项的说明，缺少权限将无法保存图片 / Description for the iOS photo permission item; images cannot be saved without it.
  ///
  /// In en, this message translates to:
  /// **'Without this permission, images cannot be saved to Photos.'**
  String get permissionSettingsIOSPhotosDesc;

  /// 扫码连接设备的页面标题，引导扫描连接二维码 / Page title for scanning a QR code to connect a device.
  ///
  /// In en, this message translates to:
  /// **'Scan to Connect'**
  String get qrCodeScannerPageTitle;

  /// 扫描结果不是有效连接二维码时的错误提示 / Error toast when the scanned code is not a valid ClipShare connection QR code.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a ClipShare connection QR code. Please check.'**
  String get qrCodeScanError;

  /// 添加设备弹窗中连接过程的加载与按钮文案 / Loading and button text in the add-device dialog while connecting.
  ///
  /// In en, this message translates to:
  /// **'Attempting to connect'**
  String get attemptingToConnect;

  /// 设置中转页中展示中转服务状态卡片的标题 / Title of the card on the forward settings page showing server status.
  ///
  /// In en, this message translates to:
  /// **'Forward Status'**
  String get forwardServerStatus;

  /// 中转服务器状态为已连接时的显示文案 / Status text shown when the forward server is connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// 设备卡片与详情抽屉中的已断开状态文案 / Status label on device cards and detail drawer for a disconnected device.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// 中转服务器启动时的初始化状态文案 / Status text shown while the forward server initializes.
  ///
  /// In en, this message translates to:
  /// **'Initializing'**
  String get initializing;

  /// 设备卡片与详情抽屉中的连接中状态文案 / Status label on device cards and detail drawer while the device is connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// 添加设备弹窗中的中转模式开关标签 / Toggle label in the add-device dialog for connecting through the forward server.
  ///
  /// In en, this message translates to:
  /// **'Forward Mode'**
  String get forwardMode;

  /// 添加设备弹窗与设备详情中的设备 ID 字段标签 / Field label for the device ID in the add-device dialog and device details.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get deviceId;

  /// 添加设备时因未连接中转服务器而弹出的提示 / Toast in the add-device flow when the forward server is not connected.
  ///
  /// In en, this message translates to:
  /// **'Not connected to the forward server'**
  String get forwardServerNotConnected;

  /// 设置分区名称，进入数据清理功能 / Settings section name leading to the data cleanup feature.
  ///
  /// In en, this message translates to:
  /// **'Clean Data'**
  String get dataCleanup;

  /// Android 同步设置项标题，截图后自动复制图片 / Android sync setting title to auto-copy screenshots after capture.
  ///
  /// In en, this message translates to:
  /// **'Auto-copy Screenshots'**
  String get syncSettingsAutoCopyScreenShotTitle;

  /// 自动复制截图开关的说明，提示部分系统在后台复制可能有延迟 / Description for the auto-copy-screenshot switch, noting possible background delays on some systems.
  ///
  /// In en, this message translates to:
  /// **'Background copy may be delayed on some systems.'**
  String get syncSettingsAutoCopyScreenShotDesc;

  /// 偏好设置项标题，快捷栏浮层宽度自适应 / Preference setting title for adaptive quick bar overlay width.
  ///
  /// In en, this message translates to:
  /// **'Auto Quick Bar Width'**
  String get quickBarOverlayAutoWidth;

  /// 快捷栏浮层宽度自适应开关的说明，放不下时收缩避免出现半截 / Description for the adaptive quick bar width switch: shrink the overlay when items overflow to avoid clipped items.
  ///
  /// In en, this message translates to:
  /// **'Shrink the compact quick bar overlay when items overflow to avoid clipped items.'**
  String get quickBarOverlayAutoWidthDesc;

  /// 数据清理页过滤器卡片的标题 / Section title of the filter card on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// 数据清理自动清理配置中星期选择器的周一选项 / Monday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// 数据清理自动清理配置中星期选择器的周二选项 / Tuesday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// 数据清理自动清理配置中星期选择器的周三选项 / Wednesday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// 数据清理自动清理配置中星期选择器的周四选项 / Thursday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// 数据清理自动清理配置中星期选择器的周五选项 / Friday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// 数据清理自动清理配置中星期选择器的周六选项 / Saturday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// 数据清理自动清理配置中星期选择器的周日选项 / Sunday option in the auto-clean weekday selector.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// Android 通知栏中剪贴板监听服务异常通知的标题 / Title of the clipboard service error notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get defaultClipboardServerNotificationCfgErrorTitle;

  /// Android 剪贴板服务错误通知正文的前缀，为空表示不加前缀 / Prefix for the Android clipboard service error notification body; empty means no prefix.
  ///
  /// In en, this message translates to:
  /// **''**
  String get defaultClipboardServerNotificationCfgErrorTextPrefix;

  /// Android 通知栏中剪贴板监听停止通知的标题，显示为警告 / Title of the clipboard listening stopped notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get defaultClipboardServerNotificationCfgStopListeningTitle;

  /// 剪贴板监听已停止时通知的正文 / Body of the notification shown when clipboard listening stops.
  ///
  /// In en, this message translates to:
  /// **'Clipboard listening stopped'**
  String get defaultClipboardServerNotificationCfgStopListeningText;

  /// Android 通知栏中剪贴板服务运行通知的标题 / Title of the clipboard service running notification in the Android notification shade.
  ///
  /// In en, this message translates to:
  /// **'Service is running'**
  String get defaultClipboardServerNotificationCfgRunningTitle;

  /// 剪贴板服务运行通知的正文，标明当前为 Shizuku 模式 / Body of the clipboard service notification indicating Shizuku mode.
  ///
  /// In en, this message translates to:
  /// **'Shizuku mode is active'**
  String get defaultClipboardServerNotificationCfgShizukuRunningText;

  /// 剪贴板服务运行通知的正文，标明当前为 Root 模式 / Body of the clipboard service notification indicating Root mode.
  ///
  /// In en, this message translates to:
  /// **'Root mode is active'**
  String get defaultClipboardServerNotificationCfgRootRunningText;

  /// Shizuku 断开时 Android 通知栏通知的标题 / Title of the Android notification shown when Shizuku disconnects.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get defaultClipboardServerNotificationCfgShizukuDisconnectedTitle;

  /// Shizuku 断开时通知的正文，提示检查运行状态 / Body of the notification when Shizuku disconnects, prompting to check its status.
  ///
  /// In en, this message translates to:
  /// **'Shizuku disconnected. Check its status.'**
  String get defaultClipboardServerNotificationCfgShizukuDisconnectedText;

  /// 等待剪贴板服务启动时 Android 通知栏通知的标题 / Title of the Android notification while waiting for the clipboard service to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Service'**
  String get defaultClipboardServerNotificationCfgWaitingRunningTitle;

  /// 等待剪贴板服务启动时通知的正文 / Body of the notification while waiting for the clipboard service to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting for service to start'**
  String get defaultClipboardServerNotificationCfgWaitingRunningText;

  /// 主页开始发送文件后的成功提示，引导查看进度 / Success toast on the home page after a file transfer starts, pointing to the progress.
  ///
  /// In en, this message translates to:
  /// **'File transfer started. Check the send progress.'**
  String get startSendFileToast;

  /// 文件浏览器中文件夹名称标签，也用于发送列表的文件夹类型 / Label for the folder name field in the file browser and folder type in the send list.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// 文件传输发送列表中移除文件的按钮提示 / Tooltip for the remove button in the file transfer pending list.
  ///
  /// In en, this message translates to:
  /// **'Remove from pending list'**
  String get removeFromPendingList;

  /// 状态栏在线设备弹层与文件传输设备选择列表的分组标题 / Section heading for online devices in the status bar popover and file transfer device picker.
  ///
  /// In en, this message translates to:
  /// **'Online devices'**
  String get onlineDevices;

  /// 宽屏状态栏设备行中的协议标识，表示该设备通过中转同步 / Protocol badge in the wide status bar device row for a device connected via forward sync.
  ///
  /// In en, this message translates to:
  /// **'Relay sync'**
  String get deviceProtocolRelay;

  /// 宽屏状态栏设备行中的协议标识，表示该设备使用 WebDAV 存储 / Protocol badge in the wide status bar device row for a WebDAV storage device.
  ///
  /// In en, this message translates to:
  /// **'WebDAV'**
  String get deviceProtocolWebdav;

  /// 宽屏状态栏设备行中的协议标识，表示该设备使用 S3 存储 / Protocol badge in the wide status bar device row for an S3 storage device.
  ///
  /// In en, this message translates to:
  /// **'S3 storage'**
  String get deviceProtocolS3;

  /// 宽屏状态栏设备弹出层底部的入口按钮，用于打开设备管理 / Entry button at the bottom of the wide status bar device popover that opens device management.
  ///
  /// In en, this message translates to:
  /// **'Manage devices'**
  String get manageDevices;

  /// 无在线设备时的空状态提示，出现在设备弹层与设备选择器 / Empty-state text shown when no devices are online, in the status popover and device selector.
  ///
  /// In en, this message translates to:
  /// **'No online devices'**
  String get noOnlineDevices;

  /// 待发送文件列表的标题 / Title of the pending files list.
  ///
  /// In en, this message translates to:
  /// **'Pending files'**
  String get pendingFiles;

  /// 清除待发送文件列表按钮的悬浮提示 / Tooltip for the button that clears the pending files list.
  ///
  /// In en, this message translates to:
  /// **'Clear pending list'**
  String get clearPendingFiles;

  /// 待发送文件列表的计数说明，{len} 为文件总数 / Count line in the pending files list; {len} is the total number of files.
  ///
  /// In en, this message translates to:
  /// **'{len} files total'**
  String pendingFileLen(String len);

  /// 从系统文件选择器添加文件的入口标签，用于空状态与提示 / Label for adding files through the system file picker.
  ///
  /// In en, this message translates to:
  /// **'Add Files'**
  String get addFilesFromSystem;

  /// 首页悬浮按钮的悬浮提示，用于打开待发送文件面板 / Tooltip on the home floating button that opens the pending files panel.
  ///
  /// In en, this message translates to:
  /// **'View Pending Files'**
  String get viewPendingFiles;

  /// 发送待发送文件的操作标签，出现在首页发送按钮与传输弹层 / Action label for sending pending files, on the home send button and transfers popover.
  ///
  /// In en, this message translates to:
  /// **'Send Files'**
  String get sendFiles;

  /// 发送文件窗口中接收设备选择区的区头 / Section header for choosing recipient devices in the send window.
  ///
  /// In en, this message translates to:
  /// **'Send to'**
  String get sendTo;

  /// 发送文件窗口中待发送文件区的区头，{count} 为文件数 / Section header of the pending file area in the send window; {count} is the number of files.
  ///
  /// In en, this message translates to:
  /// **'Pending files ({count})'**
  String sendPendingCount(String count);

  /// 发送文件窗口中把待发文件加入发送队列的主操作按钮 / Primary action button in the send window that queues the pending files.
  ///
  /// In en, this message translates to:
  /// **'Add to Send Queue'**
  String get joinSendQueue;

  /// 发送文件窗口中打开系统文件选择器的按钮 / Button in the send window that opens the system file picker.
  ///
  /// In en, this message translates to:
  /// **'Choose from device'**
  String get chooseFromLocal;

  /// 发送文件窗口中拖入文件时提示层的标题 / Title of the overlay shown while files are dragged over the send window.
  ///
  /// In en, this message translates to:
  /// **'Drop to send'**
  String get dropToSend;

  /// 发送文件窗口拖入提示层的副标题 / Subtitle of the overlay shown while files are dragged over the send window.
  ///
  /// In en, this message translates to:
  /// **'Multiple files at once'**
  String get dropMultipleHint;

  /// 备份或同步设置中所选目录不可写时的提示弹窗 / Dialog tip shown when the directory chosen in backup or sync settings is not writable.
  ///
  /// In en, this message translates to:
  /// **'The selected location is not writable. Choose another one.'**
  String get unWriteablePathTips;

  /// 剪贴板监听方式设置项的标题 / Title of the clipboard detection mode setting.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Detection Mode'**
  String get clipboardListeningWay;

  /// 剪贴板监听方式设置项旁的说明提示入口 / Info hint entry next to the clipboard detection mode setting.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get clipboardListeningWayTips;

  /// 剪贴板监听方式选项，表示使用系统隐藏 API 检测 / Clipboard detection mode option using hidden system APIs.
  ///
  /// In en, this message translates to:
  /// **'Hidden API'**
  String get clipboardListeningWithSystemHiddenApi;

  /// 剪贴板监听方式选项，表示通过系统日志检测 / Clipboard detection mode option that relies on system logs.
  ///
  /// In en, this message translates to:
  /// **'System Logs'**
  String get clipboardListeningWithSystemLogs;

  /// 剪贴板监听方式说明弹窗正文，解释两种模式的适用性与限制 / Explanation dialog for clipboard detection modes, covering compatibility limits.
  ///
  /// In en, this message translates to:
  /// **'Two detection modes are available, but your device may not support both. The default uses system logs, which may not work on some devices.\n\nFor example, system log detection does not work on OriginOS. Choose the mode that fits your device.'**
  String get clipboardListeningWayTipsDetail;

  /// 切换剪贴板监听模式前的确认弹窗，{way} 为目标模式名称 / Confirmation dialog before switching clipboard listening mode; {way} is the target mode name.
  ///
  /// In en, this message translates to:
  /// **'Switch detection mode?\n\nNew mode: {way}'**
  String clipboardListeningWayToggleConfirmContent(String way);

  /// 偏好设置中“相同快捷键关闭弹窗”开关的标题 / Title of the preference toggle that closes the popup with the same hotkey.
  ///
  /// In en, this message translates to:
  /// **'Hotkey Toggles Popup'**
  String get closeOnSameHotKeyTitle;

  /// 快捷键开关的说明，启用后同一快捷键可打开和关闭弹窗 / Description for the hotkey switch: one hotkey both opens and closes the popup.
  ///
  /// In en, this message translates to:
  /// **'Use the popup hotkey to both open and close it.'**
  String get closeOnSameHotKeyDesc;

  /// 历史弹窗粘贴触发行为的设置项标题 / Title of the setting for the history popup paste trigger.
  ///
  /// In en, this message translates to:
  /// **'History popup paste trigger'**
  String get clickToPasteTitle;

  /// 该设置项的当前状态说明，表示单击即粘贴 / Description of the setting showing single-click currently pastes.
  ///
  /// In en, this message translates to:
  /// **'Current: single-click'**
  String get clickToPasteDescSingle;

  /// 该设置项的当前状态说明，表示双击才粘贴 / Description of the setting showing double-click currently pastes.
  ///
  /// In en, this message translates to:
  /// **'Current: double-click'**
  String get clickToPasteDescDouble;

  /// 历史预览页的按钮，将内容保存到本机 / History preview page button that saves the content to the local device.
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get saveToLocal;

  /// 历史预览页的按钮，用其它应用打开内容 / History preview page action that opens the content with another app.
  ///
  /// In en, this message translates to:
  /// **'Open with Other Apps'**
  String get openWithOtherApplications;

  /// 设备发现设置中“屏幕亮起时发现设备”开关的标题 / Title of the discovery toggle that scans for devices when the screen turns on.
  ///
  /// In en, this message translates to:
  /// **'Discover Devices on Wake'**
  String get enableAutoSyncOnScreenOpenedTitle;

  /// 亮屏自动同步开关的说明，提示息屏时切换网络可能无法自动重连 / Description for the screen-on auto-sync switch, noting reconnection may fail when the network changes while the screen is off.
  ///
  /// In en, this message translates to:
  /// **'Scan for devices when the screen turns on. If screen-off auto-disconnect is on, network switches while off may not reconnect.'**
  String get enableAutoSyncOnScreenOpenedDesc;

  /// 状态栏中的设备发现状态文字，表示正在连接已配对设备 / Discovery status text in the status bar while connecting to paired devices.
  ///
  /// In en, this message translates to:
  /// **'Connecting paired devices'**
  String get deviceDiscoveryStatusViaPaired;

  /// 历史页导出为 Excel 的按钮悬浮提示与操作名 / History page tooltip and action label for exporting records to Excel.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel'**
  String get export2Excel;

  /// 历史记录导出 Excel 的默认文件名 / Default file name for the exported history Excel file.
  ///
  /// In en, this message translates to:
  /// **'HistoryRecordsExport.xlsx'**
  String get export2ExcelFileName;

  /// 导出历史记录前的确认弹窗正文，说明按当前筛选导出 / Confirmation dialog before exporting history, noting that the current filters apply.
  ///
  /// In en, this message translates to:
  /// **'Export using the current filters?\nFile sync records will not be exported.'**
  String get historyOutputTips;

  /// 备份或历史导出进行中的加载提示 / Loading text shown while an export is running, in backups and history export.
  ///
  /// In en, this message translates to:
  /// **'Exporting...'**
  String get exporting;

  /// 历史卡片与详情抽屉中修改记录内容的操作标签 / Action label for editing record content in history cards and the detail drawer.
  ///
  /// In en, this message translates to:
  /// **'Modify Content'**
  String get modifyContent;

  /// 保存修改内容前的确认弹窗正文 / Confirmation dialog text before saving edited record content.
  ///
  /// In en, this message translates to:
  /// **'Confirm the update content?'**
  String get confirmModifyContent;

  /// 离开规则详情或脚本模块详情页时的未保存确认 / Confirmation when leaving the rule or script detail page with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Leave this page?'**
  String get unsavedTips;

  /// 完成状态与操作成功的通用文案，用于权限引导按钮和日志生成成功提示 / Generic completion label, used for the authorized guide button and the log generation success toast.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// 下载弹窗的标题与下载按钮文案 / Title of the download dialog and label of its download button.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// 下载进行中的弹窗标题与加载遮罩文案 / Dialog title and loading label shown while a download is in progress.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// 设备断开连接时的系统通知正文，{devName} 为设备名称 / System notification text when a device disconnects; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Device {devName} disconnected'**
  String devDisconnectNotifyContent(String devName);

  /// 设备连接成功时的系统通知正文，{devName} 为设备名称 / System notification text when a device connects; {devName} is the device name.
  ///
  /// In en, this message translates to:
  /// **'Device {devName} connected'**
  String devConnectedNotifyContent(String devName);

  /// 设置页中剪贴板设置分组的名称 / Name of the clipboard settings group in the settings page.
  ///
  /// In en, this message translates to:
  /// **'Clipboard'**
  String get clipboardSettingsGroupName;

  /// 热键设置中“接管 Win+V”开关的标题 / Title of the hotkey setting that takes over Win+V.
  ///
  /// In en, this message translates to:
  /// **'Take Over Win+V'**
  String get clipboardSettingsTakeOverWinVTitle;

  /// 接管 Win+V 开关的说明，启用后用 Win+V 唤起历史弹窗 / Description for the Win+V takeover switch; Win+V opens the history popup when enabled.
  ///
  /// In en, this message translates to:
  /// **'Use Win+V to open the history popup.'**
  String get clipboardSettingsTakeOverWinVDesc;

  /// 开启接管 Win+V 前的确认弹窗正文，说明会修改系统热键并重启资源管理器 / Confirmation before taking over Win+V, noting the system hotkey change and Explorer restart.
  ///
  /// In en, this message translates to:
  /// **'Taking over Win+V changes the current user\'\'s system hotkey setting and restarts Explorer so it takes effect immediately. Continue?'**
  String get clipboardSettingsTakeOverWinVDialogContent;

  /// 热键设置中“程序退出自动恢复”开关的标题 / Title of the hotkey setting that restores Win+V on app exit.
  ///
  /// In en, this message translates to:
  /// **'Restore on App Exit'**
  String get clipboardSettingsRestoreWinVOnExitTitle;

  /// 退出时恢复 Win+V 开关的说明，程序退出或卸载时自动恢复系统快捷键 / Description for the restore-Win+V switch, restoring the system shortcut on exit or uninstall.
  ///
  /// In en, this message translates to:
  /// **'Automatically restore Win+V when the app exits or is uninstalled.'**
  String get clipboardSettingsRestoreWinVOnExitDesc;

  /// 剪贴板设置中“记录剪贴板内容来源”开关的标题 / Title of the clipboard setting that records the clipboard source.
  ///
  /// In en, this message translates to:
  /// **'Record Clipboard Source'**
  String get clipboardSettingsSourceRecordTitle;

  /// 来源记录开关的 Android 专属说明，表示需要无障碍服务 / Android-only description under the source recording toggle, requiring Accessibility.
  ///
  /// In en, this message translates to:
  /// **'Requires Accessibility to help identify the source.'**
  String get clipboardSettingsSourceRecordAndroidDesc;

  /// 权限设置页中无障碍权限项的标题 / Title of the Accessibility permission item in permission settings.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get permissionSettingsAccessibilityTitle;

  /// 无障碍权限项的说明，用于辅助识别剪贴板来源 / Description of the Accessibility permission item, used to help detect clipboard sources.
  ///
  /// In en, this message translates to:
  /// **'Enable this to help detect clipboard sources.'**
  String get permissionSettingsAccessibilityDesc;

  /// 未授权无障碍却开启来源记录时的提示弹窗，询问是否授权 / Dialog asking to grant Accessibility when source recording is enabled without it.
  ///
  /// In en, this message translates to:
  /// **'Accessibility is off, so manual copy sources cannot be detected. Grant Accessibility access now?'**
  String get noAccessibilityPermTips;

  /// 记录来源应用图标加载失败时的提示，{appName} 为应用名称 / Toast when a source app icon fails to load; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'Failed to load app icon ({appName})'**
  String appIconLoadError(String appName);

  /// 来源记录开关旁的说明提示入口 / Info hint entry next to the source recording toggle.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get clipboardSettingsSourceRecordTitleTooltip;

  /// 来源记录说明弹窗正文，解释依赖无障碍且可能误判 / Explanation dialog for source recording, noting the Accessibility dependency and possible misattribution.
  ///
  /// In en, this message translates to:
  /// **'Source detection uses Accessibility to identify the current app.\n\nDetection is not always accurate. Background copies and other cases may be attributed to the wrong app.'**
  String get clipboardSettingsSourceRecordDialogContent;

  /// 记录来源的通用标签，用于导出表头与应用图标说明 / Generic label for record source, used as the export column header and app icon label.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// 历史记录来源栏清除来源按钮的悬浮提示 / Tooltip for the button that clears a record's source app.
  ///
  /// In en, this message translates to:
  /// **'Clear source'**
  String get clearSource;

  /// 清除单条记录来源信息前的确认弹窗正文 / Confirmation dialog before clearing a record's source info.
  ///
  /// In en, this message translates to:
  /// **'Clear the source info for this record?'**
  String get clearSourceConfirmText;

  /// 清除操作成功后的通用提示 / Generic success toast after a clear operation.
  ///
  /// In en, this message translates to:
  /// **'Cleared successfully'**
  String get clearSuccess;

  /// 清除记录来源失败时的警告提示 / Warning toast when clearing record source fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear'**
  String get clearFailed;

  /// 通知设置中“设备断开时通知”开关的标题 / Toggle title in notification settings for device disconnect alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify when a device disconnects'**
  String get preferenceSettingsDevDisconnNotification;

  /// 通知设置中“设备连接时通知”开关的标题 / Toggle title in notification settings for device connect alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify when a device connects'**
  String get preferenceSettingsDevConnNotification;

  /// 通知设置中“接收文件后通知”开关的标题 / Toggle title in notification settings for received-file alerts.
  ///
  /// In en, this message translates to:
  /// **'Notify after receiving files'**
  String get preferenceSettingsNotifyOnReceivedFile;

  /// 接收文件通知开关的说明，点击通知可打开文件 / Description for the received-file notification switch; tapping the notification opens the file.
  ///
  /// In en, this message translates to:
  /// **'Click notification to open file'**
  String get preferenceSettingsNotifyOnReceivedFileDesc;

  /// 收到文件时系统通知的正文 / Body text of the system notification shown when a file is received.
  ///
  /// In en, this message translates to:
  /// **'File received'**
  String get receivedFileNotifyContent;

  /// 文件传输任务的等待中状态文字 / Status label for a transfer waiting to start.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waitingTransfer;

  /// 文件传输任务的已取消状态文字 / Status label for a canceled transfer.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get transferCanceled;

  /// 清除失败与已取消传输记录的按钮标签 / Button label that clears failed and canceled transfer records.
  ///
  /// In en, this message translates to:
  /// **'Clear failed & canceled'**
  String get clearFailedTransfers;

  /// 通知类型的历史记录标签与设置分区名，也用于自动生成的规则名称 / Label for notification-type records and the notification settings section, also used in generated rule names.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// 关于页中“数据库版本”信息项的标题 / Title of the database version item on the About page.
  ///
  /// In en, this message translates to:
  /// **'Database Version'**
  String get aboutPageDatabaseVersionItemName;

  /// 应用更新弹窗中的新版本提示，后接版本号 / App update dialog text announcing a new version, followed by the version number.
  ///
  /// In en, this message translates to:
  /// **'New version available'**
  String get newVersionAvailable;

  /// 热键设置中“显示主窗口”动作的标题 / Title of the hotkey action that shows the main window.
  ///
  /// In en, this message translates to:
  /// **'Show Main Window'**
  String get showMainWindow;

  /// 热键设置中“退出程序”动作的标题 / Title of the hotkey action that exits the app.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitApp;

  /// 通过快捷键退出程序时的提示，{appName} 为应用名称 / Message shown when exiting via a hotkey; {appName} is the app name.
  ///
  /// In en, this message translates to:
  /// **'Exiting {appName} via hotkey'**
  String exitAppViaHotKey(String appName);

  /// 清除某个快捷键前的确认弹窗正文 / Confirmation dialog before clearing a hotkey.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear this shortcut key?'**
  String get clearHotKeyConfirm;

  /// 快捷键编辑器的输入提示，表示需按下组合键 / Input hint in the hotkey editor asking the user to press a key combination.
  ///
  /// In en, this message translates to:
  /// **'Press a hotkey'**
  String get pleaseEnterHotKey;

  /// 设备菜单中与该设备同步数据的操作标签 / Menu action label that syncs data with the device.
  ///
  /// In en, this message translates to:
  /// **'Sync Data'**
  String get syncData;

  /// 同步设置中“自动同步缺失数据”开关的标题 / Title of the sync setting toggle that auto-syncs missing data.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync Missing Data'**
  String get syncSettingsAutoSyncMissingDataTitle;

  /// 同步设置页自动同步开关的说明，解释设备重连后补齐离线期间的数据 / Description under the auto-sync setting in the sync settings page, explaining catch-up of data missed while offline.
  ///
  /// In en, this message translates to:
  /// **'After a device reconnects, sync data missed while it was offline.'**
  String get syncSettingsAutoSyncMissingDataDesc;

  /// 设备页触发同步后的成功提示，表示正在同步数据 / Device page toast confirming that data synchronization has started.
  ///
  /// In en, this message translates to:
  /// **'Syncing data'**
  String get syncingData;

  /// 规则匹配结果与导出表格中表示剪贴板内容的标签 / Label for the clipboard content in rule match results and exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// 历史详情抽屉与导出表格中表示记录时间的标签 / Label for the record time in the history detail drawer and exported sheets.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// 记录详情中按字数统计时显示的字数标签 / Label in record details showing the word count for text records.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get wordCount;

  /// 历史详情抽屉中非文本记录的大小标签，与字数标签互斥显示 / Size label for non-text records in the history detail drawer, shown instead of word count.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get contentSize;

  /// 历史记录导出表格的表头，表示记录类型 / Header for the record type column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// 历史详情抽屉与导出表格中表示来源设备的标签 / Label for the source device in the history detail drawer and exported sheets.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// 历史记录导出表格的表头，表示记录是否置顶 / Header of the pinned column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Is Pinned'**
  String get isPinned;

  /// 历史记录导出表格的表头，表示内容长度 / Header of the content length column in exported history sheets.
  ///
  /// In en, this message translates to:
  /// **'Content Length'**
  String get contentLength;

  /// 规则匹配成功结果中表示匹配标题的标签 / Label for the matched title in rule match results.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// 通知设置页开关标题，控制是否显示已连接移动端设备的通知 / Title of the toggle in notification settings that shows notifications from connected mobile devices.
  ///
  /// In en, this message translates to:
  /// **'Mobile Device Notifications'**
  String get preferenceSettingsShowMobileNotificationTitle;

  /// 移动端通知开关的说明，提示需在源设备先开启通知记录 / Description under the mobile notification toggle, noting that notification recording must be enabled on the source device.
  ///
  /// In en, this message translates to:
  /// **'Show connected mobile notifications here. Enable source-device history first.'**
  String get preferenceSettingsShowMobileNotificationDesc;

  /// 权限设置页通知历史权限项的标题 / Title of the notification history permission entry in permission settings.
  ///
  /// In en, this message translates to:
  /// **'Notification History Access'**
  String get permissionSettingsNotificationRecordTitle;

  /// 通知历史权限的说明，提示该权限可能阻止应用进程完全退出 / Description for the notification history permission, warning that it may keep the app process from fully stopping.
  ///
  /// In en, this message translates to:
  /// **'Records notification history. On some devices it may keep the app from fully stopping; revoke it before stopping the app.'**
  String get permissionSettingsNotificationRecordDesc;

  /// 通知记录已开启但通知历史访问权限缺失时的引导弹窗文案 / Prompt shown when notification recording is enabled but notification history access is missing.
  ///
  /// In en, this message translates to:
  /// **'Notification History access is missing, so notification history cannot be recorded.'**
  String get noNotificationRecordPermTips;

  /// 通知设置页开关标题，用于开启通知历史记录 / Title of the toggle in notification settings that records notification history.
  ///
  /// In en, this message translates to:
  /// **'Record Notification History'**
  String get recordNotification;

  /// 日志设置页崩溃日志自动上传开关的标题 / Title of the crash log auto-upload toggle in log settings.
  ///
  /// In en, this message translates to:
  /// **'Auto-upload Crash Logs'**
  String get logSettingsAutoUploadCrashLogTitle;

  /// 崩溃日志自动上传开关的说明，说明其用于分析崩溃问题 / Description under the crash log auto-upload toggle, explaining it helps analyze crashes.
  ///
  /// In en, this message translates to:
  /// **'Upload crash logs after an app crash to help developers analyze issues.'**
  String get logSettingsAutoUploadCrashLogDesc;

  /// 崩溃日志上传开关的帮助提示，说明使用 ACRA 且仅上传分析所需数据 / Help tip for the crash log upload toggle; ACRA uploads only data needed for analysis.
  ///
  /// In en, this message translates to:
  /// **'Uses ACRA to upload only the data needed for analysis, including the crash stack trace. Logs may be uploaded the next time the app starts.'**
  String get logSettingsAutoUploadCrashLogTips;

  /// 设置页备份与恢复分组的名称 / Name of the backup and restore group in settings.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupRestore;

  /// 备份设置卡片的标题与备份类型选项 / Title of the backup setting card and the backup option.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// 恢复设置卡片的标题与恢复类型选项 / Title of the restore setting card and the restore option.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// 备份设置卡片的说明，说明导出备份文件供后续恢复 / Description of the backup setting card, explaining export of a backup file for later restore.
  ///
  /// In en, this message translates to:
  /// **'Export a backup file for restoring the database later.'**
  String get backupSettingDesc;

  /// 恢复设置卡片的说明，说明从备份文件恢复数据 / Description of the restore setting card, explaining restoring data from a backup file.
  ///
  /// In en, this message translates to:
  /// **'Restore data from a backup file.'**
  String get restoreSettingDesc;

  /// 备份卡片上的按钮文字，点击开始执行备份 / Button label on the backup card that starts the backup.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startUp;

  /// 备份或恢复操作被用户取消后的提示 / Toast shown when the user cancels a backup or restore operation.
  ///
  /// In en, this message translates to:
  /// **'User cancelled'**
  String get userCancelled;

  /// 备份过程被取消时显示的警示提示 / Warning toast shown when a running backup is cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// 备份导出或上传失败时的提示，引导查看日志 / Tip shown when backup export or upload fails, pointing the user to logs.
  ///
  /// In en, this message translates to:
  /// **'Export failed, see logs for details'**
  String get exportFailedAndViewLogs;

  /// 备份导出成功后的提示 / Tip shown after a backup is exported successfully.
  ///
  /// In en, this message translates to:
  /// **'Export succeeded'**
  String get exportSuccess;

  /// 恢复导入进度弹窗中显示的加载文字 / Loading text shown in the progress dialog while importing a backup.
  ///
  /// In en, this message translates to:
  /// **'Importing'**
  String get importing;

  /// 恢复导入失败时弹窗的标题 / Title of the dialog shown when restoring from a backup fails.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// 恢复导入成功时弹窗的标题 / Title of the dialog shown after a backup is imported successfully.
  ///
  /// In en, this message translates to:
  /// **'Import succeeded'**
  String get importSuccess;

  /// 导入成功后弹窗的正文，提示手动重启应用以加载新数据 / Body of the dialog after a successful import, asking the user to restart the app to load new data.
  ///
  /// In en, this message translates to:
  /// **'Please restart the app manually to load the latest data and configuration'**
  String get restoreRestartPrompt;

  /// 通用加载弹窗的加载文字与无障碍标签 / Loading text and accessibility label used by the generic loading dialog.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// 分词页面处理中的加载提示文字 / Loading text shown on the word segmentation page while processing.
  ///
  /// In en, this message translates to:
  /// **'Segmenting'**
  String get segmenting;

  /// 语言选择项，表示跟随系统自动选择语言 / Language option meaning automatic selection based on the system language.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// 同步设置页存储路径项的提示，说明双击可打开路径 / Tooltip in the sync settings page noting that double-clicking the path opens it.
  ///
  /// In en, this message translates to:
  /// **'Double-click to open path'**
  String get doubleClick2OpenPath;

  /// 关于页开发者工具按钮与设置搜索项的文案，打开数据库编辑器并作为其页面标题 / Tooltip for the developer button on the about page and its search entry; also the database editor page title.
  ///
  /// In en, this message translates to:
  /// **'Edit Database'**
  String get editDb;

  /// 数据库编辑器 SQL 输入框的占位提示 / Placeholder hint in the SQL input field of the database editor.
  ///
  /// In en, this message translates to:
  /// **'Enter SQL here...'**
  String get enterSQLHere;

  /// 数据库编辑器表名快捷输入行的说明文字 / Caption above the optional table name chips in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Optional table names:'**
  String get optionalTables;

  /// 数据库编辑器执行按钮的文字与悬停提示 / Label and tooltip of the execute button in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Execute SQL'**
  String get execSQL;

  /// 执行无 LIMIT 的 SELECT 语句前的确认提示，提醒结果过多可能卡顿 / Confirmation prompt before running a SELECT without LIMIT, warning of possible performance issues.
  ///
  /// In en, this message translates to:
  /// **'This appears to be a SELECT statement without LIMIT clause. Large result sets may cause performance issues. Continue anyway?'**
  String get execSQLNoLimitTips;

  /// 数据库编辑器 limit 检测开关按钮的提示 / Tooltip for the toggle that enables or disables query LIMIT detection.
  ///
  /// In en, this message translates to:
  /// **'Toggle query LIMIT detection'**
  String get toggleSQLLimitCheck;

  /// 规则匹配结果与数据库编辑器结果区的标签 / Label for the result area in rule match output and the database editor.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get result;

  /// 数据库编辑器执行 SQL 失败时弹窗的标题 / Title of the dialog shown when SQL execution fails in the database editor.
  ///
  /// In en, this message translates to:
  /// **'Execution failed'**
  String get execFailed;

  /// 中转设置页的状态标签，表示通知服务状态 / Status label in forward settings showing the notification service state.
  ///
  /// In en, this message translates to:
  /// **'Notification Status'**
  String get notificationServerStatus;

  /// 通知服务说明，解释存储中转时需依赖通知服务且不含敏感信息 / Explanation of the notification service, covering storage-based forward and privacy.
  ///
  /// In en, this message translates to:
  /// **'When storage is used as the forward method, devices cannot automatically tell when data needs to be synced.\nA notification service is used to notify devices about changes.\nYou can use either a self-hosted service or a public service.\nNotification messages do not contain sensitive data.'**
  String get notificationServerTips;

  /// 中转设置页 WebDAV 配置入口的标题 / Title of the WebDAV configuration entry in forward settings.
  ///
  /// In en, this message translates to:
  /// **'WebDAV Settings'**
  String get forwardSettingsWebDAVTitle;

  /// 中转设置页对象存储配置入口的标题 / Title of the object storage configuration entry in forward settings.
  ///
  /// In en, this message translates to:
  /// **'S3 Settings'**
  String get forwardSettingsS3Title;

  /// WebDAV 配置编辑弹窗的标题 / Title of the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Configure WebDAV'**
  String get configureWebDAVServer;

  /// WebDAV 配置弹窗中服务器地址为空时的校验提示 / Validation error in the WebDAV dialog when the server URL is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter WebDAV server URL'**
  String get webdavServerUrlRequired;

  /// WebDAV 服务器地址缺少 http 或 https 前缀时的校验提示 / Validation error when the WebDAV URL lacks an http:// or https:// prefix.
  ///
  /// In en, this message translates to:
  /// **'URL must start with http:// or https://'**
  String get webdavUrlMustStartWithHttp;

  /// WebDAV 配置弹窗中用户名为空时的校验提示 / Validation error in the WebDAV dialog when the username is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter username'**
  String get usernameRequired;

  /// WebDAV 配置弹窗中密码为空时的校验提示 / Validation error in the WebDAV dialog when the password is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter password'**
  String get passwordRequired;

  /// WebDAV 与 S3 配置弹窗中存储目录为空时的校验提示 / Validation error in WebDAV and S3 dialogs when the base directory is empty.
  ///
  /// In en, this message translates to:
  /// **'Please select base directory'**
  String get baseDirectoryRequired;

  /// 存储目录未以斜杠开头时的校验提示 / Validation error when the base directory does not start with a slash.
  ///
  /// In en, this message translates to:
  /// **'Base directory must start with /'**
  String get baseDirectoryMustStartWithSlash;

  /// WebDAV 配置弹窗中服务器地址输入框的标签 / Label of the server URL field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// WebDAV 配置弹窗中用户名输入框的标签 / Label of the username field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// WebDAV 配置弹窗中密码输入框的标签 / Label of the password field in the WebDAV configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// WebDAV 与 S3 配置弹窗中存储路径输入框的标签 / Label of the storage path field in WebDAV and S3 configuration dialogs.
  ///
  /// In en, this message translates to:
  /// **'Storage Path'**
  String get storagePath;

  /// 存储路径选择框的提示文字，引导选择基路径 / Hint text in the storage path picker, prompting selection of a base path.
  ///
  /// In en, this message translates to:
  /// **'Select Storage Path'**
  String get storagePathHint;

  /// 服务器地址格式不合法时的校验提示 / Validation error shown when the server URL format is invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter the correct URL'**
  String get pleaseInputCorrectURL;

  /// WebDAV 与 S3 配置弹窗中配置名称为空时的校验提示 / Validation error in WebDAV and S3 dialogs when the config name is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter config name'**
  String get nameRequired;

  /// WebDAV 与 S3 配置弹窗中配置名称输入框的标签 / Label of the config name field in WebDAV and S3 dialogs.
  ///
  /// In en, this message translates to:
  /// **'Config Name'**
  String get configName;

  /// 中转设置中尚未选择 WebDAV 或 S3 配置时的占位文字 / Placeholder shown in forward settings when no WebDAV or S3 config is selected.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noConfig;

  /// S3 配置弹窗中端点地址为空时的校验提示 / Validation error in the S3 dialog when the endpoint is empty.
  ///
  /// In en, this message translates to:
  /// **'S3 endpoint is required'**
  String get s3EndpointRequired;

  /// S3 配置弹窗中 Access Key 为空时的校验提示 / Validation error in the S3 dialog when the Access Key is empty.
  ///
  /// In en, this message translates to:
  /// **'Access Key is required'**
  String get accessKeyRequired;

  /// S3 配置弹窗中 Secret Key 为空时的校验提示 / Validation error in the S3 dialog when the Secret Key is empty.
  ///
  /// In en, this message translates to:
  /// **'Secret Key is required'**
  String get secretKeyRequired;

  /// S3 配置弹窗中存储桶名称为空时的校验提示 / Validation error in the S3 dialog when the bucket name is empty.
  ///
  /// In en, this message translates to:
  /// **'Bucket name is required'**
  String get bucketNameRequired;

  /// S3 存储配置编辑弹窗的标题 / Title of the S3 storage configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Configure S3 Storage'**
  String get configureS3Storage;

  /// S3 配置弹窗中端点地址输入框的标签 / Label of the endpoint field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get endpoint;

  /// S3 配置弹窗中 Access Key 输入框的标签 / Label of the Access Key field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Access Key'**
  String get s3AccessKey;

  /// S3 配置弹窗中 Secret Key 输入框的标签 / Label of the Secret Key field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Secret Key'**
  String get s3SecretKey;

  /// S3 配置弹窗中存储桶名称输入框的标签 / Label of the bucket name field in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Bucket Name'**
  String get bucketName;

  /// S3 配置弹窗中区域输入框的标签，阿里云 OSS 外标注为可选 / Label of the region field in the S3 dialog, marked optional except for Aliyun OSS.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// 配置项标签后缀，表示该项为可选 / Suffix appended to config labels marking a field as optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// S3 配置弹窗中对象存储类型选择项的标签 / Label of the storage type selector in the S3 configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Storage Type'**
  String get objectStorageType;

  /// 对象存储类型枚举的显示名称，表示标准 S3 协议 / Display name of the storage type meaning the standard S3 protocol.
  ///
  /// In en, this message translates to:
  /// **'Standard S3 protocol'**
  String get standardS3Protocol;

  /// 对象存储类型选项，表示阿里云 OSS / Object storage type option for Alibaba Cloud OSS.
  ///
  /// In en, this message translates to:
  /// **'Alibaba Cloud OSS'**
  String get aliyunOss;

  /// S3 配置中端点域名格式错误的输入校验提示 / Validation error in the S3 configuration dialog when the endpoint domain is invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid domain'**
  String get pleaseInputCorrectDomain;

  /// 中转设置页中通知服务配置项的标题，也是通知服务地址弹窗的标题 / Settings item and dialog title for the notification server configuration under forward settings.
  ///
  /// In en, this message translates to:
  /// **'Notification Server Settings'**
  String get notificationServerConfigure;

  /// 通知服务地址编辑弹窗中的输入框标签 / Input label for the notification server address in its edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Notification Server Address'**
  String get notificationServerAddress;

  /// S3 配置中区域未填写时的输入校验提示 / Validation error in the S3 configuration dialog when the region is missing.
  ///
  /// In en, this message translates to:
  /// **'Region is required'**
  String get regionRequired;

  /// 通知服务地址格式错误时的输入校验提示，要求 ws:// 或 wss:// / Validation error for the notification server address, requiring a ws:// or wss:// URL.
  ///
  /// In en, this message translates to:
  /// **'Please enter the correct address (ws:// or wss://)'**
  String get pleaseInputCorrectWsURL;

  /// 选择存储路径时目录选择弹窗的标题 / Title of the directory picker when choosing a storage path in storage configuration.
  ///
  /// In en, this message translates to:
  /// **'Select Storage Path'**
  String get selectStoragePath;

  /// 存储路径输入框的悬浮提示，说明该字段为只读 / Tooltip on the storage path field explaining that the value is read-only.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get readonly;

  /// 版本信息标签，用于中转/通知服务器版本行与备份类型名称 / Version label used for server version rows and the backup type name.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// 切换中转方式前的确认提示，说明将断开当前中转连接 / Confirmation shown before switching the forward method, warning that current forward connections will be dropped.
  ///
  /// In en, this message translates to:
  /// **'Switch forward method? Current forward connections will be disconnected.'**
  String get changeForwardWayConfirm;

  /// 对象存储类型的名称，用于存储类型、中转方式与二维码弹窗标题 / Name of the S3-compatible object storage type used in storage and forward settings.
  ///
  /// In en, this message translates to:
  /// **'S3'**
  String get s3;

  /// 通用无选项，用于未设置中转方式或权限摘要无内容时显示 / Generic None label shown when no forward method or permission is set.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// 中转方式中的服务器选项名称，也是中转服务器设置分组标题 / Label of the server-based forward method and the forward server settings section.
  ///
  /// In en, this message translates to:
  /// **'Forward Server'**
  String get forwardServer;

  /// 备份或恢复时未配置 WebDAV 的提示，要求先完成配置 / Prompt when backing up or restoring via WebDAV without a WebDAV configuration, asking to configure it first.
  ///
  /// In en, this message translates to:
  /// **'Configure WebDAV first'**
  String get forwardSettingsForwardEnableRequiredWebDAVText;

  /// 备份或恢复时未配置对象存储的提示，要求先完成配置 / Prompt when backing up or restoring via S3 without an S3 configuration, asking to configure it first.
  ///
  /// In en, this message translates to:
  /// **'Configure S3 first'**
  String get forwardSettingsForwardEnableRequiredS3Text;

  /// 文件浏览器新建文件夹弹窗的标题，也用作备份目录创建失败的提示 / Title of the create folder dialog in the file browser, also used as a tip when creating the backup directory fails.
  ///
  /// In en, this message translates to:
  /// **'Create Folder'**
  String get createFolder;

  /// 新建文件夹名称不合法的校验提示，要求无特殊字符且不超过 255 字符 / Validation error for an invalid folder name, requiring no special characters and under 255 characters.
  ///
  /// In en, this message translates to:
  /// **'Invalid name, cannot contain special characters and must be less than 255 characters'**
  String get invalidFolderName;

  /// 新建文件夹失败时的提示 / Toast shown when creating a new folder fails.
  ///
  /// In en, this message translates to:
  /// **'Creation failed'**
  String get createFailed;

  /// 存储路径为根路径时的警告，根路径不能作为中转工作目录 / Warning when the storage path is the root path, which cannot serve as the forward working directory.
  ///
  /// In en, this message translates to:
  /// **'The storage path cannot be the root path'**
  String get rootPathCannotEnableForward;

  /// S3 配置页帮助说明，介绍兼容的对象存储服务与厂商支持 / Help text in the S3 configuration explaining compatible object storage services and supported providers.
  ///
  /// In en, this message translates to:
  /// **'Any object storage service compatible with the standard S3 protocol can be configured directly.\n\nTencent Cloud and Qiniu Cloud have been tested and work well.\n\nAlibaba Cloud OSS requires separate settings.'**
  String get s3TypeTips;

  /// 中转设置页中中转方式选择项的标题 / Title of the forward method setting on the forward settings page.
  ///
  /// In en, this message translates to:
  /// **'Forward Method'**
  String get forwardWay;

  /// 备份恢复项名称，表示应用配置信息 / Backup and restore item label for app configuration.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get backupTypeConfig;

  /// 备份恢复项名称，表示剪贴板来源信息 / Backup and restore item label for clipboard source.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Source'**
  String get backupTypeAppInfo;

  /// 备份恢复项名称，表示已配对设备信息 / Backup and restore item label for paired device information.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get backupTypeDevice;

  /// 备份恢复项名称，表示剪贴板历史记录 / Backup and restore item label for clipboard history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get backupTypeHistory;

  /// 备份恢复项名称，表示历史记录标签 / Backup and restore item label for history tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get backupTypeHistoryTag;

  /// 备份恢复项名称，表示操作记录 / Backup and restore item label for operation records.
  ///
  /// In en, this message translates to:
  /// **'Operation Record'**
  String get backupTypeOperationRecord;

  /// 备份恢复项名称，表示同步记录 / Backup and restore item label for sync records.
  ///
  /// In en, this message translates to:
  /// **'Sync Record'**
  String get backupTypeOperationSync;

  /// 导出或恢复备份前选择备份项弹窗的标题 / Title of the dialog for selecting items to include in a backup or restore.
  ///
  /// In en, this message translates to:
  /// **'Select Backup Items'**
  String get selectBackupItems;

  /// 设备在线状态标签，用于设备详情与在线筛选 / Device online status label used in device details and status filters.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// 设备离线状态标签，用于设备详情与离线筛选 / Device offline status label used in device details and status filters.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// 引导流程完成页的进入软件按钮 / Button on the final guide page to enter the app.
  ///
  /// In en, this message translates to:
  /// **'Enter App'**
  String get enterSoftware;

  /// 历史记录卡片右键菜单中的分词操作项 / Segment Words action in the history card context menu for splitting text.
  ///
  /// In en, this message translates to:
  /// **'Segment Words'**
  String get segmentWords;

  /// 分词词典缺失弹窗中前往 Github 手动下载的按钮 / Button in the missing dictionary dialog to download files manually from Github.
  ///
  /// In en, this message translates to:
  /// **'Download from Github'**
  String get downloadFromGithub;

  /// 分词词典缺失弹窗的说明，{dirPath} 为词典应放置的目录 / Message in the missing dictionary dialog; {dirPath} is the folder where the files must be placed.
  ///
  /// In en, this message translates to:
  /// **'Jieba files not found.\nDownload them and copy them to:\n{dirPath}\nOnly dict.txt and prob_emit.txt are required.'**
  String notFoundJiebaFiles(String dirPath);

  /// 分词词典缺失弹窗中一键下载并安装词典的按钮 / Button in the missing dictionary dialog to download and install the dictionary.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get installJiebaDictFile;

  /// 下载失败的错误提示，用于备份文件与分词词典下载 / Error toast when downloading backup files or segmentation dictionaries fails.
  ///
  /// In en, this message translates to:
  /// **'Download failed!'**
  String get downloadFailed;

  /// 分词词典安装完成后的成功提示 / Success toast after the segmentation dictionary files are installed.
  ///
  /// In en, this message translates to:
  /// **'Jieba files installed'**
  String get jiebaFileInstallSuccess;

  /// 安全设置中的密钥设置项名称，也是密钥编辑弹窗标题 / Security settings item and dialog title for the encryption key.
  ///
  /// In en, this message translates to:
  /// **'Encryption Key'**
  String get encryptKey;

  /// 密钥输入框的校验提示，要求至少 8 个字符且不含空白 / Validation error for the encryption key, requiring at least 8 characters with no whitespace.
  ///
  /// In en, this message translates to:
  /// **'Length must be at least 8 characters and cannot contain whitespace'**
  String get encryptKeyErrorTip;

  /// 密钥编辑框中清空密钥时的确认提示 / Confirmation shown when clearing the encryption key in the edit dialog.
  ///
  /// In en, this message translates to:
  /// **'Confirm clear encryption key?'**
  String get confirmClearEncryptKey;

  /// 修改密钥前身份验证失败时的警告提示 / Warning toast when authentication fails before editing the encryption key.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed'**
  String get authFailed;

  /// 安全设置中对密钥交换参数加密的开关名称 / Name of the security setting switch that encrypts key exchange parameters.
  ///
  /// In en, this message translates to:
  /// **'Encrypt Key Exchange'**
  String get dhKeySettingName;

  /// 密钥交换加密开关的说明，要求所有连接设备启用且密码一致 / Description of the key exchange encryption switch, requiring all connected devices to enable it with the same password.
  ///
  /// In en, this message translates to:
  /// **'All devices need this and the same password, or connection fails.'**
  String get dhKeySettingDesc;

  /// 密钥交换加密的详细说明弹窗，介绍启用条件与可选项 / Detail dialog explaining key exchange encryption, its requirements and that it is optional.
  ///
  /// In en, this message translates to:
  /// **'Encrypts the Diffie-Hellman key exchange parameters used during device connection.\nWhen enabled, all connected devices must enable this and use the same password, or they cannot connect.\n\nLeaving it off is also acceptable.'**
  String get dhKeySettingTips;

  /// 同步设置中同步数据范围项的标题与选择弹窗标题 / Title of the sync date range setting and its selection dialog.
  ///
  /// In en, this message translates to:
  /// **'Sync Date Range'**
  String get syncOutDateSettingTitle;

  /// 同步数据范围设置项的说明，仅同步所选时间内的数据 / Description of the sync date range setting, syncing only data within the selected period.
  ///
  /// In en, this message translates to:
  /// **'Sync only data in the selected time range.'**
  String get syncOutDateSettingDesc;

  /// 生成日志等耗时操作时加载弹窗的提示文字 / Loading dialog text shown while a lengthy task such as generating logs runs.
  ///
  /// In en, this message translates to:
  /// **'Please wait...'**
  String get pleaseWait;

  /// 日志页生成当天 Android 原生日志的按钮 / Button on the logs page to generate Android native logs for today.
  ///
  /// In en, this message translates to:
  /// **'Generate Android native logs (today)'**
  String get generateTodayAndroidLog;

  /// 设备发现设置中排除网卡项的标题 / Title of the setting to exclude network interfaces from device discovery.
  ///
  /// In en, this message translates to:
  /// **'Exclude Discovery NICs'**
  String get noDiscoveryIfsSettingTitle;

  /// 排除网卡设置项的说明，子网扫描时跳过所选网卡 / Description of the excluded NIC setting, skipping selected interfaces during subnet scans.
  ///
  /// In en, this message translates to:
  /// **'Skip selected NICs during subnet scans.'**
  String get noDiscoveryIfsSettingDesc;

  /// 设备发现设置中仅手动子网扫描项的标题 / Title of the discovery setting that limits subnet scans to manual triggers.
  ///
  /// In en, this message translates to:
  /// **'Manual Subnet Scan Only'**
  String get onlyManualDiscoverySubNetSettingTitle;

  /// 仅手动子网扫描的说明，网络切换或亮屏后不自动扫描 / Description of manual-only subnet scanning, with no automatic scans after network changes or screen wake.
  ///
  /// In en, this message translates to:
  /// **'No auto scans after network changes or screen wake; scan from Devices.'**
  String get onlyManualDiscoverySubNetSettingDesc;

  /// 设备发现设置中切网时保持连接项的标题 / Title of the discovery setting to keep existing connections on network switches.
  ///
  /// In en, this message translates to:
  /// **'Keep Existing Connections'**
  String get keepConnectionsOnNetworkSwitchTitle;

  /// 切网时保持连接的说明，仅在特定网络变化时重连 / Description of keeping connections on network switches, reconnecting only on specific network changes.
  ///
  /// In en, this message translates to:
  /// **'Reconnect only on Wi-Fi/mobile or online/offline changes; otherwise keep existing connections.'**
  String get keepConnectionsOnNetworkSwitchDesc;

  /// 权限或提示弹窗中的本次忽略按钮，暂不处理 / Not now button in permission or prompt dialogs that dismisses the request for this time.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// 设置关于页中的常见问题入口 / FAQ entry on the settings about page.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get faq;

  /// Android 剪贴板设置中新增数据时发送广播的开关名称 / Android clipboard setting switch for sending a broadcast when data is added.
  ///
  /// In en, this message translates to:
  /// **'Send broadcast when adding data'**
  String get sendBroadcastOnAddData;

  /// 新增数据时发送广播开关的说明，供 Tasker 等应用处理 / Description of the broadcast switch, letting apps such as Tasker process clipboard changes.
  ///
  /// In en, this message translates to:
  /// **'Send a system broadcast on clipboard changes or synced data so apps like Tasker can process it.'**
  String get sendBroadcastOnAddDataDesc;

  /// 信息图标的悬浮提示文字，表示可查看说明 / Tooltip on the info icon indicating that a detailed explanation is available.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explain;

  /// 广播功能说明弹窗，{kOnHistoryChangedBroadcastAction} 为广播 Action 值 / Broadcast feature help dialog; {kOnHistoryChangedBroadcastAction} is the broadcast action.
  ///
  /// In en, this message translates to:
  /// **'The broadcast Action is: {kOnHistoryChangedBroadcastAction}\n\nThe current broadcast contains the following variables:\n1.type: Content type, valid values are: text, image, sms, file, notification\n2. content: Content, when it is an image or file, it is a local path; when it is a notification, it is JSON\n3. from_dev_id: Source device ID\n4. from_dev_name: Source device name'**
  String sendBroadcastOnAddDataTips(String kOnHistoryChangedBroadcastAction);

  /// 同步设置中解锁后重新复制最新数据开关的名称 / Name of the sync setting switch to retry copying the latest data after unlock.
  ///
  /// In en, this message translates to:
  /// **'Retry Latest Copy After Unlock'**
  String get recopyOnScreenUnlockedTitle;

  /// 解锁后重新复制的说明，解决锁屏时自动复制失败 / Description of retrying copy after unlock when automatic copy fails while the screen is locked.
  ///
  /// In en, this message translates to:
  /// **'On some systems, auto-copy fails while locked. Retry copying the latest synced data after unlock.'**
  String get recopyOnScreenUnlockedTitleDesc;

  /// 设置分组与规则管理页面的标题 / Title of the rules settings section and the rules management page.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rulesManagement;

  /// 剪贴板设置中不记录排除格式开关的名称 / Name of the clipboard setting switch to skip recording excluded formats.
  ///
  /// In en, this message translates to:
  /// **'Skip Excluded Formats'**
  String get excludePrivateFormat;

  /// 不记录排除格式开关的说明，带排除标记的内容不记录 / Description of the switch, skipping clipboard entries marked for exclusion.
  ///
  /// In en, this message translates to:
  /// **'Do not record clipboard entries marked for exclusion.'**
  String get excludePrivateFormatDesc;

  /// 排除格式功能说明弹窗，介绍检测标记后不记录 / Explanation dialog for excluded formats, noting entries with the marker are not recorded.
  ///
  /// In en, this message translates to:
  /// **'When clipboard content contains the ExcludeClipboardContentFromMonitorProcessing marker, it will not be recorded.'**
  String get excludePrivateFormatTips;

  /// 数据清理页保留最近筛选标签与天数输入框标签 / Label for the keep-last-days filter chip and day count input on the data cleanup page.
  ///
  /// In en, this message translates to:
  /// **'Keep Last'**
  String get retainDays;

  /// 历史删除确认框中的仅本地勾选项，只删除本机记录 / Only local checkbox in the history delete confirmation to remove only local records.
  ///
  /// In en, this message translates to:
  /// **'Only Local'**
  String get onlyLocal;

  /// 悬浮窗设置中开启画中画开关的标题 / Title of the picture-in-picture switch on the floating window settings page.
  ///
  /// In en, this message translates to:
  /// **'Enable Picture-in-Picture'**
  String get enablePIP;

  /// 开启画中画开关的说明，介绍视频画中画与剪贴板增强 / Description of the picture-in-picture switch, covering video playback and enhanced clipboard access.
  ///
  /// In en, this message translates to:
  /// **'Open received videos in Picture-in-Picture and improve clipboard detection.'**
  String get enablePIPTip;

  /// 权限设置页中剪贴板权限项的标题 / Title of the clipboard permission item on the permission settings page.
  ///
  /// In en, this message translates to:
  /// **'Clipboard Permission'**
  String get permissionSettingsClipboardTitle;

  /// 剪贴板权限项的说明，Android 需授权以支持后台访问 / Description of the clipboard permission item, required on Android for background clipboard access.
  ///
  /// In en, this message translates to:
  /// **'Some Android systems allow clipboard access only while in use. Grant this to enable background clipboard access.'**
  String get permissionSettingsClipboardDesc;

  /// 备份来源选项，表示备份文件存储在本机 / Backup source option indicating that backup files are stored locally.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// 设备连接方式标签，表示与设备直连而非中转 / Connection type label indicating a direct device connection rather than via forward.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get directConnect;

  /// 备份页选择备份来源对话框的标题，可选本地、S3 或 WebDAV / Title of the backup location dialog offering local, S3 or WebDAV as the backup source.
  ///
  /// In en, this message translates to:
  /// **'Backup Location'**
  String get selectBackupSource;

  /// 备份来源列表中未配置 S3 或 WebDAV 时显示的占位文案 / Placeholder shown in the backup location list when the S3 or WebDAV account is not configured.
  ///
  /// In en, this message translates to:
  /// **'Not Configured'**
  String get notConfigured;

  /// S3 与 WebDAV 配置对话框的存储路径说明，提示备份与中转文件分目录存放 / Tip in the S3 and WebDAV config dialogs: backup and transfer files are kept in separate folders.
  ///
  /// In en, this message translates to:
  /// **'Backup files and transfer files are stored in different folders within the same directory.\nIf the storage path is set to /ClipShare\nthen the temporary transfer files are stored in /ClipShare/history, \nthe backup files are stored in /ClipShare/backup.'**
  String get storagePathTips;

  /// 备份文件上传到 S3 或 WebDAV 时进度弹窗的提示文字 / Progress dialog text while a backup archive is being uploaded to S3 or WebDAV.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get uploading;

  /// 通知设置页开关标题，表示设备连接或断开时闪烁托盘图标 / Notification settings switch title for flashing the tray icon on device connect or disconnect.
  ///
  /// In en, this message translates to:
  /// **'Flash Tray on Connect/Disconnect'**
  String get useTrayFlashingForConnectionTitle;

  /// 托盘闪烁开关的说明，关闭时改为发送系统通知 / Description under the tray flashing switch; when off, system notifications are shown instead.
  ///
  /// In en, this message translates to:
  /// **'Flash the tray instead of showing system notifications.'**
  String get useTrayFlashingForConnectionDesc;

  /// 托盘提示，{first} 为首行，{pairedCnt}/{unpairedCnt} 为已连接配对/未配对设备数 / Tray tooltip; {first} is the top line, {pairedCnt}/{unpairedCnt} are connected paired/unpaired counts.
  ///
  /// In en, this message translates to:
  /// **'{first}\nConnected to {pairedCnt} paired devices\nConnected to {unpairedCnt} unpaired devices'**
  String trayDevAliveTooltip(
    String first,
    String pairedCnt,
    String unpairedCnt,
  );

  /// 历史卡片头部按钮提示，当前显示原始内容时可切换到提取内容 / Tooltip on the history card button to switch from original content to the extracted content.
  ///
  /// In en, this message translates to:
  /// **'Display Extracted Content'**
  String get displayExtractedContent;

  /// 历史卡片头部按钮提示，当前显示提取内容时可切回原始内容 / Tooltip on the history card button to switch back from extracted content to the original.
  ///
  /// In en, this message translates to:
  /// **'Display Original Content'**
  String get displayOriginContent;

  /// 脚本补全中 params.isSyncDisabled 字段的说明，表示是否禁止同步 / Autocomplete hint for params.isSyncDisabled; whether syncing this content is blocked.
  ///
  /// In en, this message translates to:
  /// **'Whether to prevent sync'**
  String get codePromptParamsContentIsSyncDisabled;

  /// 脚本补全中 params.tags 字段的说明，表示内容标签表 / Autocomplete hint for params.tags, the table of tags attached to the content.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get codePromptParamsContentTags;

  /// 脚本补全中 params.extractedContent 字段的说明，表示提取后的内容 / Autocomplete hint for params.extractedContent, the extracted text of the content.
  ///
  /// In en, this message translates to:
  /// **'Extracted content'**
  String get codePromptParamsContentExtracted;

  /// 脚本补全中 params.content 字段的说明，表示内容正文 / Autocomplete hint for params.content, the content body text.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get codePromptParamsContentDetail;

  /// 脚本补全中 params.title 字段的说明，仅通知类型可用 / Autocomplete hint for params.title, only meaningful for notification content.
  ///
  /// In en, this message translates to:
  /// **'Notification title (notification type only)'**
  String get codePromptParamsContentNotificationTitle;

  /// 脚本补全中 params.source 字段的说明，为本机路径或应用包名 / Autocomplete hint for params.source, a local path or app package name.
  ///
  /// In en, this message translates to:
  /// **'Source, such as a local path or app package name'**
  String get codePromptParamsContentSource;

  /// 脚本补全中 params.type 字段的说明，表示内容类型 / Autocomplete hint for params.type, the content kind.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get codePromptParamsContentType;

  /// 脚本 ContentType.notification 取值的说明，表示通知内容 / Autocomplete hint for ContentType.notification, the notification content kind.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get codePromptNotificationType;

  /// 脚本 ContentType.image 取值的说明，表示图片内容 / Autocomplete hint for ContentType.image, the image content kind.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get codePromptImageType;

  /// 脚本 ContentType.text 取值的说明，表示文本内容 / Autocomplete hint for ContentType.text, the text content kind.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get codePromptTextType;

  /// 脚本 ContentType.sms 取值的说明，表示短信内容 / Autocomplete hint for ContentType.sms, the SMS content kind.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get codePromptSmsType;

  /// 脚本 json 模块 json.encode 的说明，把 Lua 表编码为 JSON 字符串 / Autocomplete hint for json.encode, encoding a Lua table into a JSON string.
  ///
  /// In en, this message translates to:
  /// **'JSON encode'**
  String get codePromptJsonEncode;

  /// 脚本 json 模块 json.decode 的说明，把 JSON 字符串解析为 Lua 表 / Autocomplete hint for json.decode, parsing a JSON string into a Lua table.
  ///
  /// In en, this message translates to:
  /// **'JSON decode'**
  String get codePromptJsonDecode;

  /// 脚本 log.error 函数的说明，表示输出错误级日志 / Autocomplete hint for log.error(); writes an error-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log an error-level message'**
  String get codePromptLogError;

  /// 脚本 log.warn 函数的说明，表示输出警告级日志 / Autocomplete hint for log.warn(); writes a warning-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log a warning-level message'**
  String get codePromptLogWarn;

  /// 脚本 log.debug 函数的说明，表示输出调试级日志 / Autocomplete hint for log.debug(); writes a debug-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log a debug-level message'**
  String get codePromptLogDebug;

  /// 脚本 log.info 函数的说明，表示输出信息级日志 / Autocomplete hint for log.info(); writes an info-level log entry.
  ///
  /// In en, this message translates to:
  /// **'Log an info-level message'**
  String get codePromptLogInfo;

  /// 脚本补全中 ContentType 表的说明，列出可用的内容类型 / Autocomplete hint for the script ContentType table listing available content kinds.
  ///
  /// In en, this message translates to:
  /// **'Content type'**
  String get codePromptContentType;

  /// 脚本补全中 json 表的说明，提供 JSON 编解码能力 / Autocomplete hint for the script json table providing JSON encoding and decoding.
  ///
  /// In en, this message translates to:
  /// **'JSON Module'**
  String get codePromptJson;

  /// 脚本补全中 log 表的说明，用于输出各级别日志 / Autocomplete hint for the script log table used to write leveled logs.
  ///
  /// In en, this message translates to:
  /// **'Log Module'**
  String get codePromptLog;

  /// 脚本 print 函数的说明，打印输出并等同于 logger.debug / Autocomplete hint for print() in scripts; prints output equivalent to logger.debug().
  ///
  /// In en, this message translates to:
  /// **'Print output, equivalent to logger.debug()'**
  String get codePromptPrint;

  /// 脚本补全中 math 表的说明，提供数学函数 / Autocomplete hint for the Lua math table providing math functions.
  ///
  /// In en, this message translates to:
  /// **'Math Module'**
  String get codePromptMath;

  /// 脚本补全中 string 表的说明，提供字符串处理函数 / Autocomplete hint for the Lua string table providing string functions.
  ///
  /// In en, this message translates to:
  /// **'String Module'**
  String get codePromptString;

  /// 脚本补全中 table 表的说明，提供表操作函数 / Autocomplete hint for the Lua table library providing table manipulation functions.
  ///
  /// In en, this message translates to:
  /// **'Table manipulation Module'**
  String get codePromptTable;

  /// 脚本补全中 utf8 表的说明，提供 UTF-8 编码处理函数 / Autocomplete hint for the Lua utf8 table providing UTF-8 encoding functions.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 Module'**
  String get codePromptUtf8;

  /// 脚本补全中 os 表的说明，仅暴露安全的系统函数子集 / Autocomplete hint for the Lua os table, limited to a safe subset of system functions.
  ///
  /// In en, this message translates to:
  /// **'OS Module (safe subset)'**
  String get codePromptOs;

  /// Lua 内置 type 函数的说明，用于获取变量类型 / Autocomplete hint for the Lua type() function returning a value's type.
  ///
  /// In en, this message translates to:
  /// **'Get value type'**
  String get codePromptType;

  /// Lua 内置 tostring 函数的说明，将值转换为字符串 / Autocomplete hint for tostring(), converting a value to a string.
  ///
  /// In en, this message translates to:
  /// **'Convert to string'**
  String get codePromptToString;

  /// Lua 内置 tonumber 函数的说明，将值转换为数字 / Autocomplete hint for tonumber(), converting a value to a number.
  ///
  /// In en, this message translates to:
  /// **'Convert to number'**
  String get codePromptToNumber;

  /// Lua 内置 pairs 函数的说明，按键值对遍历 table / Autocomplete hint for pairs(), iterating a table over key-value pairs.
  ///
  /// In en, this message translates to:
  /// **'Iterate table (key-value pairs)'**
  String get codePromptPairs;

  /// Lua 内置 ipairs 函数的说明，按下标遍历数组 / Autocomplete hint for ipairs(), iterating an array by numeric index.
  ///
  /// In en, this message translates to:
  /// **'Iterate array (numeric index)'**
  String get codePromptIpairs;

  /// Lua 内置 next 函数的说明，用于获取 table 的下一个元素 / Autocomplete hint for next(), returning the next element in a table.
  ///
  /// In en, this message translates to:
  /// **'Get next element'**
  String get codePromptNext;

  /// Lua 内置 pcall 函数的说明，受保护地调用函数 / Autocomplete hint for pcall(), calling a function in protected mode.
  ///
  /// In en, this message translates to:
  /// **'Protected function call'**
  String get codePromptPcall;

  /// Lua 内置 xpcall 函数的说明，可带错误处理的保护调用 / Autocomplete hint for xpcall(), a protected call with an error handler.
  ///
  /// In en, this message translates to:
  /// **'Protected call with error handler'**
  String get codePromptXpcall;

  /// Lua 内置 select 函数的说明，用于访问可变参数 / Autocomplete hint for select(), accessing variadic arguments.
  ///
  /// In en, this message translates to:
  /// **'Access variadic arguments'**
  String get codePromptSelect;

  /// Lua 内置 assert 函数的说明，用于断言检查 / Autocomplete hint for assert(), checking a condition.
  ///
  /// In en, this message translates to:
  /// **'Assertion check'**
  String get codePromptAssert;

  /// Lua 内置 error 函数的说明，用于抛出错误 / Autocomplete hint for error(), raising an error.
  ///
  /// In en, this message translates to:
  /// **'Raise an error'**
  String get codePromptError;

  /// 脚本 math.abs 的说明，返回绝对值 / Autocomplete hint for math.abs(); returns the absolute value.
  ///
  /// In en, this message translates to:
  /// **'Absolute value'**
  String get codePromptMathAbs;

  /// 脚本 math.acos 的说明，返回反余弦 / Autocomplete hint for math.acos(); returns the arc cosine.
  ///
  /// In en, this message translates to:
  /// **'Arc cosine'**
  String get codePromptMathAcos;

  /// 脚本 math.asin 的说明，返回反正弦 / Autocomplete hint for math.asin(); returns the arc sine.
  ///
  /// In en, this message translates to:
  /// **'Arc sine'**
  String get codePromptMathAsin;

  /// 脚本 math.atan 的说明，返回反正切 / Autocomplete hint for math.atan(); returns the arc tangent.
  ///
  /// In en, this message translates to:
  /// **'Arc tangent'**
  String get codePromptMathAtan;

  /// 脚本 math.ceil 的说明，对数值向上取整 / Autocomplete hint for math.ceil(); rounds a number up.
  ///
  /// In en, this message translates to:
  /// **'Round up'**
  String get codePromptMathCeil;

  /// 脚本 math.cos 的说明，返回余弦值 / Autocomplete hint for math.cos(); returns the cosine.
  ///
  /// In en, this message translates to:
  /// **'Cosine'**
  String get codePromptMathCos;

  /// 脚本 math.deg 的说明，将弧度转换为角度 / Autocomplete hint for math.deg(); converts radians to degrees.
  ///
  /// In en, this message translates to:
  /// **'Radians to degrees'**
  String get codePromptMathDeg;

  /// 脚本 math.exp 的说明，返回 e 的指数值 / Autocomplete hint for math.exp(); returns the exponential value.
  ///
  /// In en, this message translates to:
  /// **'Exponential'**
  String get codePromptMathExp;

  /// 脚本 math.floor 的说明，对数值向下取整 / Autocomplete hint for math.floor(); rounds a number down.
  ///
  /// In en, this message translates to:
  /// **'Round down'**
  String get codePromptMathFloor;

  /// 脚本 math.fmod 的说明，返回取模余数 / Autocomplete hint for math.fmod(); returns the remainder.
  ///
  /// In en, this message translates to:
  /// **'Remainder'**
  String get codePromptMathFmod;

  /// 脚本 math.huge 的说明，表示最大浮点值 / Autocomplete hint for math.huge, the largest float value.
  ///
  /// In en, this message translates to:
  /// **'Largest float value'**
  String get codePromptMathHuge;

  /// 脚本 math.log 的说明，返回对数 / Autocomplete hint for math.log(); returns the logarithm.
  ///
  /// In en, this message translates to:
  /// **'Logarithm'**
  String get codePromptMathLog;

  /// 脚本 math.max 的说明，返回最大值 / Autocomplete hint for math.max(); returns the maximum value.
  ///
  /// In en, this message translates to:
  /// **'Maximum value'**
  String get codePromptMathMax;

  /// 脚本 math.maxinteger 的说明，表示最大整数 / Autocomplete hint for math.maxinteger, the largest integer value.
  ///
  /// In en, this message translates to:
  /// **'Maximum integer'**
  String get codePromptMathMaxInteger;

  /// 脚本 math.min 的说明，返回最小值 / Autocomplete hint for math.min(); returns the minimum value.
  ///
  /// In en, this message translates to:
  /// **'Minimum value'**
  String get codePromptMathMin;

  /// 脚本 math.mininteger 的说明，表示最小整数 / Autocomplete hint for math.mininteger, the smallest integer value.
  ///
  /// In en, this message translates to:
  /// **'Minimum integer'**
  String get codePromptMathMinInteger;

  /// 脚本 math.modf 的说明，拆分整数与小数部分 / Autocomplete hint for math.modf(); splits a number into integer and fractional parts.
  ///
  /// In en, this message translates to:
  /// **'Integer and fractional parts'**
  String get codePromptMathModf;

  /// 脚本 math.pi 的说明，表示圆周率常量 / Autocomplete hint for math.pi, the pi constant.
  ///
  /// In en, this message translates to:
  /// **'Pi constant'**
  String get codePromptMathPi;

  /// 脚本 math.rad 的说明，将角度转换为弧度 / Autocomplete hint for math.rad(); converts degrees to radians.
  ///
  /// In en, this message translates to:
  /// **'Degrees to radians'**
  String get codePromptMathRad;

  /// 脚本 math.random 的说明，生成随机数 / Autocomplete hint for math.random(); returns a random number.
  ///
  /// In en, this message translates to:
  /// **'Random number'**
  String get codePromptMathRandom;

  /// 脚本 math.randomseed 的说明，设置随机数种子 / Autocomplete hint for math.randomseed(); sets the random seed.
  ///
  /// In en, this message translates to:
  /// **'Set random seed'**
  String get codePromptMathRandomSeed;

  /// 脚本 math.sin 的说明，返回正弦值 / Autocomplete hint for math.sin(); returns the sine.
  ///
  /// In en, this message translates to:
  /// **'Sine'**
  String get codePromptMathSin;

  /// 脚本 math.sqrt 的说明，返回平方根 / Autocomplete hint for math.sqrt(); returns the square root.
  ///
  /// In en, this message translates to:
  /// **'Square root'**
  String get codePromptMathSqrt;

  /// 脚本 math.tan 的说明，返回正切值 / Autocomplete hint for math.tan(); returns the tangent.
  ///
  /// In en, this message translates to:
  /// **'Tangent'**
  String get codePromptMathTan;

  /// 脚本 math.tointeger 的说明，将值转换为整数 / Autocomplete hint for math.tointeger(); converts a value to an integer.
  ///
  /// In en, this message translates to:
  /// **'Convert to integer'**
  String get codePromptMathToInteger;

  /// 脚本 math.type 的说明，返回数字子类型 / Autocomplete hint for math.type(); returns the number subtype.
  ///
  /// In en, this message translates to:
  /// **'Number subtype'**
  String get codePromptMathType;

  /// 脚本 math.ult 的说明，执行无符号整数比较 / Autocomplete hint for math.ult(); compares integers as unsigned values.
  ///
  /// In en, this message translates to:
  /// **'Unsigned integer comparison'**
  String get codePromptMathUlt;

  /// 脚本 string.byte 的说明，获取字符编码 / Autocomplete hint for string.byte(); returns character codes.
  ///
  /// In en, this message translates to:
  /// **'Character code'**
  String get codePromptStringByte;

  /// 脚本 string.char 的说明，按字符编码生成字符串 / Autocomplete hint for string.char(); builds a string from character codes.
  ///
  /// In en, this message translates to:
  /// **'Create string from character codes'**
  String get codePromptStringChar;

  /// 脚本 string.dump 的说明，导出函数字节码 / Autocomplete hint for string.dump(); dumps a function's bytecode.
  ///
  /// In en, this message translates to:
  /// **'Dump function bytecode'**
  String get codePromptStringDump;

  /// 脚本 string.len 的说明，返回字符串长度 / Autocomplete hint for string.len(); returns the string length.
  ///
  /// In en, this message translates to:
  /// **'String length'**
  String get codePromptStringLen;

  /// 脚本 string.sub 的说明，截取字符串片段 / Autocomplete hint for string.sub(); returns a substring.
  ///
  /// In en, this message translates to:
  /// **'Substring'**
  String get codePromptStringSub;

  /// 规则脚本补全中 string.find 的说明，用于查找子串 / Completion hint for string.find, which searches for a substring.
  ///
  /// In en, this message translates to:
  /// **'Find substring'**
  String get codePromptStringFind;

  /// 规则脚本补全中 string.format 的说明，用于格式化字符串 / Completion hint for string.format, which formats a string.
  ///
  /// In en, this message translates to:
  /// **'Format string'**
  String get codePromptStringFormat;

  /// 规则脚本补全中 string.gmatch 的说明，用于迭代所有匹配 / Completion hint for string.gmatch, which iterates over all matches.
  ///
  /// In en, this message translates to:
  /// **'Iterate matches'**
  String get codePromptStringGMatch;

  /// 规则脚本补全中 string.gsub 的说明，用于替换匹配内容 / Completion hint for string.gsub, which replaces matched content.
  ///
  /// In en, this message translates to:
  /// **'Replace matches'**
  String get codePromptStringGSub;

  /// 规则脚本补全中 string.lower 的说明，用于转为小写 / Completion hint for string.lower, which converts text to lowercase.
  ///
  /// In en, this message translates to:
  /// **'Convert to lowercase'**
  String get codePromptStringLower;

  /// 规则脚本补全中 string.match 的说明，用于模式匹配 / Completion hint for string.match, which matches a pattern.
  ///
  /// In en, this message translates to:
  /// **'Match pattern'**
  String get codePromptStringMatch;

  /// 规则脚本补全中 string.pack 的说明，用于打包为二进制字符串 / Completion hint for string.pack, which packs values into a binary string.
  ///
  /// In en, this message translates to:
  /// **'Pack values into binary string'**
  String get codePromptStringPack;

  /// 规则脚本补全中 string.packsize 的说明，用于获取打包后大小 / Completion hint for string.packsize, which returns the packed size.
  ///
  /// In en, this message translates to:
  /// **'Packed size'**
  String get codePromptStringPackSize;

  /// 规则脚本补全中 string.rep 的说明，用于重复字符串 / Completion hint for string.rep, which repeats a string.
  ///
  /// In en, this message translates to:
  /// **'Repeat string'**
  String get codePromptStringRep;

  /// 规则脚本补全中 string.reverse 的说明，用于反转字符串 / Completion hint for string.reverse, which reverses a string.
  ///
  /// In en, this message translates to:
  /// **'Reverse string'**
  String get codePromptStringReverse;

  /// 规则脚本补全中 string.unpack 的说明，用于解包二进制字符串 / Completion hint for string.unpack, which unpacks a binary string.
  ///
  /// In en, this message translates to:
  /// **'Unpack binary string'**
  String get codePromptStringUnpack;

  /// 规则脚本补全中 string.upper 的说明，用于转为大写 / Completion hint for string.upper, which converts text to uppercase.
  ///
  /// In en, this message translates to:
  /// **'Convert to uppercase'**
  String get codePromptStringUpper;

  /// 规则脚本补全中 table.insert 的说明，用于插入元素 / Completion hint for table.insert, which inserts an element.
  ///
  /// In en, this message translates to:
  /// **'Insert element'**
  String get codePromptTableInsert;

  /// 规则脚本补全中 table.move 的说明，用于在表之间移动元素 / Completion hint for table.move, which moves elements between tables.
  ///
  /// In en, this message translates to:
  /// **'Move elements between tables'**
  String get codePromptTableMove;

  /// 规则脚本补全中 table.remove 的说明，用于删除元素 / Completion hint for table.remove, which removes an element.
  ///
  /// In en, this message translates to:
  /// **'Remove element'**
  String get codePromptTableRemove;

  /// 规则脚本补全中 table.sort 的说明，用于排序 / Completion hint for table.sort, which sorts a table.
  ///
  /// In en, this message translates to:
  /// **'Sort table'**
  String get codePromptTableSort;

  /// 规则脚本补全中 table.concat 的说明，用于拼接字符串 / Completion hint for table.concat, which joins strings together.
  ///
  /// In en, this message translates to:
  /// **'Concatenate strings'**
  String get codePromptTableConcat;

  /// 规则脚本补全中 utf8.len 的说明，用于获取 UTF-8 字符串长度 / Completion hint for utf8.len, which returns the UTF-8 string length.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 string length'**
  String get codePromptUtf8Len;

  /// 规则脚本补全中 utf8.char 的说明，用于生成 UTF-8 字符 / Completion hint for utf8.char, which creates a UTF-8 character.
  ///
  /// In en, this message translates to:
  /// **'Create UTF-8 character'**
  String get codePromptUtf8Char;

  /// 规则脚本补全中 utf8.charpattern 的说明，表示 UTF-8 字符匹配模式 / Completion hint for utf8.charpattern, the UTF-8 character matching pattern.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 character pattern'**
  String get codePromptUtf8CharPattern;

  /// 规则脚本补全中 utf8.codes 的说明，用于迭代 UTF-8 码点 / Completion hint for utf8.codes, which iterates UTF-8 code points.
  ///
  /// In en, this message translates to:
  /// **'Iterate UTF-8 code points'**
  String get codePromptUtf8Codes;

  /// 规则脚本补全中 utf8.codepoint 的说明，用于获取 UTF-8 码点 / Completion hint for utf8.codepoint, which returns UTF-8 code points.
  ///
  /// In en, this message translates to:
  /// **'Get UTF-8 code points'**
  String get codePromptUtf8CodePoint;

  /// 规则脚本补全中 utf8.offset 的说明，用于获取 UTF-8 字节偏移 / Completion hint for utf8.offset, which returns the UTF-8 byte offset.
  ///
  /// In en, this message translates to:
  /// **'Get UTF-8 offset'**
  String get codePromptUtf8Offset;

  /// 规则脚本补全中 os.clock 的说明，用于获取 CPU 时间 / Completion hint for os.clock, which returns the CPU time used.
  ///
  /// In en, this message translates to:
  /// **'CPU time used'**
  String get codePromptOsClock;

  /// 规则脚本补全中 os.date 的说明，用于获取当前日期 / Completion hint for os.date, which returns the current date.
  ///
  /// In en, this message translates to:
  /// **'Get current date'**
  String get codePromptOsDate;

  /// 规则脚本补全中 os.time 的说明，用于获取时间戳 / Completion hint for os.time, which returns the timestamp.
  ///
  /// In en, this message translates to:
  /// **'Get timestamp'**
  String get codePromptOsTime;

  /// 规则脚本补全中 os.difftime 的说明，用于计算时间差 / Completion hint for os.difftime, which returns a time difference.
  ///
  /// In en, this message translates to:
  /// **'Time difference'**
  String get codePromptOsDiffTime;

  /// 规则脚本补全中全局变量 _VERSION 的说明，表示当前 Lua 版本 / Completion hint for _VERSION, the current Lua version.
  ///
  /// In en, this message translates to:
  /// **'Current Lua version'**
  String get codePromptLuaVersion;

  /// 规则脚本补全中 table.pack 的说明，用于打包参数为表 / Completion hint for table.pack, which packs arguments into a table.
  ///
  /// In en, this message translates to:
  /// **'Pack arguments into a table'**
  String get codePromptTablePack;

  /// 规则脚本补全中 table.unpack 的说明，用于展开表为多个返回值 / Completion hint for table.unpack, which unpacks a table into return values.
  ///
  /// In en, this message translates to:
  /// **'Unpack a table into multiple return values'**
  String get codePromptTableUnpack;

  /// 规则脚本补全中 params 的说明，表示脚本参数（内容、类型、来源等） / Completion hint for params, the script parameters such as content, type and source.
  ///
  /// In en, this message translates to:
  /// **'Script parameters, including content, type, source, and other information'**
  String get codePromptScriptParams;

  /// 规则脚本补全中的 if 条件判断代码片段 / Completion snippet inserting an if condition block.
  ///
  /// In en, this message translates to:
  /// **'If condition snippet'**
  String get codePromptIfSnippet;

  /// 规则脚本补全中的 else 分支代码片段 / Completion snippet inserting an else branch.
  ///
  /// In en, this message translates to:
  /// **'Else snippet'**
  String get codePromptElseSnippet;

  /// 规则脚本补全中的 elseif 分支代码片段 / Completion snippet inserting an elseif branch.
  ///
  /// In en, this message translates to:
  /// **'Else-if snippet'**
  String get codePromptElseIfSnippet;

  /// 规则脚本补全中的 while 循环代码片段 / Completion snippet inserting a while loop.
  ///
  /// In en, this message translates to:
  /// **'While loop snippet'**
  String get codePromptWhileSnippet;

  /// 规则脚本补全中的 repeat 循环代码片段 / Completion snippet inserting a repeat-until loop.
  ///
  /// In en, this message translates to:
  /// **'Repeat-until loop snippet'**
  String get codePromptRepeatSnippet;

  /// 规则脚本补全中的 for 数值循环代码片段 / Completion snippet inserting a numeric for loop.
  ///
  /// In en, this message translates to:
  /// **'For numeric loop snippet'**
  String get codePromptForSnippet;

  /// 规则脚本补全中的 for 步长循环代码片段 / Completion snippet inserting a for loop with step.
  ///
  /// In en, this message translates to:
  /// **'For loop with step snippet'**
  String get codePromptForStepSnippet;

  /// 规则脚本补全中的 ipairs 数组遍历代码片段 / Completion snippet inserting an ipairs array iteration loop.
  ///
  /// In en, this message translates to:
  /// **'Ipairs iteration snippet'**
  String get codePromptIPairsSnippet;

  /// 规则脚本补全中的 pairs 表遍历代码片段 / Completion snippet inserting a pairs table iteration loop.
  ///
  /// In en, this message translates to:
  /// **'Pairs table iteration snippet'**
  String get codePromptPairsSnippet;

  /// 规则脚本补全中的函数定义代码片段 / Completion snippet inserting a global function definition.
  ///
  /// In en, this message translates to:
  /// **'Function definition snippet'**
  String get codePromptFunctionSnippet;

  /// 规则脚本补全中的本地函数定义代码片段 / Completion snippet inserting a local function definition.
  ///
  /// In en, this message translates to:
  /// **'Local function definition snippet'**
  String get codePromptLocalFunctionSnippet;

  /// 规则脚本补全中 android 表的说明，用于调用 Android 平台能力 / Completion hint for the android table exposing Android platform APIs.
  ///
  /// In en, this message translates to:
  /// **'Android platform'**
  String get codePromptPlatformAndroid;

  /// 规则脚本补全中 notify 函数的说明，用于发送通知 / Completion hint for the notify function, which sends a notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get codePromptNotify;

  /// 规则脚本补全中 android.toast 的说明，用于显示 Android Toast 提示 / Completion hint for android.toast, which shows a Toast on Android.
  ///
  /// In en, this message translates to:
  /// **'Android toast message'**
  String get codePromptAndroidToast;

  /// 规则脚本补全中 android.sendHistoryChangedBroadcast 用于在 Android 发送历史变更广播 / Completion hint for android.sendHistoryChangedBroadcast, which broadcasts history changes on Android.
  ///
  /// In en, this message translates to:
  /// **'Android send history changed broadcast'**
  String get codePromptAndroidSendHistoryChangedBroadcast;

  /// 规则脚本补全中 Platform 表的说明，用于判断当前运行平台 / Completion hint for the Platform table, used to check the current platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get codePromptPlatform;

  /// 规则脚本补全中 Platform.isAndroid 的说明，判断是否为 Android 平台 / Completion hint for Platform.isAndroid, checking if the platform is Android.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Android'**
  String get codePromptPlatformIsAndroid;

  /// 规则脚本补全中 Platform.isIOS 的说明，判断是否为 iOS 平台 / Completion hint for Platform.isIOS, checking if the platform is iOS.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is iOS'**
  String get codePromptPlatformIsIOS;

  /// 规则脚本补全中 Platform.isWindows 的说明，判断是否为 Windows 平台 / Completion hint for Platform.isWindows, checking if the platform is Windows.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Windows'**
  String get codePromptPlatformIsWindows;

  /// 规则脚本补全中 Platform.isMacOS 的说明，判断是否为 macOS 平台 / Completion hint for Platform.isMacOS, checking if the platform is macOS.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is macOS'**
  String get codePromptPlatformIsMacOS;

  /// 规则脚本补全中 Platform.isLinux 的说明，判断是否为 Linux 平台 / Completion hint for Platform.isLinux, checking if the platform is Linux.
  ///
  /// In en, this message translates to:
  /// **'Check if platform is Linux'**
  String get codePromptPlatformIsLinux;

  /// 规则脚本编辑器中全局对象 app 的补全说明 / Autocomplete hint for the global app object in the rule script editor.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get codePromptApp;

  /// 规则脚本补全中 app.versionName 的说明，表示 App 版本名称 / Completion hint for app.versionName, the app version name.
  ///
  /// In en, this message translates to:
  /// **'App version name'**
  String get codePromptAppVersionName;

  /// 规则脚本补全中 app.versionNumber 的说明，表示 App 版本号 / Completion hint for app.versionNumber, the app version number.
  ///
  /// In en, this message translates to:
  /// **'App version number'**
  String get codePromptAppVersionNumber;

  /// 规则脚本补全中 self 表的说明，表示当前设备信息 / Completion hint for the self table holding current device information.
  ///
  /// In en, this message translates to:
  /// **'Current device'**
  String get codePromptDeviceSelf;

  /// 规则脚本补全中 self.devName 的说明，表示当前设备名称 / Completion hint for self.devName, the current device name.
  ///
  /// In en, this message translates to:
  /// **'Current device name'**
  String get codePromptDeviceSelfName;

  /// 规则脚本补全中 self.devId 的说明，表示当前设备 ID / Completion hint for self.devId, the current device ID.
  ///
  /// In en, this message translates to:
  /// **'Current device ID'**
  String get codePromptDeviceSelfId;

  /// 规则脚本补全中 crypto 表的说明，提供哈希计算能力 / Completion hint for the crypto table providing hash functions.
  ///
  /// In en, this message translates to:
  /// **'Cryptography'**
  String get codePromptCrypto;

  /// 规则脚本补全中 crypto.calcMD5 的说明，用于计算 MD5 哈希 / Completion hint for crypto.calcMD5, which computes an MD5 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute MD5 hash'**
  String get codePromptCryptoMD5;

  /// 规则脚本补全中 crypto.calcSHA256 的说明，用于计算 SHA-256 哈希 / Completion hint for crypto.calcSHA256, which computes a SHA-256 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute SHA-256 hash'**
  String get codePromptCryptoSHA256;

  /// 规则脚本补全中 crypto.calcSHA1 的说明，用于计算 SHA-1 哈希 / Completion hint for crypto.calcSHA1, which computes a SHA-1 hash.
  ///
  /// In en, this message translates to:
  /// **'Compute SHA-1 hash'**
  String get codePromptCryptoSHA1;

  /// 规则脚本补全中 base64 表的说明，用于 Base64 编解码 / Completion hint for the base64 table providing Base64 encoding and decoding.
  ///
  /// In en, this message translates to:
  /// **'Base64'**
  String get codePromptBase64;

  /// 规则脚本补全中 base64.encode 的说明，用于编码为 Base64 / Completion hint for base64.encode, which encodes content to Base64.
  ///
  /// In en, this message translates to:
  /// **'Encode Base64'**
  String get codePromptBase64Encode;

  /// 规则脚本补全中 base64.decode 的说明，用于解码 Base64 / Completion hint for base64.decode, which decodes Base64 content.
  ///
  /// In en, this message translates to:
  /// **'Decode Base64'**
  String get codePromptBase64Decode;

  /// 规则脚本补全中 regex 表的说明，用于正则匹配 / Completion hint for the regex table providing regular expression matching.
  ///
  /// In en, this message translates to:
  /// **'Regular expression'**
  String get codePromptRegex;

  /// 规则脚本补全中 regex.match 的说明，匹配所有完整结果并返回列表 / Completion hint for regex.match, returning all full matches as a list.
  ///
  /// In en, this message translates to:
  /// **'Match all full matches and return as a list'**
  String get codePromptRegexMatch;

  /// 规则脚本补全中 regex.matchGroups 的说明，匹配所有捕获组并返回嵌套列表 / Completion hint for regex.matchGroups, returning all capture groups as a nested list.
  ///
  /// In en, this message translates to:
  /// **'Match all capture groups and return as a nested list'**
  String get codePromptRegexMatchGroups;

  /// 规则脚本补全中 http 表的说明，提供 HTTP 请求能力 / Completion hint for the http table providing HTTP request helpers.
  ///
  /// In en, this message translates to:
  /// **'HTTP request Module'**
  String get codePromptHttp;

  /// 规则脚本补全中 task 表的说明，提供异步任务能力 / Completion hint for the task table providing async task helpers.
  ///
  /// In en, this message translates to:
  /// **'Async task Module'**
  String get codePromptTask;

  /// 规则脚本补全中 async 函数的说明，将方法包装为异步并允许内部 await / Completion hint for async, wrapping a function so await can be used inside.
  ///
  /// In en, this message translates to:
  /// **'Wraps a function as async, allowing await inside'**
  String get codePromptAsync;

  /// 规则脚本补全中 await 函数的说明，等待异步任务完成并返回结果 / Completion hint for await, waiting for an async task and returning its result.
  ///
  /// In en, this message translates to:
  /// **'Waits for an awaiter to complete and returns its result; can only be used inside an async function'**
  String get codePromptAwait;

  /// 规则脚本补全中 http.getAsync 的说明，用于发起异步 GET 请求 / Completion hint for http.getAsync, sending an asynchronous GET request.
  ///
  /// In en, this message translates to:
  /// **'GET request method (async)'**
  String get codePromptHttpGet;

  /// 规则脚本补全中 http.postAsync 的说明，用于发起异步 POST 请求 / Completion hint for http.postAsync, sending an asynchronous POST request.
  ///
  /// In en, this message translates to:
  /// **'POST request method (async)'**
  String get codePromptHttpPost;

  /// 规则脚本补全中 http.putAsync 的说明，用于发起异步 PUT 请求 / Completion hint for http.putAsync, sending an asynchronous PUT request.
  ///
  /// In en, this message translates to:
  /// **'PUT request method (async)'**
  String get codePromptPut;

  /// 规则脚本补全中 http.deleteAsync 的说明，用于发起异步 DELETE 请求 / Completion hint for http.deleteAsync, sending an asynchronous DELETE request.
  ///
  /// In en, this message translates to:
  /// **'DELETE request method (async)'**
  String get codePromptDelete;

  /// 规则脚本补全中 task.create 的说明，用于创建异步任务 / Completion hint for task.create, which creates an async task.
  ///
  /// In en, this message translates to:
  /// **'Creates a task (awaiter)'**
  String get codePromptTaskCreate;

  /// 离开规则页时存在未保存修改的确认弹窗正文 / Confirmation text shown when leaving the rules page with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'There are unsaved changes. Continue anyway?'**
  String get rulesPageUnsavedChangesConfirm;

  /// 规则校验提示，正则识别规则内容为空时显示 / Validation message shown when a regex rule's match pattern is empty.
  ///
  /// In en, this message translates to:
  /// **'Rule content cannot be empty'**
  String get ruleItemContentRequired;

  /// 规则校验提示，已启用提取但提取规则为空时显示 / Validation message shown when extraction is enabled but the extraction rule is empty.
  ///
  /// In en, this message translates to:
  /// **'Extraction rule cannot be empty'**
  String get ruleItemExtractRuleRequired;

  /// 规则校验提示，规则未选择任何适用平台时显示 / Validation message shown when no target platform is selected for a rule.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one platform'**
  String get ruleItemPlatformRequired;

  /// 规则校验提示，脚本类型规则的脚本内容为空时显示 / Validation message shown when a script-type rule has empty script content.
  ///
  /// In en, this message translates to:
  /// **'Script content cannot be empty'**
  String get ruleItemScriptContentRequired;

  /// 规则校验提示，规则类型无法识别时显示 / Validation message shown when a rule has an unsupported type.
  ///
  /// In en, this message translates to:
  /// **'Unsupported operation'**
  String get ruleItemUnsupportedOperation;

  /// 规则触发时机选项，表示复制文本后触发规则 / Rule trigger option meaning the rule runs after text is copied.
  ///
  /// In en, this message translates to:
  /// **'After copy'**
  String get ruleTriggerOnCopyText;

  /// 规则触发时机选项，表示收到新通知时触发规则 / Rule trigger option meaning the rule runs on a new notification.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get ruleTriggerOnNotificationText;

  /// 规则触发时机选项，表示收到新短信时触发规则 / Rule trigger option meaning the rule runs on a new SMS.
  ///
  /// In en, this message translates to:
  /// **'New SMS'**
  String get ruleTriggerOnSmsText;

  /// 规则详情页正则表达式输入框的占位提示 / Placeholder for the regex input on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter a regular expression'**
  String get ruleDetailRegexHint;

  /// 规则详情页与脚本测试视图中规则名称栏的标签 / Label for the rule name field on the rule detail page and in the script test view.
  ///
  /// In en, this message translates to:
  /// **'Rule name: '**
  String get ruleDetailNameLabel;

  /// 规则详情页规则名称输入框的占位提示 / Placeholder for the rule name input on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter rule name'**
  String get ruleDetailNameHint;

  /// 规则详情页平台选择区域的标题 / Section title for the platform selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get ruleDetailPlatformLabel;

  /// 规则详情页触发时机选择区域的标题 / Section title for the trigger selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get ruleDetailTriggerLabel;

  /// 规则详情页规则类型选择区域的标题 / Section title above the rule type tabs on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get ruleDetailRuleLabel;

  /// 规则详情页规则类型分段的“正则表达式”选项 / Regex option in the rule type segment on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Regex'**
  String get ruleDetailRegexTab;

  /// 规则详情页规则类型分段的“脚本”选项 / Script option in the rule type segment on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Script'**
  String get ruleDetailScriptTab;

  /// 规则编辑器自动换行按钮的提示 / Tooltip for the auto-wrap button of the rule editor.
  ///
  /// In en, this message translates to:
  /// **'Auto wrap'**
  String get ruleDetailAutoWrapTooltip;

  /// 规则编辑器进入全屏编辑按钮的提示 / Tooltip for the button that opens the rule editor in full screen.
  ///
  /// In en, this message translates to:
  /// **'Enter full-screen editor'**
  String get ruleDetailFullScreenTooltip;

  /// 规则模式选项“默认”，按常规方式匹配内容 / Rule mode option “Default” for standard content matching.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get ruleDetailModeDefault;

  /// 规则模式选项“黑名单”，命中的内容不执行后续动作 / Rule mode option “Blacklist”; matched content skips later actions.
  ///
  /// In en, this message translates to:
  /// **'Blacklist'**
  String get ruleDetailModeBlacklist;

  /// 规则模式选项“白名单”，仅对命中的内容执行动作 / Rule mode option “Whitelist”; actions apply only to matched content.
  ///
  /// In en, this message translates to:
  /// **'Whitelist'**
  String get ruleDetailModeWhitelist;

  /// 规则详情页正则输入区域上方的“识别规则”标题 / Title “Match rule” above the regex inputs on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Match rule:'**
  String get ruleDetailRegexLabel;

  /// 正则编辑区下方的提示，说明默认忽略大小写且只提取首个匹配 / Tip below the regex editor noting case-insensitive matching and first-match extraction only.
  ///
  /// In en, this message translates to:
  /// **'Regex is case-insensitive by default; the extraction rule only extracts the first match.'**
  String get ruleDetailRegexTip;

  /// 规则详情页提取规则输入区域的标题，右侧带启用开关 / Title of the extraction rule input area, paired with an enable switch.
  ///
  /// In en, this message translates to:
  /// **'Extract rule:'**
  String get ruleDetailExtractContent;

  /// 规则详情页规则模式选择区域的标题 / Section title for the rule mode selector on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule mode'**
  String get ruleDetailModeLabel;

  /// 规则详情页动作设置区域的标题 / Section title for the action settings on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get ruleDetailActionLabel;

  /// 规则详情页添加动作标签弹窗的标题 / Title of the dialog for adding an action tag on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get ruleDetailAddTagDialogTitle;

  /// 规则动作复选框“终止后续规则”，命中后停止后续规则 / Action checkbox label meaning later rules are skipped once this rule matches.
  ///
  /// In en, this message translates to:
  /// **'Stop following rules'**
  String get ruleDetailFinalRule;

  /// 规则详情页运行测试按钮的提示 / Tooltip for the run-test button on the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Run test'**
  String get ruleDetailRunTestTooltip;

  /// 规则详情页的页面标题 / Page title of the rule detail page.
  ///
  /// In en, this message translates to:
  /// **'Rule details'**
  String get ruleDetailPageTitle;

  /// 脚本模块保存校验提示，代码存在语法错误 / Validation error for a script module whose code contains syntax errors.
  ///
  /// In en, this message translates to:
  /// **'Contains syntax errors. Please fix them'**
  String get ruleModulesDetailSyntaxError;

  /// 脚本模块校验提示，显示名称为空时显示 / Validation error shown when a script module has no display name.
  ///
  /// In en, this message translates to:
  /// **'Display name cannot be empty'**
  String get scriptModulesDetailDisplayNameRequired;

  /// 脚本模块校验提示，模块名称为空时显示 / Validation error shown when a script module has no module name.
  ///
  /// In en, this message translates to:
  /// **'Module name cannot be empty'**
  String get scriptModulesDetailModuleNameRequired;

  /// 脚本模块校验提示，模块名称与已有模块重复 / Validation error shown when a script module name duplicates an existing module.
  ///
  /// In en, this message translates to:
  /// **'Module name must be unique'**
  String get scriptModulesDetailModuleNameDuplicated;

  /// 脚本模块校验提示，模块内容为空时显示 / Validation error shown when a script module has no content.
  ///
  /// In en, this message translates to:
  /// **'Content cannot be empty'**
  String get scriptModuleDetailContentRequired;

  /// 脚本模块详情页显示名称输入框上方的标签 / Label above the display name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Display name: '**
  String get scriptModuleDetailDisplayNameLabel;

  /// 脚本模块详情页显示名称输入框的占位提示 / Placeholder for the display name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Enter display name'**
  String get scriptModuleDetailDisplayNameHint;

  /// 脚本模块详情页模块名输入框的标签，也用作格式错误提示前缀 / Label for the module name input, also used as the prefix of the invalid-name error.
  ///
  /// In en, this message translates to:
  /// **'Module name'**
  String get scriptModuleDetailModuleNameLabel;

  /// 新建模块时模块名输入框的提示，说明保存后不可修改 / Tooltip on the module name input of a new module, noting it becomes immutable after saving.
  ///
  /// In en, this message translates to:
  /// **'Module name cannot be changed after saving'**
  String get scriptModuleDetailModuleNameImmutableTooltip;

  /// 脚本模块详情页模块名输入框的占位提示 / Placeholder for the module name input on the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Module name'**
  String get scriptModuleDetailModuleNameHint;

  /// 脚本模块模块名格式不合法的错误提示 / Error text stating that a script module name has an invalid format.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, and underscores are allowed, and it cannot start with a number'**
  String get scriptModuleDetailNameInvalid;

  /// 脚本模块详情页的页面标题 / Page title of the script module detail page.
  ///
  /// In en, this message translates to:
  /// **'Module details'**
  String get scriptModuleDetailPageTitle;

  /// 删除脚本模块前的确认弹窗正文，提示依赖脚本会失效 / Confirmation text before deleting a script module, warning that dependent scripts will stop working.
  ///
  /// In en, this message translates to:
  /// **'Delete it? If other scripts use it, they will stop working.'**
  String get ruleListDeleteModuleConfirm;

  /// 规则列表多选模式下退出按钮的提示，附快捷键 / Tooltip on the exit-selection-mode button in the rule list, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Exit selection mode'**
  String get ruleListExitSelectionModeTooltip;

  /// 规则卡片拖拽手柄提示，说明当前不可排序的原因 / Tooltip on a rule card drag handle explaining why reordering is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Save data or clear the search input before reordering'**
  String get ruleCardDragDisabledTooltip;

  /// 规则卡片拖拽手柄提示，表示可拖拽调整顺序 / Tooltip on the rule card drag handle for reordering rules.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get ruleCardDragTooltip;

  /// 脚本编辑页切换运行面板显示状态的提示 / Tooltip for toggling the run panel in the script editor.
  ///
  /// In en, this message translates to:
  /// **'Run panel'**
  String get scriptEditTestViewPanelTooltip;

  /// 脚本编辑页运行脚本按钮的提示 / Tooltip for the run button in the script editor.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get scriptEditTestViewRunTooltip;

  /// 脚本全屏编辑时退出全屏按钮的提示 / Tooltip for leaving full-screen script editing.
  ///
  /// In en, this message translates to:
  /// **'Exit full-screen editor'**
  String get scriptEditTestViewExitFullScreenTooltip;

  /// 脚本测试面板的参数页签 / Params tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Params'**
  String get scriptTestPanelParamsTab;

  /// 脚本测试面板的编译信息页签 / Compile info tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Compile info'**
  String get scriptTestPanelCompileInfoTab;

  /// 脚本测试面板的输出页签 / Output tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get scriptTestPanelOutputTab;

  /// 脚本测试面板的运行结果页签 / Run result tab of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Run result'**
  String get scriptTestPanelRunResultTab;

  /// 脚本测试面板折叠按钮的提示 / Tooltip for the collapse button of the script test panel.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get scriptTestPanelCollapseTooltip;

  /// 脚本编译结果提示，表示未找到可编译的代码 / Compile message indicating that no code was found to compile.
  ///
  /// In en, this message translates to:
  /// **'Code not found'**
  String get ruleCompileCodeNotFound;

  /// 脚本编译结果提示，表示代码内容为空 / Compile message indicating that the code is empty.
  ///
  /// In en, this message translates to:
  /// **'Code is empty'**
  String get ruleCompileCodeEmpty;

  /// 脚本编译成功后的结果提示 / Message shown after a script compiles successfully.
  ///
  /// In en, this message translates to:
  /// **'Compile succeeded.'**
  String get ruleCompileSuccess;

  /// 规则脚本模块编译失败提示，{message} 为失败原因 / Compile failure message in the rule script module editor; {message} is the failure reason.
  ///
  /// In en, this message translates to:
  /// **'Compile failed:\n{message}'**
  String ruleCompileFailedPrefix(String message);

  /// 脚本模块编译提示，要求模块返回值必须是 table / Compile error stating that a script module must return a table.
  ///
  /// In en, this message translates to:
  /// **'The Module return value must be a table.'**
  String get scriptModuleCompileReturnTableRequired;

  /// 通用成功状态文案，用于规则测试结果与粘贴结果 / Generic success status used for rule test results and paste results.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// 规则测试结果中的错误栏标签，后接具体错误信息 / Label for the error field in rule test results, followed by the error message.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// 规则测试结果中的提取内容栏标签 / Label for the extracted content field in rule test results.
  ///
  /// In en, this message translates to:
  /// **'Extracted'**
  String get extracted;

  /// 通用“标签”文案，用于快捷栏标签分组与规则结果标签栏 / Generic “tags” label used for the quick bar tag group and rule result tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// 规则测试结果中的标记栏标签，展示最终规则、丢弃等标记 / Label for the flags field in rule test results, listing final and dropped markers.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get flags;

  /// 规则测试结果中的“最终规则”标记，命中后终止后续规则 / Marker in rule test results showing the final-rule flag.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get finalRule;

  /// 规则测试结果中的“丢弃”标记，表示内容被规则丢弃 / Marker in rule test results showing that the content was dropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get dropped;

  /// 规则动作选项与结果标记，表示命中后阻止同步 / Rule action option and result marker meaning sync is blocked when matched.
  ///
  /// In en, this message translates to:
  /// **'Prevent Sync'**
  String get syncDisabled;

  /// 规则实体名称，用于规则页签标题与备份类型标签 / Name of the rules entity, used as the rules tab title and backup type label.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rules;

  /// 脚本模块实体名称，用于备份类型标签 / Name of the script modules entity, used as a backup type label.
  ///
  /// In en, this message translates to:
  /// **'Script Modules'**
  String get scriptModules;

  /// 规则页中脚本模块页签的标题 / Title of the script modules tab on the rules page.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get modules;

  /// 通用兜底文案，无法识别取值或状态时显示 / Generic fallback shown when a value or status cannot be recognized.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// 规则卡片上触发模式徽标的提示，表示复制触发 / Tooltip on the rule card trigger badge indicating a copy trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: Copy'**
  String get triggerOnCopy;

  /// 规则卡片上触发模式徽标的提示，表示通知触发 / Tooltip on the rule card trigger badge indicating a notification trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: Notification'**
  String get triggerOnNotification;

  /// 规则卡片上触发模式徽标的提示，表示短信触发 / Tooltip on the rule card trigger badge indicating an SMS trigger.
  ///
  /// In en, this message translates to:
  /// **'Trigger: SMS'**
  String get triggerOnSms;

  /// 规则页模块页签旁说明弹窗的正文，介绍模块用途与返回值要求 / Body of the info dialog beside the modules tab, explaining module purpose and table return requirement.
  ///
  /// In en, this message translates to:
  /// **'You can import pure Lua libraries, or encapsulate some frequently used methods for scripts to call. The return value must be a table.\nThe sandbox environment is the same as in the script.'**
  String get modulesTip;

  /// 剪贴板设置中最大内容长度设置项的标题 / Title of the max content length setting in clipboard settings.
  ///
  /// In en, this message translates to:
  /// **'Max content length'**
  String get recordMaxLength;

  /// 剪贴板设置页记录长度项说明，提示超大内容可能导致查询异常 / Hint under the record length setting warning that oversized content may break search.
  ///
  /// In en, this message translates to:
  /// **'Can save 2 MB+ content, but search may fail.'**
  String get recordMaxLengthTips;

  /// 记录长度上限编辑弹窗中输入框的标签，表示内容长度 / Label of the input field in the record length limit dialog.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// 记录长度输入框的校验提示，数值须为 0 或更大 / Validation message for the record length field requiring zero or a larger value.
  ///
  /// In en, this message translates to:
  /// **'Must >= 0'**
  String get mustBeNonNegative;

  /// 设置分区列表中语言分区的副标题 / Subtitle of the language section in the settings section list.
  ///
  /// In en, this message translates to:
  /// **'Display language'**
  String get settingsSectionLanguageSubtitle;

  /// 设置页分组标题，表示通用设置 / Settings section title for the general group.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsSectionGeneral;

  /// 设置页搜索无结果时显示的空状态提示 / Empty state shown when no settings match the search query.
  ///
  /// In en, this message translates to:
  /// **'No matching settings'**
  String get settingsSearchNoMatch;

  /// 设置页「界面与交互」分组的副标题说明 / Subtitle under the UI and interaction settings section.
  ///
  /// In en, this message translates to:
  /// **'UI & interaction'**
  String get settingsSectionPreferenceSubtitle;

  /// 设置页外观分组的副标题说明，涵盖主题与渐变、毛玻璃效果 / Subtitle under the appearance settings section, covering the theme and gradient or frosted-glass effects.
  ///
  /// In en, this message translates to:
  /// **'Theme & visual effects'**
  String get settingsSectionAppearanceSubtitle;

  /// 设置页通知提醒分组的副标题说明 / Subtitle under the alerts and reminders settings section.
  ///
  /// In en, this message translates to:
  /// **'Alerts & reminders'**
  String get settingsSectionNotificationSubtitle;

  /// 设置页剪贴板记录与采集分组的副标题说明 / Subtitle under the clipboard capture and history settings section.
  ///
  /// In en, this message translates to:
  /// **'Capture & history'**
  String get settingsSectionClipboardSubtitle;

  /// 设置页权限授权分组的副标题，泛指悬浮窗与通知等权限 / Subtitle under the app permissions settings section, covering floating window and notification access.
  ///
  /// In en, this message translates to:
  /// **'App permissions'**
  String get settingsSectionPermissionSubtitle;

  /// 设置页悬浮与保活分组的副标题说明 / Subtitle under the floating window and keep-alive settings section.
  ///
  /// In en, this message translates to:
  /// **'Floating window and keep-alive'**
  String get settingsSectionFloatWindowSubtitle;

  /// 设置页设备与连接分组的副标题说明 / Subtitle under the devices and connections settings section.
  ///
  /// In en, this message translates to:
  /// **'Devices & connections'**
  String get settingsSectionDiscoverySubtitle;

  /// 设置页中转与存储分组的副标题说明 / Subtitle under the forwarding and storage settings section.
  ///
  /// In en, this message translates to:
  /// **'Relay & storage'**
  String get settingsSectionForwardSubtitle;

  /// 设置页验证与加密分组的副标题说明 / Subtitle under the authentication and encryption settings section.
  ///
  /// In en, this message translates to:
  /// **'Auth & encryption'**
  String get settingsSectionSecuritySubtitle;

  /// 设置页自定义弹窗与窗体快捷键分组的副标题说明 / Subtitle under the popup and window shortcut settings section.
  ///
  /// In en, this message translates to:
  /// **'Popup & window shortcuts'**
  String get settingsSectionHotKeySubtitle;

  /// 设置页「同步与保存」分组的副标题 / Subtitle of the sync and saving section in settings.
  ///
  /// In en, this message translates to:
  /// **'Sync & saving'**
  String get settingsSectionSyncSubtitle;

  /// 设置页数据清理分组的副标题说明 / Subtitle under the history and record cleanup settings section.
  ///
  /// In en, this message translates to:
  /// **'Clean history and records'**
  String get settingsSectionDataCleanupSubtitle;

  /// 设置页规则与脚本分组的副标题说明 / Subtitle under the rules and scripts settings section.
  ///
  /// In en, this message translates to:
  /// **'Rules & scripts'**
  String get settingsSectionRulesSubtitle;

  /// 设置页数据备份分组的副标题说明 / Subtitle under the import and export settings section.
  ///
  /// In en, this message translates to:
  /// **'Import & export'**
  String get settingsSectionBackupSubtitle;

  /// 设置页应用信息分组的副标题说明 / Subtitle under the app info settings section.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get settingsSectionAboutLogSubtitle;

  /// 设置页数据统计分组的副标题说明 / Subtitle under the usage statistics settings section.
  ///
  /// In en, this message translates to:
  /// **'Usage insights'**
  String get settingsSectionStatisticsSubtitle;

  /// 设置页概览中权限行的摘要，表示 Android、iOS 权限均已授权 / Overview summary on the settings page indicating all required permissions are granted on Android and iOS.
  ///
  /// In en, this message translates to:
  /// **'All granted'**
  String get settingsOverviewPermissionNormal;

  /// 设置概览权限摘要，{count} 为待处理权限项数量 / Permission summary in settings overview; {count} is the number of pending permission items.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String settingsOverviewPermissionIssueCount(String count);

  /// 设置概览中转入口的状态文案，表示中转未启用 / Status text of the promoted forward entry in the settings overview when forwarding is disabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOverviewForwardClosed;

  /// 通知服务版本过低时的提示标题，同时用于弹窗与系统通知 / Title of the prompt shown when the notification service version is too low, used for both dialog and system notification.
  ///
  /// In en, this message translates to:
  /// **'Incompatible version'**
  String get storageWsVersionIncompatibleTitle;

  /// 通知服务版本不兼容提示正文，{version} 为当前版本，{minVersion} 为最低版本 / Body of the notification service version warning; {version} is current and {minVersion} the minimum required.
  ///
  /// In en, this message translates to:
  /// **'Current notification service version: {version}. Minimum required: {minVersion}. Please upgrade it before using storage sync.'**
  String storageWsVersionIncompatibleDialogContent(
    String version,
    String minVersion,
  );

  /// 粘贴失败提示，表示未找到可接收粘贴内容的目标窗口 / Paste failure message indicating that no target window can receive the pasted content.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: no target window was found that can receive the paste action.'**
  String get noTargetWindow;

  /// 粘贴失败提示，表示无法打开目标进程进行检查 / Paste failure message indicating the target process cannot be opened for inspection.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the target process could not be opened for inspection.'**
  String get openTargetProcessFailed;

  /// 粘贴失败提示，表示无法读取目标进程完整性级别，可能需提升权限 / Paste failure message when the target process integrity level cannot be read; elevation may be needed.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the target process integrity level could not be read. Elevated privileges may be required.'**
  String get inspectTargetFailed;

  /// 粘贴失败提示，表示无法读取当前应用进程的完整性级别 / Paste failure message when the app's own process integrity level cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: the current process integrity level could not be read.'**
  String get inspectSelfFailed;

  /// 粘贴失败提示，目标窗口权限级别更高，可能需要以管理员身份运行 / Paste failure message indicating the target window has higher privileges, so elevation may be required.
  ///
  /// In en, this message translates to:
  /// **'Paste failed: elevated privileges may be required.'**
  String get targetIntegrityHigher;

  /// 历史页筛选面板的日期范围分组标题 / Section header for the date range group in the history filter panel.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// 历史页筛选面板的同步状态分组标题 / Section header for the sync status group in the history filter panel.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get syncStatus;

  /// 历史筛选同步状态中的选项，只显示已同步记录 / Sync status filter option in history showing only synced records.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// 历史筛选同步状态中的选项，只显示未同步记录 / Sync status filter option in history showing only unsynced records.
  ///
  /// In en, this message translates to:
  /// **'Unsynced'**
  String get unsynced;

  /// 历史筛选面板中展开其余候选项的按钮，点击打开选择弹窗 / Button chip in the history filter that opens a dialog for the remaining options.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// 历史筛选弹窗中清空当前筛选条件的按钮 / Button in the history filter dialog that clears the current filter conditions.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// 选择来源应用弹窗的标题 / Title of the dialog for selecting source apps.
  ///
  /// In en, this message translates to:
  /// **'Select source'**
  String get pickSource;

  /// 历史筛选中选择标签弹窗的标题，支持搜索与新建标签 / Title of the tag picker dialog in the history filter, supporting search and tag creation.
  ///
  /// In en, this message translates to:
  /// **'Select tags'**
  String get pickTags;

  /// 历史筛选中选择设备弹窗的标题，用于按设备筛选记录 / Title of the device picker dialog in the history filter for filtering records by device.
  ///
  /// In en, this message translates to:
  /// **'Select devices'**
  String get pickDevices;

  /// 来源、标签等选择弹窗的空状态提示，表示搜索无匹配项 / Empty state text in selection dialogs such as source and tag pickers when the search finds no matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatch;

  /// 选择弹窗中创建新选项的文案，{name} 为新名称 / Create-row label in picker dialogs; {name} is the new item name.
  ///
  /// In en, this message translates to:
  /// **'Create \"{name}\"'**
  String createNamed(String name);

  /// 小屏底部导航与节栏使用的历史短标签 / Short history label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get compactNavHistory;

  /// 小屏底部导航与节栏使用的设备短标签 / Short devices label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get compactNavDevices;

  /// 小屏底部导航与节栏使用的传输短标签 / Short transfer label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get compactNavTransfer;

  /// 小屏底部导航与节栏使用的设置短标签 / Short settings label used by the compact bottom navigation and mobile bar.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get compactNavSettings;

  /// No description provided for @scripts.
  ///
  /// In en, this message translates to:
  /// **'Scripts'**
  String get scripts;

  /// No description provided for @customScripts.
  ///
  /// In en, this message translates to:
  /// **'Custom Scripts'**
  String get customScripts;

  /// No description provided for @manageScripts.
  ///
  /// In en, this message translates to:
  /// **'Manage Scripts…'**
  String get manageScripts;

  /// No description provided for @scriptDetailPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Script Details'**
  String get scriptDetailPageTitle;

  /// No description provided for @scriptDetailNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get scriptDetailNameLabel;

  /// No description provided for @scriptDetailNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter script name'**
  String get scriptDetailNameHint;

  /// No description provided for @scriptDetailDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get scriptDetailDescriptionLabel;

  /// No description provided for @scriptDetailDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional description of what the script does'**
  String get scriptDetailDescriptionHint;

  /// No description provided for @scriptDetailSupportedTypesLabel.
  ///
  /// In en, this message translates to:
  /// **'Supported Types'**
  String get scriptDetailSupportedTypesLabel;

  /// No description provided for @scriptNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Script name cannot be empty'**
  String get scriptNameRequired;

  /// No description provided for @scriptSupportedTypesRequired.
  ///
  /// In en, this message translates to:
  /// **'Select at least one supported type'**
  String get scriptSupportedTypesRequired;

  /// No description provided for @scriptContentRequired.
  ///
  /// In en, this message translates to:
  /// **'Script content cannot be empty'**
  String get scriptContentRequired;

  /// No description provided for @scriptTypeNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get scriptTypeNotSupported;

  /// No description provided for @scriptDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Script {index}'**
  String scriptDefaultName(String index);

  /// No description provided for @scriptInvalidResult.
  ///
  /// In en, this message translates to:
  /// **'Invalid script result'**
  String get scriptInvalidResult;

  /// No description provided for @scriptTypeImmutable.
  ///
  /// In en, this message translates to:
  /// **'History type cannot be changed'**
  String get scriptTypeImmutable;

  /// No description provided for @scriptContentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Script content must be a string'**
  String get scriptContentInvalid;

  /// No description provided for @scriptPersistInvalid.
  ///
  /// In en, this message translates to:
  /// **'Script persist must be a boolean'**
  String get scriptPersistInvalid;

  /// No description provided for @scriptNotificationContentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Notification content must be a valid JSON object'**
  String get scriptNotificationContentInvalid;

  /// No description provided for @scriptRunningIndicator.
  ///
  /// In en, this message translates to:
  /// **'Running \"{name}\"…'**
  String scriptRunningIndicator(String name);

  /// No description provided for @scriptNoAvailable.
  ///
  /// In en, this message translates to:
  /// **'No scripts for this type'**
  String get scriptNoAvailable;

  /// No description provided for @scriptSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to history'**
  String get scriptSaved;

  /// No description provided for @scriptAppliedTemp.
  ///
  /// In en, this message translates to:
  /// **'Applied temporarily (not saved)'**
  String get scriptAppliedTemp;

  /// No description provided for @scriptNoChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get scriptNoChanges;

  /// No description provided for @scriptExecFailed.
  ///
  /// In en, this message translates to:
  /// **'Script failed: {message}'**
  String scriptExecFailed(String message);

  /// No description provided for @scriptExecSuccess.
  ///
  /// In en, this message translates to:
  /// **'Script executed successfully'**
  String get scriptExecSuccess;

  /// No description provided for @scriptRevertTemporary.
  ///
  /// In en, this message translates to:
  /// **'Revert Temporary Result'**
  String get scriptRevertTemporary;

  /// No description provided for @scriptTemporaryTag.
  ///
  /// In en, this message translates to:
  /// **'Temporary'**
  String get scriptTemporaryTag;

  /// No description provided for @scriptTemporaryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Not saved to history'**
  String get scriptTemporaryTooltip;

  /// No description provided for @scriptListDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete script \"{name}\"?'**
  String scriptListDeleteConfirm(String name);

  /// No description provided for @scriptPersistTrue.
  ///
  /// In en, this message translates to:
  /// **'Save to history'**
  String get scriptPersistTrue;

  /// No description provided for @scriptPersistFalse.
  ///
  /// In en, this message translates to:
  /// **'Temporary only'**
  String get scriptPersistFalse;

  /// No description provided for @scriptTestContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Test content'**
  String get scriptTestContentLabel;

  /// No description provided for @scriptTestContentPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter test content'**
  String get scriptTestContentPlaceholder;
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
