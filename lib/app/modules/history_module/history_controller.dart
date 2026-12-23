import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clipshare/app/data/enums/transport_protocol.dart';
import 'package:clipshare/app/data/enums/multi_window_tag.dart';
import 'package:clipshare/app/data/models/dev_info.dart';
import 'package:clipshare/app/data/models/rule/rule_apply_result.dart';
import 'package:clipshare/app/data/models/search_filter.dart';
import 'package:clipshare/app/data/models/version.dart';
import 'package:clipshare/app/data/repository/entity/tables/device.dart';
import 'package:clipshare/app/handlers/sync/abstract_data_sender.dart';
import 'package:clipshare/app/listeners/dev_alive_listener.dart';
import 'package:clipshare/app/listeners/device_remove_listener.dart';
import 'package:clipshare/app/listeners/screen_opened_listener.dart';
import 'package:clipshare/app/listeners/sync_listener.dart';
import 'package:clipshare/app/listeners/tag_changed_listener.dart';
import 'package:clipshare/app/modules/rules_module/rules_controller.dart';
import 'package:clipshare/app/services/device_service.dart';
import 'package:clipshare/app/utils/extensions/history_data_extension.dart';
import 'package:clipshare/app/utils/extensions/number_extension.dart';
import 'package:clipshare/app/utils/extensions/string_extension.dart';
import 'package:clipshare/app/utils/global.dart';
import 'package:clipshare/app/widgets/filter/history_filter.dart';
import 'package:clipshare/app/widgets/loading.dart';
import 'package:flutter_image_gallery_saver/flutter_image_gallery_saver.dart';
import 'package:path/path.dart' as p;
import 'package:clipshare/app/utils/notify_util.dart';
import 'package:clipshare_clipboard_listener/clipboard_manager.dart';
import 'package:clipshare_clipboard_listener/enums.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:clipshare/app/data/enums/history_content_type.dart';
import 'package:clipshare/app/data/enums/module.dart';
import 'package:clipshare/app/data/enums/msg_type.dart';
import 'package:clipshare/app/data/enums/op_method.dart';
import 'package:clipshare/app/data/enums/translation_key.dart';
import 'package:clipshare/app/data/models/clip_data.dart';
import 'package:clipshare/app/data/models/message_data.dart';
import 'package:clipshare/app/data/repository/entity/tables/app_info.dart';
import 'package:clipshare/app/data/repository/entity/tables/history.dart';
import 'package:clipshare/app/data/repository/entity/tables/history_tag.dart';
import 'package:clipshare/app/data/repository/entity/tables/operation_record.dart';
import 'package:clipshare/app/data/repository/entity/tables/operation_sync.dart';
import 'package:clipshare/app/listeners/history_data_listener.dart';
import 'package:clipshare/app/services/channels/android_channel.dart';
import 'package:clipshare/app/services/channels/clip_channel.dart';
import 'package:clipshare/app/services/channels/multi_window_channel.dart';
import 'package:clipshare/app/services/clipboard_source_service.dart';
import 'package:clipshare/app/services/config_service.dart';
import 'package:clipshare/app/services/db_service.dart';
import 'package:clipshare/app/services/transport/socket_service.dart';
import 'package:clipshare/app/services/tag_service.dart';
import 'package:clipshare/app/utils/constants.dart';
import 'package:clipshare/app/utils/extensions/file_extension.dart';
import 'package:clipshare/app/utils/extensions/platform_extension.dart';
import 'package:clipshare/app/utils/extensions/time_extension.dart';
import 'package:clipshare/app/utils/file_util.dart';
import 'package:clipshare/app/utils/log.dart';
import 'package:clipshare/app/utils/permission_helper.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:synchronized/synchronized.dart';

class HistoryController extends GetxController with WidgetsBindingObserver implements HistoryDataObserver, SyncListener, ScreenOpenedObserver, DeviceRemoveListener, DevAliveListener, TagChangedListener {
  final appConfig = Get.find<ConfigService>();
  final dbService = Get.find<DbService>();
  final sktService = Get.find<SocketService>();
  final multiWindowChannelService = Get.find<MultiWindowChannelService>();
  final androidChannelService = Get.find<AndroidChannelService>();
  final clipChannelService = Get.find<ClipChannelService>();
  final sourceService = Get.find<ClipboardSourceService>();
  final tagService = Get.find<TagService>();
  final devService = Get.find<DeviceService>();
  final ruleController = Get.find<RulesController>();

  //region 属性
  final String tag = "HistoryController";
  final imageSaver = ImageGallerySaver();

  var _exporting = false;

  bool get exporting => _exporting;
  var _cancelExporting = false;

  bool get cancelExporting => _cancelExporting;

  ///不要直接操作这个list，请操作 _tempList 并执行 debounceUpdate() 方法以进行防抖更新
  final List<ClipData> list = List.empty(growable: true);

  ///需要更新并复制的最新的数据 id
  int? _missingDataCopyMsg;

  ///onChange事件锁
  final _onChangeLock = Lock();

  ///获取最新的一条数据，如果 tmpList 和 list 都有数据就判断时间，否则返回不为空的
  History? get last {
    var tmpSortedList = [..._tempList];
    tmpSortedList.sort((a, b) => b.data.id.compareTo(a.data.id));
    final tmpLast = tmpSortedList.isEmpty ? null : tmpSortedList[0];
    tmpSortedList = [...list];
    tmpSortedList.sort((a, b) => b.data.id.compareTo(a.data.id));
    final lstLast = list.isEmpty ? null : list[0].data;
    if (tmpLast == null && lstLast == null) return null;
    if (tmpLast != null && lstLast != null) {
      if (DateTime.parse(tmpLast.data.time).isAfter(DateTime.parse(lstLast.time))) {
        return tmpLast.data;
      } else {
        return lstLast;
      }
    }
    if (tmpLast != null) return tmpLast.data;
    return lstLast;
  }

  bool updating = false;
  final _loading = true.obs;

  bool get loading => _loading.value;
  Timer? _debounce;

  bool _screenUnlocked = true;

  //熄屏后的数据同步
  History? _syncDataOnScreenOff;

  //防止短时间内频繁刷新ui的临时缓冲列表
  final List<ClipData> _tempList = List.empty(growable: true);
  final _allDevices = <Device>[].obs;
  final _allTagNames = <String>[].obs;
  late final HistoryFilterController filterController;
  final filterLoading = true.obs;
  final _listContentType = HistoryContentType.all.obs;

  Set<String> get selectedTags => Set.of(filterController.selectedTags);

  Set<String> get selectedDevIds => Set.of(filterController.selectedDevIds);

  Set<String> get selectedAppIds => Set.of(filterController.selectedAppIds);

  String get searchStartDate => filterController.startDate.value;

  String get searchEndDate => filterController.endDate.value;

  bool get searchOnlyNoSync => filterController.onlyNoSync.value;

  HistoryContentType get searchType => filterController.selectedType.value;

  HistoryContentType get listContentType => _listContentType.value;

  String get typeValue => HistoryContentType.typeMap.keys.contains(searchType.label) ? HistoryContentType.typeMap[searchType.label]! : "";

  SearchFilter get searchFilter => filterController.filter;

  bool get hasActiveFilter => searchFilter.toString() != SearchFilter().toString();

  //endregion

  //region 生命周期
  @override
  void onInit() {
    super.onInit();
    //监听生命周期
    WidgetsBinding.instance.addObserver(this);
    ScreenOpenedListener.inst.register(this);
    sktService.connRegService.addDevAliveListener(this);
    devService.addDevRemoveListener(this);
    tagService.addListener(this);
    //更新上次复制的记录
    updateLatestLocalClip().then((his) {
      //添加同步监听
      DataSender.addSyncListener(Module.history, this);
      //刷新列表
      initFilterController();
      //剪贴板监听注册
      HistoryDataListener.inst.register(this);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.resumed && Platform.isAndroid) {
      debounceUpdate();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    ScreenOpenedListener.inst.remove(this);
    DataSender.removeSyncListener(Module.history, this);
    sktService.connRegService.removeDevAliveListener(this);
    devService.removeDevRemoveListener(this);
    tagService.removeListener(this);
    if (!filterLoading.value) {
      filterController.dispose();
    }
    super.dispose();
  }

  //endregion

  //region 页面方法
  ///移除数据
  void removeById(int id) {
    _tempList.removeWhere(
      (item) => item.data.id == id,
    );
    debounceUpdate();
  }

  ///更新页面数据
  void updateData(
    bool Function(History history) where,
    void Function(History history) cb, [
    bool shouldRefresh = false,
  ]) {
    for (var i = 0; i < _tempList.length; i++) {
      final item = _tempList[i];
      //查找符合条件的数据
      if (where(item.data)) {
        //更新数据
        cb(item.data);
      }
    }
    if (shouldRefresh) {
      refreshData();
    } else {
      debounceUpdate();
    }
  }

  ///重新加载列表
  Future<void> refreshData({bool showLoading = true}) {
    final nextContentType = searchType;
    if (showLoading) {
      _loading.value = true;
    }
    if (nextContentType != HistoryContentType.image && _listContentType.value == HistoryContentType.image) {
      _listContentType.value = nextContentType;
    }
    final future = filterLoading.value || !hasActiveFilter ? dbService.historyDao.getHistoriesTop100(appConfig.userId, []) : dbService.historyDao.getHistoriesPageByFilter(appConfig.userId, searchFilter, false);
    return future.then((lst) {
      _tempList.assignAll(ClipData.fromList(lst));
      debounceUpdate(nextContentType);
    });
  }

  Future<List<ClipData>> loadData(int? minId) {
    final future = filterLoading.value || !hasActiveFilter
        ? dbService.historyDao.getHistoriesPage(appConfig.userId, minId ?? 0, [])
        : dbService.historyDao.getHistoriesPageByWhere(
            appConfig.userId,
            minId ?? 0,
            filterController.content.value,
            typeValue,
            selectedTags.toList(),
            selectedDevIds.toList(),
            selectedAppIds.toList(),
            searchStartDate,
            searchEndDate,
            searchOnlyNoSync,
            true,
          );
    return future.then((list) => ClipData.fromList(list));
  }

  Future<void> initFilterController() async {
    await loadSearchCondition();
    filterController = HistoryFilterController(
      allDevices: _allDevices,
      allTagNames: _allTagNames,
      allSources: sourceService.appInfos,
      isBigScreen: !appConfig.isSmallScreen,
      loadSearchCondition: loadSearchCondition,
      showContentTypeFilter: true,
      onChanged: (filter) {
        refreshData();
      },
      onSearchBtnClicked: refreshData,
      filter: SearchFilter(),
      onExportBtnClicked: () => export(
        (lastId) => dbService.historyDao.getHistoriesPageByFilter(
          appConfig.userId,
          searchFilter,
          true,
          lastId,
        ),
      ),
    );
    filterLoading.value = false;
    refreshData();
  }

  Future<void> loadSearchCondition() async {
    await dbService.historyTagDao.getAllTagNames().then((lst) {
      _allTagNames.value = lst;
    });
    await dbService.deviceDao.getAllDevices(appConfig.userId).then((lst) {
      var tmpLst = List<Device>.empty(growable: true);
      tmpLst.add(appConfig.device);
      tmpLst.addAll(lst);
      _allDevices.value = tmpLst;
    });
  }

  void loadFromExternalParams(String? devId, String? tagName) {
    if (filterLoading.value) {
      return;
    }
    if (devId != null) {
      selectedDevIds.assignAll({devId});
      if (tagName == null) {
        selectedTags.clear();
      }
    }
    if (tagName != null) {
      selectedTags.assignAll({tagName});
      if (devId == null) {
        selectedDevIds.clear();
      }
    }
    refreshData();
  }

  ///更新上次复制的内容
  Future<History?> updateLatestLocalClip() {
    return dbService.historyDao.getLatestLocalClip(appConfig.userId);
  }

  ///防抖更新页面
  void debounceUpdate([HistoryContentType? contentType]) {
    // 如果已有计时器，则取消它
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    // 重新设置计时器，延迟 200 毫秒执行
    _debounce = Timer(200.ms, () {
      final lst = [..._tempList];
      lst.sort((a, b) => b.data.compareTo(a.data));
      if (contentType != null && contentType != HistoryContentType.image) {
        _listContentType.value = contentType;
      }
      list
        ..clear()
        ..addAll(lst);
      if (contentType == HistoryContentType.image) {
        _listContentType.value = HistoryContentType.image;
      }
      if (loading) {
        _loading.value = false;
      }
      update();
    });
  }

  ///通知子窗体更新
  void notifyHistoryWindow() {
    if (PlatformExt.isMobile) return;
    if (appConfig.historyWindow == null) return;
    // 异步调用前捕获窗口 id：notify 有多个调用点，并发批量到达时回调里再取
    // historyWindow 可能已被前一个 catchError 置空，! 会抛 null check
    final deadWindowId = appConfig.historyWindow!.windowId;
    multiWindowChannelService.notify(deadWindowId);
  }

  ///更新并复制最新的数据
  ///场景：同步缺失数据时，如果同步到最新（比当前本地的）的数据就自动复制
  void setMissingDataCopyMsg(Map<String, dynamic> opRecord, [bool fromStorage = false]) {
    final syncData = opRecord["data"];
    Map<dynamic, dynamic> data = {};
    if (syncData is String) {
      data = jsonDecode(syncData);
    } else {
      data = syncData;
    }
    final history = History.fromJson(data.cast<String, dynamic>());
    //比本地的记录旧，跳过
    if (last != null && history.id < last!.id) {
      return;
    }
    var type = history.getCopyType();
    if (!history.canCopy || type == null) {
      //不可复制，跳过
      return;
    }
    if (fromStorage) {
      var copy = false;
      if (type != ClipboardContentType.image || appConfig.autoCopyImageAfterSync) {
        history.copyContent();
        copy = true;
      }
      if (_screenUnlocked == false && copy) {
        _syncDataOnScreenOff = history;
      }
    } else {
      _missingDataCopyMsg = history.id;
    }
  }

  //endregion

  //region 同步与监听
  @override
  Future ackSync(MessageData msg) async {
    var send = msg.send;
    var data = msg.data;
    var opSync = OperationSync(
      opId: data["id"],
      devId: send.guid,
      uid: appConfig.userId,
    );
    //记录同步记录
    await dbService.opSyncDao.add(opSync);
    //更新本地历史记录为已同步
    var opId = msg.data["id"].toString().toInt();
    //todo 优化 ack 方式
    final opRecord = await dbService.opRecordDao.getById(opId);
    final hisId = opRecord?.data.toInt();
    if (hisId == null) {
      logger.warn(tag, "not found history id: opId = $opId");
      return;
    }
    return dbService.historyDao.setSync(hisId, true).then((_) {
      for (var clip in _tempList) {
        if (clip.data.id.toString() == hisId.toString()) {
          clip.data.sync = true;
          debounceUpdate();
          break;
        }
      }
    });
  }

  Future f = Future.value();

  @override
  Future<void> onChanged(HistoryContentType type, String content, ClipboardSource? source) async {
    if (content.isEmpty) {
      return;
    }
    _onChangeLock.synchronized(
      () => _onChanged(type, content, source).catchError(
        (err, stack) {
          logger.warn(tag, "onChanged $err, $stack");
        },
      ),
    );
  }

  Future<void> _onChanged(HistoryContentType type, String content, ClipboardSource? source) async {
    //和上次复制的内容相同
    if (last?.type == type.value && last?.content == content) {
      return;
    }
    if (content.isEmpty) {
      return;
    }
    int size = content.length;
    switch (type) {
      case HistoryContentType.text:
        if (_checkExceedMaxLength(size)) {
          return;
        }
        break;
      case HistoryContentType.image:
        //如果上次也是复制的图片/文件，判断其md5与本次比较，若相同则跳过
        if (last?.type == HistoryContentType.image.value) {
          var md51 = await File(last!.content).md5;
          var md52 = await File(content).md5;
          //两次的图片存在且相同，跳过。
          if (md51 == md52 && md51 != null) {
            return;
          }
        }
        //移动到设置的路径然后删除临时文件
        var tempFile = File(content);
        size = await tempFile.length();
        var newPath = "${Platform.isAndroid ? appConfig.androidPrivatePicturesPath : appConfig.screenShotStorePath}/${tempFile.fileName}";
        var newFile = File(newPath);
        //todo 如果开启了自定义图片保存以及截图复制，是否会导致冲突？
        FileUtil.moveFile(content, newPath);
        content = newFile.normalizePath;
        break;
      case HistoryContentType.notification:
        if (!appConfig.enableRecordNotification) {
          logger.warn(tag, "Not allow to record notification");
          return;
        }
        break;
      default:
    }

    var applyResult = await ruleController.apply(type, content, source);
    if (applyResult.result?.isDropped ?? false) {
      //截取最大长度
      final logContent = "${content.substringMinLen(0, 20)}...";
      //丢弃
      logger.info(tag, "content: $logContent，dropped");
      return;
    }
    final extracted = applyResult.result?.extractedContent;
    if (extracted.isNotNullAndEmpty) {
      clipboardManager.copy(ClipboardContentType.text, extracted!);
    }
    switch (type) {
      case HistoryContentType.image:
        content = applyResult.result?.content ?? content;
        break;
      case HistoryContentType.notification:
        content = jsonEncode({
          "title": applyResult.result?.title ?? TranslationKey.unknown.tr,
          "content": applyResult.result?.content ?? TranslationKey.unknown.tr,
        });
        break;
      default:
    }
    var history = History(
      id: appConfig.snowflake.nextId(),
      uid: appConfig.userId,
      devId: appConfig.devInfo.guid,
      time: DateTime.now().toString(),
      content: content,
      type: type.value,
      size: size,
      source: source?.id,
      extracted: extracted,
    );
    if (appConfig.sourceRecord || type == HistoryContentType.notification) {
      if (source != null) {
        await sourceService.addOrUpdate(
          AppInfo(
            id: appConfig.snowflake.nextId(),
            appId: source.id,
            devId: appConfig.device.guid,
            name: source.name,
            iconB64: source.iconB64 ?? "",
          ),
          true,
        );
      }
    } else {
      history.source = null;
    }
    await addData(history, applyResult.result, true);
  }

  ///检查是否超出最大长度
  bool _checkExceedMaxLength(int n) {
    final maxLength = appConfig.recordMaxLength;
    //超出设定大小则忽略
    if (maxLength > 0 && n > maxLength) {
      logger.warn(tag, "Record length $n > RecordMaxLength($maxLength)");
      return true;
    }
    return false;
  }

  ///抽取历史数据的map，因为有可能是 map，后续需要反序列化为操作记录
  Map<dynamic, dynamic> _extractHistoryData(dynamic data) {
    Map<dynamic, dynamic> syncData = {};
    if (syncData is String) {
      syncData = jsonDecode(data);
    } else {
      syncData = data;
    }
    return syncData;
  }

  ///抽取内容（如果是文件，内容是一个 map）
  dynamic _extractHistoryContent(Map<String, dynamic> historyMap) {
    dynamic historyContent = historyMap["content"];
    if (historyContent is Map) {
      historyMap["content"] = "";
    }
    return historyContent;
  }

  ///更新置顶状态
  Future<void> _updateHistoryTop(History history) {
    return dbService.historyDao.setTop(history.id, history.top).then((v) {
      //更新页面
      updateData(
        (h) => h.id == history.id,
        (his) => his.top = history.top,
      );
    });
  }

  ///处理同步记录中的二进制内容
  Future<void> _processData(History history, dynamic historyContent, OpMethod method, DevInfo sender) async {
    if ([OpMethod.add, OpMethod.update].contains(method)) {
      switch (HistoryContentType.parse(history.type)) {
        case HistoryContentType.image:
          var fileName = historyContent["fileName"];
          var data = historyContent["data"].cast<int>();
          var path = "${appConfig.fileStorePath}/$fileName";
          if (Platform.isAndroid) {
            if (appConfig.saveToPictures) {
              path = "${Constants.androidPicturesPath}/${Constants.appName}/$fileName";
            } else {
              path = "${appConfig.imageStorePath}/$fileName";
            }
            logger.debug(tag, "newPath $path");
            //如果没有权限则请求
            if (!(await PermissionHelper.testAndroidStoragePerm())) {
              await PermissionHelper.reqAndroidStoragePerm();
            }
          }
          if (Platform.isIOS) {
            if (appConfig.saveToPictures) {
              if (await PermissionHelper.checkIOSPhotoPermission()) {
                await imageSaver.saveImage(Uint8List.fromList(data));
              } else {
                Global.showTipsDialog(context: Get.context!, text: TranslationKey.noPhotoPermission.tr);
              }
            }
          }
          history.content = path;
          var file = File(path);
          await file.parent.create(recursive: true);
          if (!file.existsSync()) {
            file.writeAsBytesSync(data);
            if (appConfig.saveToPictures) {
              androidChannelService.notifyMediaScan(path);
            }
          }
          break;
        case HistoryContentType.notification:
          if (appConfig.enableShowMobileNotification) {
            final now = DateTime.now();
            final hisTime = DateTime.parse(history.time);
            final offsetMs = now.difference(hisTime).inMilliseconds.abs();
            logger.info(tag, "show mobile notification, time offset ${offsetMs}ms");
            const maxTimeoutMs = 10000;
            if (offsetMs <= maxTimeoutMs) {
              try {
                final json = jsonDecode(history.content);
                final pkgName = json["pkg"];
                final appInfo = await _getNotificationAppInfo(history, pkgName, sender);
                Uri? iconUri;
                if (appInfo != null) {
                  final documentsPath = appConfig.documentsPath;
                  final file = File(p.join(documentsPath, "appIcons", "${appInfo.appId}.png"));
                  if (!await file.exists()) {
                    await file.parent.create(recursive: true);
                    await file.writeAsBytes(appInfo.iconBytes);
                  }
                  iconUri = file.uri;
                }
                print(appInfo);
                final notificationTitle = json["title"] ?? "";
                final notificationContent = json["content"] ?? "";
                const notifyKey = "showMobileNotify";
                final notifyId = await NotifyUtil.notify(
                  title: notificationTitle,
                  content: notificationContent,
                  key: notifyKey,
                  notificationLogoUri: iconUri,
                );
                if (notifyId != null) {
                  Future.delayed(2.s, () {
                    NotifyUtil.cancel(notifyKey, notifyId);
                  });
                }
              } catch (err, stack) {
                logger.error(tag, "show mobile notification error: $err, $stack");
              }
            } else {
              logger.debug(tag, "The sync notification is outdated (${offsetMs}ms exceeds ${maxTimeoutMs}ms), skipping.");
            }
          }
          break;
        default:
          break;
      }
    }
  }

  Future<AppInfo?> _getNotificationAppInfo(History history, String? pkgName, DevInfo sender) async {
    final appId = (history.source ?? pkgName)?.toString();
    if (appId == null || appId.isEmpty) {
      return null;
    }
    var appInfo = sourceService.getAppInfoByAppId(appId);
    if (appInfo != null) {
      return _fillLocalAppIcon(appInfo);
    }
    try {
      await DataSender.sendDataByDevId(
        sender.guid,
        MsgType.reqAppInfo,
        {"appId": appId},
      );
    } catch (err, stack) {
      logger.warn(tag, "request notification app info failed: $err, $stack");
      return null;
    }
    const maxWaitTimes = 10;
    for (var i = 0; i < maxWaitTimes; i++) {
      await Future.delayed(200.ms);
      appInfo = sourceService.getAppInfoByAppId(appId);
      if (appInfo != null) {
        return _fillLocalAppIcon(appInfo);
      }
    }
    return null;
  }

  /// 本地已安装应用图标未加载时按需补齐，已有图标的来源信息直接返回
  Future<AppInfo> _fillLocalAppIcon(AppInfo appInfo) async {
    if (appInfo.iconB64.isNotEmpty) {
      return appInfo;
    }
    final bytes = await sourceService.ensureAppIcon(appInfo.appId);
    if (bytes == null || bytes.isEmpty || appInfo.iconB64.isNotEmpty) {
      return appInfo;
    }
    return AppInfo(
      id: appInfo.id,
      appId: appInfo.appId,
      devId: appInfo.devId,
      name: appInfo.name,
      iconB64: base64Encode(bytes),
    );
  }

  Future<int> _process2Db(History history, OpMethod method, bool loadingMissingData, bool notify) async {
    var cnt = 0;
    final type = ClipboardContentType.parse(history.type);
    switch (method) {
      case OpMethod.add:
        if (type == ClipboardContentType.text && _checkExceedMaxLength(history.size)) {
          //超出设定大小则忽略
          return 0;
        }
        cnt = await addData(history, null, false, notify);
        //不是缺失数据的同步时放入本地剪贴板，如果是缺失数据但是需要豁免的也放行
        if (!loadingMissingData || _missingDataCopyMsg == history.id) {
          var type = history.getCopyType();
          if (!history.canCopy || type == null) {
            //不可复制，跳过
            break;
          }

          var copy = false;
          if (type != ClipboardContentType.image || appConfig.autoCopyImageAfterSync) {
            history.copyContent();
            copy = true;
          }
          if (_screenUnlocked == false && copy) {
            _syncDataOnScreenOff = history;
          }
          if (_missingDataCopyMsg == history.id) {
            _missingDataCopyMsg = null;
          }
        }
        break;
      case OpMethod.delete:
        cnt = await dbService.historyDao.delete(history.id).then((cnt) {
          if (cnt == null || cnt == 0) return 0;
          sourceService.removeNotUsed();
          _tempList.removeWhere((element) => element.data.id == history.id);
          debounceUpdate();
          return cnt;
        });
        break;
      case OpMethod.update:
        cnt = await dbService.historyDao.updateHistory(history).then((cnt) {
          if (cnt == 0) return 0;
          var i = _tempList.indexWhere((element) => element.data.id == history.id);
          if (i == -1) return cnt;
          _tempList[i] = ClipData(history);
          debounceUpdate();
          return cnt;
        });
        break;
      default:
    }
    return cnt;
  }

  @override
  Future<void> onSync(MessageData msg) async {
    //抽取历史记录的map内容，然后将data赋值为空（操作记录反序列化里面data是字符串）
    final historyMap = _extractHistoryData(msg.data["data"]).cast<String, dynamic>();
    msg.data["data"] = "";

    var opRecord = OperationRecord.fromJson(msg.data);

    //处理历史记录内容，如果该记录是文件，content字段里面是一个map需要做转换
    dynamic historyContent = _extractHistoryContent(historyMap);

    //反序列化为对象
    History history = History.fromJson(historyMap);
    history.sync = true;
    if (opRecord.module == Module.historyTop) {
      //更新数据库
      return _updateHistoryTop(history);
    }

    await _processData(history, historyContent, opRecord.method, msg.send);
    final cnt = await _process2Db(history, opRecord.method, msg.key == MsgType.missingData, true);
    if (cnt <= 0) return;
    notifyHistoryWindow();
    //将同步过来的数据添加到本地操作记录
    dbService.opRecordDao.add(opRecord.copyWith(data: history.id.toString()));
  }

  @override
  Future<void> onStorageSync(Map<String, dynamic> map, Device sender, bool loadingMissingData) async {
    //抽取历史记录的map内容，然后将data赋值为空（操作记录反序列化里面data是字符串）
    final historyMap = _extractHistoryData(map["data"]).cast<String, dynamic>();
    map["data"] = "";

    var opRecord = OperationRecord.fromJson(map);

    //处理历史记录内容，如果该记录是文件，content字段里面是一个map需要做转换
    dynamic historyContent = _extractHistoryContent(historyMap);

    //反序列化为对象
    History history = History.fromJson(historyMap);
    history.sync = true;
    if (opRecord.module == Module.historyTop) {
      //更新数据库
      return _updateHistoryTop(history);
    }

    await _processData(history, historyContent, opRecord.method, DevInfo.fromDevice(sender));
    final cnt = await _process2Db(history, opRecord.method, loadingMissingData, false);
    if (cnt <= 0) return;
    notifyHistoryWindow();
    //将同步过来的数据添加到本地操作记录
    await dbService.opRecordDao.add(
      opRecord.copyWith(
        data: history.id.toString(),
        storageSync: true,
      ),
    );
  }

  ///添加页面和数据库数据
  Future<int> addData(History history, RuleApplyResult? applyResult, bool shouldSync, [bool notify = true]) async {
    var clip = ClipData(history);
    final contentType = HistoryContentType.parse(history.type);
    if (appConfig.sendBroadcastOnAdd) {
      final devService = Get.find<DeviceService>();
      androidChannelService.sendHistoryChangedBroadcast(contentType, history.content, history.devId, devService.getName(history.devId));
    }
    var cnt = await dbService.historyDao.add(clip.data);
    if (cnt <= 0) return cnt;
    notifyHistoryWindow();
    _tempList.add(clip);
    debounceUpdate();
    if (!shouldSync) {
      final source = history.source;
      final appInfo = sourceService.getAppInfoByAppId(source);
      //若同步的数据有来源信息但是本地未缓存，则请求同步该来源信息
      if (source != null && appInfo == null) {
        DataSender.sendDataByDevId(
          history.devId,
          MsgType.reqAppInfo,
          {"appId": source},
        );
      }
      return cnt;
    }
    //添加历史操作记录
    var opRecord = OperationRecord.fromSimple(
      Module.history,
      OpMethod.add,
      history.id.toString(),
    );
    final syncDisabled = applyResult?.isSyncDisabled ?? false;
    if (!syncDisabled) {
      //允许同步
      if (notify) {
        await dbService.opRecordDao.addAndNotify(opRecord);
        //若启用存储同步检查是否同步成功
        if (appConfig.enableStorageSync) {
          final record = await dbService.opRecordDao.getById(opRecord.id);
          if (record != null && record.storageSync == true) {
            await dbService.historyDao.setSync(history.id, true).then((_) {
              for (var clip in _tempList) {
                if (clip.data.id.toString() == history.id.toString()) {
                  clip.data.sync = true;
                  debounceUpdate();
                  break;
                }
              }
            });
          }
        }
      } else {
        await dbService.opRecordDao.add(opRecord);
      }
    }

    //region update source on Android
    if (Platform.isAndroid && shouldSync && appConfig.sourceRecordViaDumpsys) {
      var start = DateTime.now();
      clipboardManager.getLatestWriteClipboardSource().then((source) async {
        logger.debug(tag, "source $source");
        if (source == null) return;
        //一般获取时间不会超过2s，超过该时间视为无效
        final isTimeout = source.isTimeout(2000);
        logger.debug(tag, "source time: ${source.time?.toString()}, timeout: $isTimeout");
        var end = DateTime.now();
        logger.debug(tag, "source: ${source.name}, offset: ${end.difference(start).inMilliseconds}");
        if (isTimeout) {
          return;
        }
        final offset = 500.ms;
        final historyCreateTime = DateTime.parse(history.time);
        //如果获取的最新的剪贴板时间不在指定的误差时间，则跳过 todo 考虑提供设置项自行设置
        if (!(source.time?.isWithinRange(offset, historyCreateTime) ?? false)) {
          logger.debug(tag, "latest write clipboard source not in range(${offset.inMilliseconds}ms) time: ${source.time}, id: ${source.id}");
          return;
        }

        history.source = source.id;
        // add source icon
        sourceService.addOrUpdate(
          AppInfo(
            id: appConfig.snowflake.nextId(),
            appId: source.id,
            devId: appConfig.device.guid,
            name: source.name,
            iconB64: source.iconB64!,
          ),
          true,
        );
        await dbService.historyDao.updateHistorySourceAndNotify(history.id, source.id);
      });
    }
    //endregion
    final tags = <String>{};
    tags.addAll(applyResult?.tags ?? {});
    switch (contentType) {
      case HistoryContentType.sms:
        tags.add(TranslationKey.sms.tr);
        break;
      case HistoryContentType.notification:
        tags.add(TranslationKey.notification.tr);
        break;
      default:
    }
    if (tags.isNotEmpty) {
      for (var tag in tags) {
        tagService.add(HistoryTag(tag, history.id));
      }
    }
    return cnt;
  }

  @override
  void onScreenOpened() {}

  @override
  void onScreenUnlocked() {
    logger.debug(tag, "屏幕解锁");
    _screenUnlocked = true;
    if (_syncDataOnScreenOff != null) {
      //已启用复制熄屏时的最新数据
      if (appConfig.reCopyOnScreenUnlocked) {
        //复制熄屏时的数据
        _syncDataOnScreenOff?.copyContent();
      }
      _syncDataOnScreenOff = null;
    }
  }

  @override
  void onScreenClosed() {
    _screenUnlocked = false;
  }

  @override
  Future<void> onPaired(DevInfo dev, int uid, bool result, String? address) async {
    await loadSearchCondition();
    filterController.setAllDevices(_allDevices);
    filterController.setAllTagNames(_allTagNames);
    filterController.setAllSources(sourceService.appInfos);
    notifyHistoryWindow();
  }

  @override
  void onRemove(String devId) {
    filterController.setAllDevices(_allDevices);
    filterController.setAllTagNames(_allTagNames);
    filterController.setAllSources(sourceService.appInfos);
    notifyHistoryWindow();
  }

  @override
  void onCancelPairing(DevInfo dev) {}

  @override
  void onConnected(DevInfo info, AppVersion minVersion, AppVersion version, TransportProtocol protocol) {}

  @override
  void onDisconnected(String devId) {}

  @override
  void onForget(DevInfo dev, int uid) {}

  @override
  Future<void> onDistinctAdd(String tagName) async {
    await loadSearchCondition();
    filterController.setAllTagNames(_allTagNames);
    filterController.setAllSources(sourceService.appInfos);
    notifyHistoryWindow();
  }

  @override
  Future<void> onDistinctRemove(String tagName) async {
    await loadSearchCondition();
    filterController.setAllTagNames(_allTagNames);
    filterController.setAllSources(sourceService.appInfos);
    notifyHistoryWindow();
  }

  //endregion

  //region 导出
  Future export(FutureOr<List<History>> Function(int lastId) loadDataFunc) {
    var loadingController = LoadingProgressController();
    Completer<void> completer = Completer();
    Global.showTipsDialog(
      context: Get.context!,
      text: TranslationKey.historyOutputTips.tr,
      onOk: () {
        Global.showLoadingDialog(
          context: Get.context!,
          loadingText: TranslationKey.exporting.tr,
          showCancel: true,
          controller: loadingController,
          onCancel: () {
            _cancelExporting = true;
            _exporting = false;
          },
        );
        export2Excel(loadingController, loadDataFunc)
            .then((result) {
              //关闭进度动画
              Get.back();
              //手动取消
              if (!exporting) {
                return;
              }
              if (result) {
                Global.showSnackBarSuc(context: Get.context!, text: TranslationKey.outputSuccess.tr);
              } else {
                Global.showSnackBarWarn(context: Get.context!, text: TranslationKey.outputFailed.tr);
              }
            })
            .catchError((err, stack) {
              //关闭进度动画
              Get.back();
              Global.showTipsDialog(
                context: Get.context!,
                title: TranslationKey.outputFailed.tr,
                text: "$err. $stack",
              );
            })
            .whenComplete(() {
              //更新状态
              _exporting = false;
              _cancelExporting = false;
              completer.complete();
            });
      },
      showCancel: true,
    );
    return completer.future;
  }

  ///导出为 excel
  Future<bool> export2Excel(LoadingProgressController loadingController, FutureOr<List<History>> Function(int lastId) loadDataFunc) async {
    if (exporting) return false;
    _exporting = true;
    int lastId = 0;
    //第一行是标题头，内容从第二行开始
    int rowNum = 2;
    var histories = List<History>.empty(growable: true);
    while (true) {
      if (cancelExporting) {
        return false;
      }
      var list = await loadDataFunc(lastId);
      if (list.isEmpty) {
        break;
      }
      histories.addAll(list);
      lastId = list.last.id;
    }
    histories.sort((a, b) {
      // 首先按 top 排序（true 在前，false 在后）
      if (a.top != b.top) {
        return a.top ? -1 : 1; // true 在前，所以返回 -1
      }
      // 如果 top 相同，则按 id 降序排列
      return b.id.compareTo(a.id); // 降序：b.id - a.id
    });
    final Workbook workbook = Workbook();
    final Worksheet sheet = workbook.worksheets[0];
    _addExcelHeader(sheet);
    final Style dateTimeStyle = workbook.styles.add('CustomDateTimeStyle');
    dateTimeStyle.numberFormat = 'yyyy-MM-dd HH:mm:ss';
    dateTimeStyle.vAlign = VAlignType.center;
    final Style vAlign = workbook.styles.add('verticalCenter');
    vAlign.vAlign = VAlignType.center;

    var lastTime = DateTime.now();
    loadingController.update(0, histories.length);

    for (var i = 0; i < histories.length; i++) {
      var item = histories[i];
      if (cancelExporting) {
        return false;
      }
      //转换为excel数据(对于内容超过32767字符的会合并单元格，统计使用了多少行)
      final useRows = await _add2ExcelSheet(sheet, item, rowNum, dateTimeStyle, vAlign);
      rowNum += useRows;
      var now = DateTime.now();
      if (now.difference(lastTime).inMilliseconds.abs() > 10) {
        loadingController.update(i + 1);
      }
      lastTime = now;

      if (ClipData(item).isImage) {
        await Future.delayed(50.ms);
      }
    }
    loadingController.update(histories.length);
    logger.debug(tag, "add2ExcelSheet finished");
    final List<int> bytes = workbook.saveAsStream();
    logger.debug(tag, "workbook bytes: ${bytes.length}(${bytes.length.sizeStr})");
    await FileUtil.exportFileBytes(
      TranslationKey.export2Excel.tr,
      TranslationKey.export2ExcelFileName.tr,
      Uint8List.fromList(bytes),
    );
    workbook.dispose();
    return true;
  }

  ///添加导出excel的头（第一行）
  void _addExcelHeader(Worksheet sheet) {
    sheet.getRangeByName("A1").setText("时间");
    sheet.setColumnWidthInPixels(1, 150);
    sheet.getRangeByName("B1").setText("类型");
    sheet.getRangeByName("C1").setText("设备");
    sheet.getRangeByName("D1").setText("来源");
    sheet.getRangeByName("E1").setText("是否置顶");
    sheet.getRangeByName("F1").setText("内容");
    sheet.setColumnWidthInPixels(6, 570);
    sheet.getRangeByName("G1").setText("内容长度");
  }

  ///将历史数据添加到excel对象中，返回值为使用的行数
  Future<int> _add2ExcelSheet(Worksheet sheet, History history, int rowNum, Style timeStyle, Style vAlignStyle) async {
    if (rowNum <= 0) {
      throw ArgumentError("rowNum cannot less than 0");
    }
    final clip = ClipData(history);
    final time = DateTime.parse(history.time);
    final type = HistoryContentType.parse(history.type);
    if (type == HistoryContentType.file) {
      //文件同步跳过
      return 0;
    }
    late final String content;
    const maxCellLength = 32767;
    if (type == HistoryContentType.notification) {
      content = ClipData(history).notificationContent ?? "[❌ Parse Data Failed]";
    } else {
      //转换 unicode 控制字符 \u0000 ~ \u001f，这些字符会导致 excel 打开失败
      //需要替换为 _x0000_ 这样的
      content = history.content.replaceAllMapped(
        RegExp(r'[\x00-\x1F]'),
        (match) => '_x${match.group(0)!.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}_',
      );
    }
    var rowsOffset = 0;
    if (content.length > maxCellLength) {
      //单个单元格最多支持32767字符，否则会导致excel打开失败
      rowsOffset = (content.length / maxCellLength).ceil() - 1;
    }
    final devName = devService.getName(history.devId);
    final size = clip.sizeText;
    sheet.getRangeByName("A$rowNum:A${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = timeStyle
      ..setDateTime(time);
    sheet.getRangeByName("B$rowNum:B${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = vAlignStyle
      ..setText(type.label);
    sheet.getRangeByName("C$rowNum:C${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = vAlignStyle
      ..setText(devName);
    final sourceService = Get.find<ClipboardSourceService>();
    var source = "";
    if (history.source != null) {
      final app = sourceService.getAppInfoByAppId(history.source!);
      if (app != null) {
        source = app.name;
      }
    }
    sheet.getRangeByName("D$rowNum:D${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = vAlignStyle
      ..setText(source);
    sheet.getRangeByName("E$rowNum:E${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = vAlignStyle
      ..setNumber(history.top ? 1 : 0);
    if (clip.isImage) {
      final file = File(history.content);
      final cell = sheet.getRangeByName("F$rowNum");
      sheet.setRowHeightInPixels(rowNum, 100);
      final rowHeight = cell.rowHeight;
      final cellWidth = cell.columnWidth;
      if (file.existsSync()) {
        final List<int> bytes = await file.readAsBytes();
        //only supports png and jpeg
        final picture = sheet.pictures.addStream(rowNum, 5, bytes);
        //rowHeight取出来是单位pt，转为像素需要 * 1.33
        picture.height = min(rowHeight * 1.33, 100).toInt(); // 限制高度
        picture.width = min(cellWidth * 1.33, 200).toInt(); // 限制宽度
      }
    } else {
      for (var i = 0; i <= rowsOffset; i++) {
        final start = i * maxCellLength;
        final end = min((i + 1) * maxCellLength, content.length);
        sheet.getRangeByName("F${rowNum + i}").setText(content.substring(start, end));
      }
    }
    sheet.getRangeByName("G$rowNum:G${rowNum + rowsOffset}")
      ..merge()
      ..cellStyle = vAlignStyle
      ..setText(size);
    return rowsOffset + 1;
  }

  //endregion
}
