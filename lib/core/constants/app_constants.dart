import 'package:clipshare/shared/constants/assets.dart';
import 'package:clipshare/shared/models/app/version.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:material_ui/material_ui.dart';

//app名称
const String appName = 'ClipShare';
const appPkg = 'top.coclyun.clipshare';
const appIconSize = 17.0;
const minVersion = AppVersion('1.5.0', '27');

// Beta 标记
const betaInfo = BetaInfo(true, '2.0.0', 2026122802);

// 历史记录分页大小
const historyPageSize = 100;

// 日志中内容片段的截取长度，避免明文内容整体落盘
const logContentPreviewLength = 20;

// Android 10 以下系统默认使用 pre10 剪贴板监听模式，不需要悬浮窗权限与工作模式引导
const double minAndroidVersionForWorkMode = 10.0;

//Android 历史记录悬浮窗把手默认颜色
const int defaultHistoryFloatHandleColor = 0x17FFFFFF;

//Android 历史记录悬浮窗把手默认宽度
const int defaultHistoryFloatHandleWidth = 32;

// 默认抽屉宽度
const double defaultDrawerWidth = 400;

// 抽屉展开后的宽度占可用宽度的比例
const double wideDrawerWidthRatio = 0.8;

//Windows上使用，与项目中的 windows/packaging.exe/make_config.yaml 保持一致
const String appGuid = 'B72665DE-3DB5-B0E9-0EF9-55CCB65D3D62';

// Windows 正式安装版 Toast 应用身份，需与 Inno Setup 快捷方式的 AppUserModelID 保持一致。
const String windowsAppUserModelId = appPkg;
// Windows 开发运行使用独立 Toast 应用身份，避免覆盖正式安装版的通知图标注册信息。
const String windowsDevAppUserModelId = '$windowsAppUserModelId.dev';
//数据广播Action
const kOnHistoryChangedBroadcastAction = '$appPkg.ACTION_ON_HISTORY_CHANGED';

/// macOS 沉浸标题栏顶部让给系统交通灯并作为拖拽热区的高度。
///
/// 系统不通过 MediaQuery 上报标题栏高度，按标准窗口实测值固定。
const double macOSTitleBarHeight = 28;

const androidRootStoragePath = '/storage/emulated/0';
const androidDownloadPath = '$androidRootStoragePath/Download';
const androidPicturesPath = '$androidRootStoragePath/Pictures';
const androidDocumentsPath = '$androidRootStoragePath/Documents';
const androidDataPath = '/storage/emulated/0/Android/data';
const iosPIPDefaultVideoPath = 'assets/videos/pip_example.mp4';
const windowsStartUpPath = r'C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup';

//配对时限（秒）
const pairingLimit = 60;
const channelCommon = '$appPkg/common';
const channelClip = '$appPkg/clip';
const channelAndroid = '$appPkg/android';
const androidReadFileEventChannel = '$appPkg/read_file';

const mainWindowMinimumWidth = 840.0;
const defaultPopupWindowSize = Size(370, 630);

/// 托盘菜单弹窗的初始占位尺寸；内容测量后按实际尺寸调整
const defaultTrayMenuWindowSize = Size(200, 85);

final logoImg = Image.asset(
  logoPngPath,
  width: 20,
  height: 20,
);

//截屏路径关键字（Android）
final List<String> screenshotKeywords = [
  'screenshot',
  'screen_shot',
  'screen-shot',
  'screen shot',
  'screencapture',
  'screen_capture',
  'screen-capture',
  'screen capture',
  'screencap',
  'screen_cap',
  'screen-cap',
  'screen cap',
  'screenshots',
];

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final prime1 = CryptoUtil.getPrime();
final prime2 = CryptoUtil.getPrime();
