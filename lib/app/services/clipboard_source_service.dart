import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clipshare/app/data/enums/module.dart';
import 'package:clipshare/app/data/enums/op_method.dart';
import 'package:clipshare/app/data/models/local_app_info.dart';
import 'package:clipshare/app/data/repository/entity/tables/app_info.dart' as my_app_info;
import 'package:clipshare/app/data/repository/entity/tables/operation_record.dart';
import 'package:clipshare/app/services/config_service.dart';
import 'package:clipshare/app/services/db_service.dart';
import 'package:get/get.dart';
import 'package:get_apps/get_apps.dart';
import 'package:get_apps/models.dart';

typedef MyAppInfo = my_app_info.AppInfo;

class ClipboardSourceService extends GetxService {
  final _dbService = Get.find<DbService>();
  final _appConfig = Get.find<ConfigService>();
  final _getAppsHelper = GetApps();
  Stream<ActionNotification>? _appInstallStream;
  final _loadCompleter = Completer();
  static const _appIconSize = 96;
  final _iconLoadFutures = <String, Future<Uint8List?>>{};

  Future get loadFuture => _loadCompleter.future;

  //appId -> MyAppInfo
  final _appInfos = <String, MyAppInfo>{}.obs;

  //appId -> LocalAppInfo
  final _installedApps = <String, LocalAppInfo>{}.obs;

  List<LocalAppInfo> get installedApps => _installedApps.values.toList();

  List<MyAppInfo> get appInfos => _appInfos.values.toList(growable: false)..sort((a, b) => a.name.compareTo(b.name));

  Future<ClipboardSourceService> init() async {
    await _loadAll();
    return this;
  }

  Future<void> _loadAll() async {
    await _loadClipboardSource();
    //这里不要await，否则会占用大量时间导致应用卡第一屏
    _loadInstalledApps().whenComplete(() => _loadCompleter.complete());
  }

  Future<void> _loadClipboardSource() async {
    final tmpMap = <String, MyAppInfo>{};
    var appInfos = await _dbService.appInfoDao.getAllAppInfos();
    for (var item in appInfos) {
      tmpMap[item.appId] = item;
    }
    _appInfos.clear();
    _appInfos.addAll(tmpMap);
    var idSet = tmpMap.values.map((item) => item.appId).toSet();
    my_app_info.AppInfoExt.removeWhere((appId, _) => !idSet.contains(appId));
  }

  Future<void> _loadInstalledApps() async {
    if (!Platform.isAndroid) {
      return;
    }
    final allApps = await _getAppsHelper.getAppsWithoutIcon();
    final nextApps = <String, LocalAppInfo>{};
    for (var item in allApps) {
      final existing = _installedApps[item.appPackage];
      if (existing != null && existing.isSystemApp == item.isSystemApp) {
        existing.name = item.appName;
        nextApps[item.appPackage] = existing;
      } else {
        nextApps[item.appPackage] = LocalAppInfo(
          isSystemApp: item.isSystemApp,
          id: 0,
          appId: item.appPackage,
          devId: _appConfig.device.guid,
          name: item.appName,
          iconB64: existing?.iconB64 ?? "",
        );
      }
    }
    final removedIds = _installedApps.keys.where((id) => !nextApps.containsKey(id)).toList();
    _installedApps.clear();
    _installedApps.addAll(nextApps);
    for (var appId in removedIds) {
      _iconLoadFutures.remove(appId);
      my_app_info.AppInfoExt.removeWhere((id, _) => id == appId);
    }
    if (_appInstallStream == null) {
      _appInstallStream = _getAppsHelper.appActionReceiver();
      _appInstallStream!.listen((notification) async {
        await _loadInstalledApps();
      });
    }
  }

  /// 按需加载本地应用图标并写入内存缓存，同一应用正在加载时复用同一个 Future
  Future<Uint8List?> ensureAppIcon(String appId) {
    final app = _installedApps[appId];
    if (app == null) {
      return Future.value(null);
    }
    if (app.iconB64.isNotEmpty) {
      return Future.value(app.iconBytes);
    }
    final loading = _iconLoadFutures[appId];
    if (loading != null) {
      return loading;
    }
    final future = _loadAppIcon(appId);
    _iconLoadFutures[appId] = future;
    future.whenComplete(() {
      _iconLoadFutures.remove(appId);
    });
    return future;
  }

  Future<Uint8List?> _loadAppIcon(String appId) async {
    try {
      final bytes = await _getAppsHelper.getAppIcon(appId, size: _appIconSize);
      if (bytes.isEmpty) {
        return null;
      }
      final app = _installedApps[appId];
      if (app == null) {
        return null;
      }
      app.iconB64 = base64Encode(bytes);
      my_app_info.AppInfoExt.removeWhere((id, _) => id == appId);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Future<bool> addOrUpdate(MyAppInfo appInfo, [bool notify = false]) async {
    //如果已缓存该app信息，直接返回
    if (isCached(appInfo)) {
      return true;
    }
    final data = await _dbService.appInfoDao.getByUniqueIndex(appInfo.devId, appInfo.appId);
    final savedAppInfo = data != null && appInfo.iconB64.isEmpty && data.iconB64.isNotEmpty
        // 远端可能只同步到来源名称，不能用空图标覆盖本地已有的有效图标。
        ? MyAppInfo(
            id: appInfo.id,
            appId: appInfo.appId,
            devId: appInfo.devId,
            name: appInfo.name,
            iconB64: data.iconB64,
          )
        : appInfo;
    var cnt = 0;
    if (data == null) {
      cnt = await _dbService.appInfoDao.addAppInfo(savedAppInfo);
    } else {
      cnt = await _dbService.appInfoDao.updateAppInfo(savedAppInfo);
    }
    final success = cnt > 0;
    if (!success) {
      return false;
    }
    _appInfos[savedAppInfo.appId] = savedAppInfo;
    if (!notify) {
      return success;
    }
    final opMethod = data == null ? OpMethod.add : OpMethod.update;
    //通知其他设备更新数据
    _dbService.opRecordDao.addAndNotify(
      OperationRecord.fromSimple(
        Module.appInfo,
        opMethod,
        appInfo.id.toString(),
      ),
    );
    return cnt > 0;
  }

  ///判断是否缓存某 app 信息
  bool isCached(MyAppInfo appInfo) {
    if (!_appInfos.containsKey(appInfo.appId)) {
      return false;
    }
    //判断内容是否相同（不含id）
    return appInfo.hasSameContent(_appInfos[appInfo.appId]);
  }

  MyAppInfo? getAppInfoByAppId(String? appId) {
    if (appId == null) return null;
    if (_appInfos.containsKey(appId)) {
      return _appInfos[appId];
    }
    if (_installedApps.containsKey(appId)) {
      return _installedApps[appId];
    }
    return null;
  }

  Future<void> removeNotUsed() async {
    await _dbService.appInfoDao.removeNotUsed();
    await _loadClipboardSource();
  }
}
