import 'dart:async';
import 'dart:convert';

import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/dao/app_info_dao.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:flutter/foundation.dart';
import 'package:get_apps/get_apps.dart' show GetApps;
import 'package:get_apps/models.dart' as get_apps;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clipboard_source_provider.g.dart';

/// 剪贴板来源状态模型
@immutable
class ClipboardSourceState {
  /// 已同步的来源库：appId -> AppInfo
  final Map<String, AppInfo> _appInfos;

  /// 本机已安装应用：appId -> AppInfo（仅 Android，非持久化）
  final Map<String, AppInfo> _installedApps;

  const ClipboardSourceState({
    required this._appInfos,
    required this._installedApps,
  });

  /// 来源列表（按名称排序）
  List<AppInfo> get appInfos {
    return _appInfos.values.toList(growable: false)
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// 本机已安装应用列表
  List<AppInfo> get installedApps {
    return _installedApps.values.toList(growable: false);
  }

  /// 判断是否已缓存同 appId 且内容一致的来源
  bool isCached(AppInfo appInfo) {
    if (!_appInfos.containsKey(appInfo.appId)) {
      return false;
    }
    return appInfo.hasSameContent(_appInfos[appInfo.appId]);
  }

  /// 按 appId 查找来源：先命中来源库，未命中再回退本机已安装应用；
  /// 来源库图标为空时用本机已加载的同包名图标补齐展示。
  AppInfo? getAppInfoByAppId(String? appId) {
    if (appId == null) {
      return null;
    }
    final saved = _appInfos[appId];
    final installed = _installedApps[appId];
    if (saved == null) {
      return installed;
    }
    if (saved.iconB64.isEmpty && installed != null && installed.iconB64.isNotEmpty) {
      return saved.copyWith(iconB64: installed.iconB64);
    }
    return saved;
  }
}

@Riverpod(keepAlive: true)
class ClipboardSourceNotifier extends _$ClipboardSourceNotifier {
  static const tag = 'ClipboardSourceNotifier';
  static const _appIconSize = 96;

  /// 单次原生图标请求的等待上限：超时视为加载失败，避免永久停在 loading。
  static const _appIconTimeout = Duration(seconds: 10);

  final _getAppsHelper = GetApps();
  final _iconLoadFutures = <String, Future<Uint8List?>>{};
  final _readyCompleter = Completer<void>();
  Future<void>? _installedAppsFuture;
  StreamSubscription<get_apps.ActionNotification>? _appInstallStream;

  AppInfoDao get _appInfoDao => ref.appInfoDao;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  Snowflake get _snowflake => ref.read(idProvider);

  BaseDeviceInfo get _baseDevInfo => ref.read(localDeviceInfoProvider).requireValue.baseDeviceInfo;

  /// 当前来源状态基准（state 尚未就绪时返回空数据）
  ClipboardSourceState get _current =>
      state.value ??
      const ClipboardSourceState(
        appInfos: <String, AppInfo>{},
        installedApps: <String, AppInfo>{},
      );

  @override
  Future<ClipboardSourceState> build() async {
    final appInfos = await _queryAppInfos();
    // 已安装应用枚举比较耗时，此处不阻塞首屏；完成后自行刷新 state
    _installedAppsFuture = _loadInstalledApps();
    if (!_readyCompleter.isCompleted) {
      _readyCompleter.complete();
    }
    return ClipboardSourceState(
      appInfos: appInfos,
      installedApps: const <String, AppInfo>{},
    );
  }

  /// 已安装应用列表加载完成 Future（非 Android 立即完成）；列表不含图标，图标仍按需调用 [ensureAppIcon] 加载。
  Future<void> get loadFuture async {
    await _readyCompleter.future;
    final installedAppsFuture = _installedAppsFuture;
    if (installedAppsFuture != null) {
      await installedAppsFuture;
    }
  }

  /// 查询来源库，按应用标识构建来源索引。
  Future<Map<String, AppInfo>> _queryAppInfos() async {
    final appInfos = await _appInfoDao.getAllAppInfos();
    final appInfosByAppId = <String, AppInfo>{};
    for (var item in appInfos) {
      appInfosByAppId[item.appId] = item;
    }
    return appInfosByAppId;
  }

  /// 从数据库重载来源并触发刷新
  Future<void> _reloadFromDb() async {
    final appInfos = await _queryAppInfos();
    state = AsyncData(ClipboardSourceState(
      appInfos: appInfos,
      installedApps: _current._installedApps,
    ));
  }

  /// 枚举本机已安装应用，并监听应用安装/卸载事件（仅 Android）
  Future<void> _loadInstalledApps() async {
    if (!isAndroid) {
      return;
    }
    final List<get_apps.AppMetaInfo> allApps;
    try {
      allApps = await _getAppsHelper.getAppsWithoutIcon();
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return;
    }
    final current = _current;
    final installed = <String, AppInfo>{};
    for (var item in allApps) {
      final existing = current._installedApps[item.appPackage];
      installed[item.appPackage] = AppInfo(
        id: 0,
        appId: item.appPackage,
        devId: _baseDevInfo.guid,
        name: item.appName,
        iconB64: existing?.iconB64 ?? '',
      );
    }
    final removedIds = current._installedApps.keys.where((appId) => !installed.containsKey(appId));
    state = AsyncData(ClipboardSourceState(
      appInfos: current._appInfos,
      installedApps: installed,
    ));
    for (var appId in removedIds) {
      final _ = _iconLoadFutures.remove(appId);
    }
    if (_appInstallStream == null) {
      _appInstallStream = _getAppsHelper.appActionReceiver().listen((_) {
        unawaited(_loadInstalledApps());
      });
      ref.onDispose(() => _appInstallStream?.cancel());
    }
  }

  /// 按需加载本机已安装应用图标并写入内存缓存，同一应用正在加载时复用同一 Future。
  Future<Uint8List?> ensureAppIcon(String appId) {
    final app = _current._installedApps[appId];
    if (app != null && app.iconB64.isNotEmpty) {
      return Future.value(app.iconBytes);
    }
    final loading = _iconLoadFutures[appId];
    if (loading != null) {
      return loading;
    }
    final future = _loadAppIcon(appId);
    _iconLoadFutures[appId] = future;
    unawaited(future.whenComplete(() {
      if (_iconLoadFutures[appId] == future) {
        _iconLoadFutures.remove(appId);
      }
    }));
    return future;
  }

  /// 从原生侧加载单个应用图标并更新已安装应用内存缓存。
  Future<Uint8List?> _loadAppIcon(String appId) async {
    try {
      var app = _current._installedApps[appId];
      if (app == null) {
        await loadFuture;
        app = _current._installedApps[appId];
      }
      if (app == null) {
        return null;
      }
      if (app.iconB64.isNotEmpty) {
        return app.iconBytes;
      }
      final bytes = await _getAppsHelper.getAppIcon(appId, size: _appIconSize).timeout(_appIconTimeout);
      if (bytes.isEmpty) {
        return null;
      }
      final current = _current;
      final currentApp = current._installedApps[appId];
      // 已安装列表被重新枚举后可能已不含该应用，此时仍把字节交还调用方展示
      if (currentApp == null) {
        return bytes;
      }
      final installed = Map<String, AppInfo>.of(current._installedApps);
      installed[appId] = currentApp.copyWith(iconB64: base64Encode(bytes));
      state = AsyncData(ClipboardSourceState(
        appInfos: current._appInfos,
        installedApps: installed,
      ));
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// 为来源信息补齐本机已安装应用图标，无法加载时保持原信息。
  Future<AppInfo> ensureAppInfoIcon(AppInfo appInfo) async {
    if (appInfo.iconB64.isNotEmpty) {
      return appInfo;
    }
    final bytes = await ensureAppIcon(appInfo.appId);
    if (bytes == null || bytes.isEmpty) {
      return appInfo;
    }
    return appInfo.copyWith(iconB64: base64Encode(bytes));
  }

  /// 新增或更新来源；[notify] 为 true 时写入同步操作记录
  Future<bool> addOrUpdate(AppInfo appInfo, [bool notify = false]) async {
    // 已缓存同 appId 且内容一致，直接视为成功
    if (_current.isCached(appInfo)) {
      return true;
    }
    final data = await _appInfoDao.getByUniqueIndex(
      appInfo.devId,
      appInfo.appId,
    );
    final savedAppInfo = data != null &&
            appInfo.iconB64.isEmpty &&
            data.iconB64.isNotEmpty
        // 远端可能只同步到来源名称，不能用空图标覆盖本地已有有效图标
        ? AppInfo(
            id: appInfo.id,
            appId: appInfo.appId,
            devId: appInfo.devId,
            name: appInfo.name,
            iconB64: data.iconB64,
          )
        : appInfo;
    var cnt = 0;
    if (data == null) {
      cnt = await _appInfoDao.addAppInfo(savedAppInfo);
    } else {
      cnt = await _appInfoDao.updateAppInfo(savedAppInfo);
    }
    final success = cnt > 0;
    if (!success) {
      return false;
    }
    final current = _current;

    current._appInfos[savedAppInfo.appId] = savedAppInfo;
    state = AsyncData(ClipboardSourceState(
      appInfos: current._appInfos,
      installedApps: current._installedApps,
    ));
    if (!notify) {
      return success;
    }
    // 通知其他设备同步数据
    final opMethod = data == null ? OpMethod.add : OpMethod.update;
    final opRecord = newOperationRecord(
      _snowflake,
      _baseDevInfo,
      .appInfo,
      opMethod,
      savedAppInfo.id,
    );
    await _opRecordDao.add(opRecord);
    await _syncPushNotifier.pushRecord(opRecord);
    return success;
  }

  /// 清理无历史记录引用的来源，并重载来源库
  Future<void> removeNotUsed() async {
    await _appInfoDao.removeNotUsed();
    await _reloadFromDb();
  }
}
