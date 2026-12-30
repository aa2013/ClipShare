import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/core/constants/default_settings_constants.dart';
import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/core/database/dao/operation_record_dao.dart';
import 'package:clipshare/core/database/dao/rule_dao.dart';
import 'package:clipshare/core/database/dao/script_module_dao.dart';
import 'package:clipshare/core/database/tables/operation_record.dart';
import 'package:clipshare/core/database/tables/rule.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/extensions/ref_extension.dart';
import 'package:clipshare/core/extensions/rule_extension.dart';
import 'package:clipshare/core/platform/channels/android/android_channel_provider.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/local_device_info.dart';
import 'package:clipshare/core/services/device/local_device_info_provider.dart';
import 'package:clipshare/core/services/notify/notify_provider.dart';
import 'package:clipshare/core/services/operation_record/operation_record_cleanup_provider.dart';
import 'package:clipshare/core/services/permission/permission_helper.dart';
import 'package:clipshare/core/services/script/script_executor.dart';
import 'package:clipshare/core/services/transport/message_sender/message_sender_provider.dart';
import 'package:clipshare/core/services/transport/message_sync/sync_push_provider.dart';
import 'package:clipshare/core/settings/app_paths/app_paths_provider.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/scripts/lua/global_function.dart';
import 'package:clipshare/scripts/lua/template.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/enums/rule/rule_content_type.dart';
import 'package:clipshare/shared/enums/rule/rule_script_language.dart';
import 'package:clipshare/shared/enums/rule/rule_trigger.dart';
import 'package:clipshare/shared/enums/rule/white_black_mode.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/extensions/target_platform_extension.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare/shared/models/dialog_actions.dart';
import 'package:clipshare/shared/models/rule/rule_apply_result.dart';
import 'package:clipshare/shared/models/rule/rule_exec_params.dart';
import 'package:clipshare/shared/models/rule/rule_exec_result.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:clipshare/shared/utils/dialog.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:clipshare/shared/utils/snowflake.dart';
import 'package:clipshare_clipboard_listener/models/clipboard_source.dart';
import 'package:dio/dio.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_embed_lua/lua_bindings.dart';
import 'package:flutter_embed_lua/lua_runtime.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'models/rule_state.dart';
import 'models/white_black_rule.dart';

part 'dart_function_bridge.dart';

part 'rules_provider.g.dart';

@Riverpod(keepAlive: true)
class RulesExecutorNotifier extends _$RulesExecutorNotifier {
  static const String tag = 'RulesExecutorNotifier';

  /// 测试执行的 Lua 输出，按运行标识归集，避免并发测试互相串台。
  static final Map<String, List<String>> _testOutputs = {};

  RuleDao get _ruleDao => ref.ruleDao;

  ScriptModuleDao get _scriptModuleDao => ref.scriptModuleDao;

  OperationRecordDao get _opRecordDao => ref.operationRecordDao;

  OperationRecordCleanup get _opRecordCleanup => ref.read(operationRecordCleanupProvider.notifier);

  SyncPushNotifier get _syncPushNotifier => ref.read(syncPushProvider.notifier);

  MessageSenderNotifier get _messageSender => ref.read(messageSenderProvider.notifier);

  Snowflake get _idGenerator => ref.read(idProvider);

  LocalDeviceInfo get _localDevInfo => ref.read(localDeviceInfoProvider).requireValue;

  AndroidChannelNotifier get _androidChannel => ref.read(androidChannelProvider.notifier);

  //规则是否已迁移到1.5.0
  final LuaRuntime _lua = LuaRuntime();
  final _loadedLuaFun = <String, int>{};

  List<RuleItem> _rules = [];
  List<ScriptModule> _scriptModules = [];
  RuleItem? _selectedRuleItem;
  ScriptModule? _selectedLuaModuleItem;
  bool _activeItemChanged = false;

  bool get enableSmsSync => RuleState.hasEnabledSmsRule(_rules);

  //region 短信同步

  /// 防止用户在弹窗重复触发权限请求。
  bool _requestingSmsPermission = false;

  /// 确保短信同步能力就绪：未启用短信规则时停止监听，已授权时开启监听，否则按需引导授权。
  Future<bool> ensureSmsSyncReady({
    bool requestPermission = false,
    bool showDialog = false,
  }) async {
    if (!isAndroid) {
      return false;
    }
    if (!enableSmsSync) {
      await _androidChannel.stopSmsListen();
      return false;
    }
    if (await PermissionHelper.testAndroidReadSms()) {
      await _androidChannel.startSmsListen();
      return true;
    }
    if (requestPermission || showDialog) {
      return requestAndroidSmsPermission(showDialog: showDialog);
    }
    return false;
  }

  /// 请求 Android 短信读取权限；必要时先弹出引导对话框，授权成功后开启短信监听。
  Future<bool> requestAndroidSmsPermission({
    bool showDialog = true,
    String? promptText,
  }) async {
    if (!isAndroid) {
      return false;
    }
    if (await PermissionHelper.testAndroidReadSms()) {
      await ensureSmsSyncReady();
      return true;
    }
    if (_requestingSmsPermission) {
      return false;
    }
    _requestingSmsPermission = true;
    try {
      if (showDialog) {
        final context = navigatorKey.currentContext;
        if (context == null || !context.mounted) {
          return false;
        }
        final completer = Completer<bool>();
        void completeRequest(bool value) {
          if (!completer.isCompleted) {
            completer.complete(value);
          }
        }

        final dialog = await dialogManager.tips(
          context,
          text: promptText ?? l10n.permissionSettingsSmsDesc,
          actions: DialogActions(
            confirm: DialogAction(
              text: l10n.goAuthorize,
              onPressed: () => completeRequest(true),
            ),
            cancel: DialogAction(
              text: l10n.notNow,
              onPressed: () => completeRequest(false),
            ),
          ),
        );
        if (dialog == null) {
          return false;
        }
        await dialog.future;
        //弹窗被外部关闭（如点击空白）时按取消处理
        if (!completer.isCompleted) {
          completeRequest(false);
        }
        if (!await completer.future) {
          return false;
        }
      }
      await PermissionHelper.reqAndroidReadSms();
      final granted = await PermissionHelper.testAndroidReadSms();
      if (granted) {
        await ensureSmsSyncReady();
      }
      return granted;
    } finally {
      _requestingSmsPermission = false;
    }
  }

  /// 按需申请短信读取权限：已授权直接返回，否则弹出引导对话框。
  Future<bool> requestSmsPermissionIfNeeded({String? promptText}) async {
    if (!isAndroid) {
      return false;
    }
    if (await PermissionHelper.testAndroidReadSms()) {
      return true;
    }
    return requestAndroidSmsPermission(
      showDialog: true,
      promptText: promptText,
    );
  }

  //endregion

  @override
  Future<RuleState> build() async {
    _refContainer = ref.container;
    await _migrateRules();
    await _initLuaFunc();
    final list = await _ruleDao.getAllRules();
    _rules = list.map((e) => e.toModel()).toList();
    _scriptModules = await _scriptModuleDao.getAllModules();
    _loadAllScriptModules();
    unawaited(ensureSmsSyncReady(showDialog: true));
    _loadAllLuaUserFn();
    return RuleState(
      rules: _rules,
      scriptModules: _scriptModules,
      selectedRuleItem: _selectedRuleItem,
      selectedLuaModuleItem: _selectedLuaModuleItem,
    );
  }

  //region 初始化 lua

  Future<void> _initLuaFunc() async {
    final appPaths = await ref.read(appPathsProvider.future);
    final baseDevInfo = _localDevInfo.baseDeviceInfo;
    final appVersion = _localDevInfo.appVersion;
    final luaLibDirPath = appPaths.luaLibDirPath;
    if (isAndroid) {
      await _copyLuaAssets(luaLibDirPath);
    }
    _mainState = _lua.L;
    final luaLibPath = p.join(luaLibDirPath, '?.lua').replaceAll('\\', '/');
    logger.debug(tag, 'LuaLibPath: $luaLibPath');

    final onLuaAsyncResult = Pointer.fromFunction<LuaFunction>(_onLuaAsyncResult, 0);
    final logFunPtr = Pointer.fromFunction<LuaFunction>(_log, 0);
    //测试
    final delayPtr = Pointer.fromFunction<LuaFunction>(_delay, 0);
    final notifyFunPtr = Pointer.fromFunction<LuaFunction>(_notify, 0);
    final md5FunPtr = Pointer.fromFunction<LuaFunction>(_calcMd5, 0);
    final sha1FunPtr = Pointer.fromFunction<LuaFunction>(_calcSHA1, 0);
    final sha256FunPtr = Pointer.fromFunction<LuaFunction>(_calcSHA256, 0);
    final base64EncodePtr = Pointer.fromFunction<LuaFunction>(_base64Encode, 0);
    final base64DecodePtr = Pointer.fromFunction<LuaFunction>(_base64Decode, 0);
    final androidToastPtr = Pointer.fromFunction<LuaFunction>(_androidToast, 0);
    final androidSendHistoryChangedBroadcast = Pointer.fromFunction<LuaFunction>(
      _androidSendHistoryChangedBroadcast,
      0,
    );
    final regexMatchPtr = Pointer.fromFunction<LuaFunction>(_regexMatch, 0);
    final regexMatchGroupsPtr = Pointer.fromFunction<LuaFunction>(_regexMatchGroups, 0);
    final httpRequestPtr = Pointer.fromFunction<LuaFunction>(_luaHttpRequest, 0);
    _lua.registerFunction('__onLuaAsyncResult', onLuaAsyncResult);
    _lua.registerFunction('__delay', delayPtr);
    _lua.registerFunction('__log', logFunPtr);
    _lua.registerFunction('__notify', notifyFunPtr);
    _lua.registerFunction('__calcMD5', md5FunPtr);
    _lua.registerFunction('__calcSHA1', sha1FunPtr);
    _lua.registerFunction('__calcSHA256', sha256FunPtr);
    _lua.registerFunction('__base64Encode', base64EncodePtr);
    _lua.registerFunction('__base64Decode', base64DecodePtr);
    _lua.registerFunction('__androidToast', androidToastPtr);
    _lua.registerFunction(
      '__androidSendHistoryChangedBroadcast',
      androidSendHistoryChangedBroadcast,
    );
    _lua.registerFunction('__regexMatch', regexMatchPtr);
    _lua.registerFunction('__regexMatchGroups', regexMatchGroupsPtr);
    _lua.registerFunction('__httpRequest', httpRequestPtr);

    final globalResult = _lua.run(luaGlobalFun);
    if (globalResult.containsIgnoreCase('error')) {
      logger.error(tag, 'init global lua fun: $globalResult');
    }
    final runtimeResult = _lua.run("return __init_runtime('${_encodeLuaArg(luaLibPath)}')");
    if (runtimeResult.containsIgnoreCase('error')) {
      logger.error(tag, 'init global lib: $runtimeResult');
    } else {
      logger.debug(tag, 'init global lib: $runtimeResult');
    }
    final versionNumber = int.tryParse(appVersion.code) ?? 0;
    final initResult = _lua.run(
      "return __init_global_runtime('${_encodeLuaArg(baseDevInfo.guid)}', '${_encodeLuaArg(baseDevInfo.name)}', $versionNumber, '${_encodeLuaArg(appVersion.name)}', $isAndroid, $isLinux, $isWindows, $isMacOS, $isIOS)",
    );
    logger.debug(tag, 'init global lua runtime: $initResult');
  }

  /// 将字符串编码为可安全嵌入 Lua 单引号字面量的 base64 参数。
  String _encodeLuaArg(String value) {
    return base64Encode(utf8.encode(value));
  }

  Future<void> _copyLuaAssets(String luaLibDirPath) async {
    final luaFiles = ['dkjson.lua', 'task.lua'];
    for (var fileName in luaFiles) {
      try {
        final newLuaPath = File(p.join(luaLibDirPath, fileName));
        await newLuaPath.parent.create(recursive: true);
        final bytes = await rootBundle.load('assets/lua/$fileName');
        await newLuaPath.writeAsBytes(
          bytes.buffer.asUint8List(),
          flush: true,
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
  }

  /// 加载用户 Lua 函数到沙箱。
  ///
  /// [runId] 非空时该函数的日志归集到对应测试运行，为空时写入正式日志。
  (bool success, String hash, String? error) loadLuaUserFunc(
    String funcName,
    String code, {
    String? hash,
    String runId = '',
  }) {
    final funcHash = hash ?? code.toMd5();
    final msg = _lua.run(
      "return __load_user_sandbox_method('${_encodeLuaArg(funcName)}', '${_encodeLuaArg(funcHash)}', '${_encodeLuaArg(code)}', '${_encodeLuaArg(runId)}', $luaLoadInstructionBudget)",
    );
    final result = msg == 'OK';
    return (result, funcHash, result ? null : msg);
  }

  void _loadAllScriptModules() {
    for (var lib in _scriptModules) {
      final msg = loadLuaModules(lib);
      logger.debug(tag, 'load lib(${lib.moduleName}): $msg');
    }
  }

  void _loadAllLuaUserFn() {
    for (var rule in _rules) {
      if (!rule.isUseScript) {
        continue;
      }
      final (result, hash, _) = loadLuaUserFunc(
        rule.name,
        rule.script.content,
        hash: rule.id.toString(),
      );
      if (result) {
        _loadedLuaFun[hash] = rule.id;
      } else {
        logger.warn(
          tag,
          'load user lua function failed! name = ${rule.name}, script = ${rule.script.content}',
        );
      }
    }
  }

  void removeLuaUserFun(String hash) {
    _lua.run("remove_user_sandbox_method('$hash')");
  }

  /// 编译一段用户 Lua 代码，成功返回 null，失败返回错误信息；临时函数随即移除。
  String? compileLuaUserCode(String code) {
    final funcHash = 'compile_${_idGenerator.nextIdStr()}';
    final (success, hash, errorMsg) = loadLuaUserFunc(
      funcHash,
      code,
      hash: funcHash,
    );
    removeLuaUserFun(hash);
    return success ? null : (errorMsg ?? l10n.ruleCompileFailedPrefix(''));
  }

  /// 执行已加载的用户 Lua 函数，返回沙箱原始结果字符串。
  ///
  /// 参数 JSON 经 base64 传入，避免历史内容中的引号或换行破坏 Lua 源码；
  /// [budget] 为单次执行的指令预算，<=0 表示不设上限。
  Future<String> invokeLuaUserFunc(
    String hash,
    Map<String, dynamic> params, {
    Duration timeout = scriptExecTimeout,
    int budget = scriptInstructionBudget,
  }) {
    return _runUserLuaFunc(
      hash,
      jsonEncode(params),
      timeout: timeout,
      budget: budget,
    );
  }

  /// 通过已注册的沙箱函数执行用户 Lua 代码，统一处理异步回调、指令预算与超时。
  Future<String> _runUserLuaFunc(
    String hash,
    String paramsJson, {
    Duration timeout = scriptExecTimeout,
    int budget = scriptInstructionBudget,
  }) async {
    final taskId = _idGenerator.nextIdStr();
    final completer = Completer<String>();
    _luaCallbacks[taskId] = completer;
    final encodedParams = _encodeLuaArg(paramsJson);
    final result = _lua.run(
      "return run_user_sandbox_method('$taskId', '$hash', __base64Decode('$encodedParams'), $budget)",
    );
    logger.debug(tag, 'run lua user func result: $result');
    if (result.containsIgnoreCase('error') && !completer.isCompleted) {
      _luaCallbacks.remove(taskId);
      completer.complete(result);
    }
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        _luaCallbacks.remove(taskId);
        return 'Lua script execution timed out';
      },
    );
  }

  /// 以测试模式加载并执行一段用户 Lua 代码，返回编译/执行错误、原始结果与日志。
  Future<({String? error, String result, List<String> outputs})> runLuaTestCode(
    String code,
    Map<String, dynamic> params,
  ) {
    return _runLuaTestCode(
      code,
      funcName: 'script-test',
      paramsJson: jsonEncode(params),
    );
  }

  /// 加载测试模式的用户 Lua 代码并执行，统一收集日志与临时函数清理。
  Future<({String? error, String result, List<String> outputs})> _runLuaTestCode(
    String code, {
    required String funcName,
    required String paramsJson,
    Duration timeout = scriptExecTimeout,
    int budget = scriptInstructionBudget,
  }) async {
    final funcHash = 'test_${_idGenerator.nextIdStr()}';
    final (success, hash, errorMsg) = loadLuaUserFunc(
      funcName,
      '-- test\n$code',
      hash: funcHash,
      runId: funcHash,
    );
    if (!success) {
      return (
        error: errorMsg ?? l10n.ruleCompileFailedPrefix(''),
        result: '',
        outputs: const <String>[],
      );
    }
    // 加载阶段可能已按同一 runId 写入日志，取回该列表继续追加执行期输出
    final outputs = _testOutputs.putIfAbsent(hash, () => <String>[]);
    try {
      final result = await _runUserLuaFunc(
        hash,
        paramsJson,
        timeout: timeout,
        budget: budget,
      );
      return (
        error: null,
        result: result,
        outputs: List<String>.from(outputs),
      );
    } finally {
      removeLuaUserFun(hash);
      _testOutputs.remove(hash);
    }
  }

  //endregion

  /// 请求指定设备补齐规则引用但本地来源库缺失的来源信息。
  Future<void> requestAppInfo(String devId) async {
    final sourceState = ref.read(clipboardSourceProvider).value;
    for (var rule in _rules) {
      final sources = rule.sources;
      for (var source in sources) {
        // 来源已登记
        if (sourceState?.getAppInfoByAppId(source) != null) {
          continue;
        }
        try {
          await _messageSender.sendToDevice(
            devId,
            .reqAppInfo,
            {'appId': source},
          );
        } catch (err, stack) {
          logger.debug(tag, 'Request app info failed. device=$devId, appId=$source, error=$err $stack');
        }
      }
    }
  }

  String loadLuaModules(ScriptModule lib, {bool reloadAllUserFn = false}) {
    final msg = _lua.run(
      "return __load_lua_module('${_encodeLuaArg(lib.moduleName)}', '${_encodeLuaArg(lib.source)}', $luaLoadInstructionBudget)",
    );
    if (msg == 'OK' && reloadAllUserFn) {
      _loadAllLuaUserFn();
    }
    return msg;
  }

  void _updateState() {
    state = AsyncData<RuleState>(
      RuleState(
        rules: _rules,
        scriptModules: _scriptModules,
        selectedRuleItem: _selectedRuleItem,
        selectedLuaModuleItem: _selectedLuaModuleItem,
        activeItemChanged: _activeItemChanged,
      ),
    );
  }

  //region modify rules

  void addOrUpdateRule(Rule rule) {
    var exists = false;
    final ruleItem = rule.toModel();
    for (var i = 0; i < _rules.length; i++) {
      if (_rules[i].id == rule.id) {
        _rules[i] = ruleItem;
        exists = true;
        break;
      }
    }
    if (!exists) {
      _rules.add(ruleItem);
    }
    _rules.sort();
    // 当前选中的规则被外部同步更新时同步刷新选中副本，供详情页响应更新
    if (_selectedRuleItem?.id == rule.id) {
      _selectedRuleItem = ruleItem.copy();
    }
    _updateState();
    loadLuaUserFunc(
      ruleItem.name,
      ruleItem.script.content,
      hash: ruleItem.id.toString(),
    );
    unawaited(ensureSmsSyncReady(showDialog: true));
  }

  void addOrUpdateRuleLib(ScriptModule lib) {
    var exists = false;
    for (var i = 0; i < _scriptModules.length; i++) {
      if (_scriptModules[i].moduleName == lib.moduleName) {
        _scriptModules[i] = lib;
        exists = true;
        break;
      }
    }
    if (!exists) {
      _scriptModules.add(lib);
    }
    // 当前选中的脚本模块被外部同步更新时同步刷新选中副本，供详情页响应更新
    if (_selectedLuaModuleItem?.moduleName == lib.moduleName) {
      _selectedLuaModuleItem = lib.copy();
    }
    final result = loadLuaModules(lib);
    logger.debug(tag, 'load lib(${lib.moduleName}): $result');
    _updateState();
  }

  /// 移除指定规则，并同步清理内存中的 Lua 用户函数。
  void removeRule(int id) {
    final index = _rules.indexWhere((e) => e.id == id);
    if (index < 0) {
      return;
    }
    _rules.removeAt(index);
    //选中的规则被同步删除时清空选中，避免详情页残留已删除规则
    if (_selectedRuleItem?.id == id) {
      _selectedRuleItem = null;
    }
    removeLuaUserFun(id.toString());
    _updateState();
    unawaited(ensureSmsSyncReady());
  }

  /// 移除指定脚本模块并刷新状态。
  void removeScriptModule(String moduleName) {
    final index = _scriptModules.indexWhere((e) => e.moduleName == moduleName);
    if (index < 0) {
      return;
    }
    _scriptModules.removeAt(index);
    //选中的模块被同步删除时清空选中，避免详情页残留已删除模块
    if (_selectedLuaModuleItem?.moduleName == moduleName) {
      _selectedLuaModuleItem = null;
    }
    _updateState();
  }

  Future<void> saveRules() async {
    final List<RuleItem> updateList = [];
    final List<RuleItem> saveList = [];
    var order = 1;
    final newVersion = DateTime.now().yyyyMMddHHmmss;
    for (var rule in _rules) {
      if (rule.isNewData) {
        //未达到保存条件的忽略
        continue;
      }
      final oldOrder = rule.order;
      final newOrder = order++;
      if (oldOrder == newOrder) {
        //顺序无变化但是需要保存数据
        if (rule.dirty) {
          updateList.add(rule);
          rule.dirty = false;
        }
        continue;
      }
      //顺序变化需要保存
      final isSavedData = rule.version > 0;
      rule.dirty = false;
      rule.order = newOrder;
      rule.version = rule.version >= newVersion ? rule.version + 1 : newVersion;
      if (isSavedData) {
        //新数据，直接插入
        saveList.add(rule);
      } else {
        //老数据，仅更新
        updateList.add(rule);
      }
    }
    await _ruleDao.updateRules(updateList.map((e) => e.toRule()).toList());
    await _ruleDao.addRules(saveList.map((e) => e.toRule()).toList());
    //同步数据
    for (var updateData in updateList) {
      await _opRecordCleanup.deleteByDataWithCascade(updateData.id.toString());
    }
    for (var saveData in [...saveList, ...updateList]) {
      final opRecord = newOperationRecord(
        _idGenerator,
        _localDevInfo.baseDeviceInfo,
        .rule,
        .add,
        saveData.id,
      );
      await _opRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
    }
    //保存成功
    _updateState();
    unawaited(ensureSmsSyncReady(showDialog: true));
  }

  /// 保存单条规则（新增或更新）。
  ///
  /// 成功后刷新 Lua 用户函数并同步操作记录；返回是否保存成功，由调用方决定提示。
  Future<bool> saveRule(RuleItem item) async {
    final index = _rules.indexWhere((e) => e.id == item.id);
    if (index < 0) {
      return false;
    }
    item.version = DateTime.now().yyyyMMddHHmmss;
    final newRule = item.toRule();
    try {
      final Future<int> saveFuture;
      if (item.isNewData) {
        item.isNewData = false;
        saveFuture = _ruleDao.addRule(newRule);
      } else {
        saveFuture = _ruleDao.updateRule(newRule);
      }
      final cnt = await saveFuture;
      if (cnt == 0) {
        return false;
      }
      _rules[index] = item;
      _selectedRuleItem = item;
      loadLuaUserFunc(
        item.name,
        item.script.content,
        hash: item.id.toString(),
      );
      //同步数据
      await _opRecordCleanup.deleteByDataWithCascade(newRule.id.toString());
      final opRecord = newOperationRecord(
        _idGenerator,
        _localDevInfo.baseDeviceInfo,
        .rule,
        .add,
        newRule.id,
      );
      await _opRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
      _updateState();
      // 规则可能改为短信触发，保存后同步短信监听与授权状态
      unawaited(ensureSmsSyncReady(showDialog: true));
      return true;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return false;
    }
  }

  /// 保存单个脚本模块（新增或更新）。
  ///
  /// 成功后重新加载 Lua 模块并同步操作记录；返回是否保存成功，由调用方决定提示。
  Future<bool> saveScriptModule(ScriptModule module, ScriptModule newValue) async {
    final index = _scriptModules.indexWhere((e) => e.moduleName == module.moduleName);
    if (index < 0) {
      return false;
    }
    //copyWith 生成新实例，先保留 UI 新建标记再回填，避免丢失 isNewData
    final isNewData = newValue.isNewData;
    newValue = newValue.copyWith(
      version: DateTime.now().yyyyMMddHHmmss,
    );
    newValue.isNewData = isNewData;
    try {
      final Future<int> saveFuture;
      if (newValue.isNewData) {
        newValue.isNewData = false;
        saveFuture = _scriptModuleDao.addModule(newValue);
      } else {
        saveFuture = _scriptModuleDao.updateModule(newValue);
      }
      final cnt = await saveFuture;
      if (cnt == 0) {
        return false;
      }
      _scriptModules[index] = newValue;
      _selectedLuaModuleItem = newValue;
      //加载到全局函数
      final result = loadLuaModules(newValue);
      logger.debug(tag, 'load module(${module.moduleName}): $result');
      //同步数据
      await _opRecordCleanup.deleteByDataWithCascade(module.moduleName);
      final opRecord = newOperationRecord(
        _idGenerator,
        _localDevInfo.baseDeviceInfo,
        .scriptModule,
        .add,
        module.moduleName,
      );
      await _opRecordDao.add(opRecord);
      await _syncPushNotifier.pushRecord(opRecord);
      _updateState();
      return true;
    } catch (err, stack) {
      logger.error(tag, err, stack);
      return false;
    }
  }

  //endregion

  void updateSelectedRuleItem(RuleItem? selected) {
    _selectedRuleItem = selected;
    _updateState();
  }

  void updateSelectedScriptModule(ScriptModule? selected) {
    _selectedLuaModuleItem = selected;
    _updateState();
  }

  void updateActiveItemChanged(bool changed) {
    _activeItemChanged = changed;
    _updateState();
  }

  String compileModule(String code) {
    return _lua.run(
      "return __compile_lua_module('${_encodeLuaArg(code)}', '${_encodeLuaArg(l10n.scriptModuleCompileReturnTableRequired)}', $luaLoadInstructionBudget)",
    );
  }

  Future<RuleExecResult> _apply(
    RuleItem rule,
    RuleExecParams params,
  ) async {
    try {
      if (rule.isUseScript) {
        final language = rule.script.language;
        if (language != .lua) {
          return RuleExecResult.error('not support language: $language');
        }
        // 规则会阻塞采集入库，预算收紧到远低于用户主动触发的脚本
        final result = await _runUserLuaFunc(
          rule.id.toString(),
          jsonEncode(params),
          budget: ruleInstructionBudget,
        );
        if (!kReleaseMode) {
          logger.debug(tag, 'run result: $result');
        }
        final map = jsonDecode(result);
        return RuleExecResult.success(RuleApplyResult.fromJson(map));
      } else {
        final regexRule = rule.regex;
        if (regexRule.mainRegex.isNullOrEmpty) {
          return RuleExecResult.ignore();
        }
        final result = regexRule.apply(params);
        return RuleExecResult.success(result);
      }
    } catch (err, stack) {
      final msg = '$err\n$stack';
      logger.error(tag, err, stack);
      return RuleExecResult.error(msg);
    }
  }

  Future<RuleExecResult> apply(
    HistoryContentType type,
    String content,
    ClipboardSource? source,
  ) async {
    final currentPlatform = defaultTargetPlatform.toSupportPlatform();
    if (currentPlatform == null) {
      return RuleExecResult.ignore();
    }
    RuleExecParams params;
    if (type == .notification) {
      final map = jsonDecode(content);
      var nTitle = map['title'];
      var nContent = map['content']?.toString() ?? '';
      if (nContent.isEmpty) {
        return RuleExecResult.dropped();
      }
      params = RuleExecParams(
        type: type,
        title: nTitle,
        content: nContent,
        source: source,
      );
    } else {
      params = RuleExecParams(
        type: type,
        content: content,
        source: source,
      );
    }
    final snapshots = _rules
        .where((e) {
          return e.trigger.match(type) && e.version > 0;
        })
        .map((e) => e.copy())
        .toList();
    for (var rule in snapshots) {
      if (!rule.enabled) {
        continue;
      }
      if (!rule.platforms.contains(currentPlatform)) {
        continue;
      }
      RuleExecResult? execResult;
      //正则白名单模式
      final isRegexWhiteMode = rule.isUseRegex && rule.regex.mode == .white;
      //来源配置为空或不在设定的来源内
      if (rule.sources.isNotEmpty && !rule.sources.contains(source?.id)) {
        if (isRegexWhiteMode) {
          //白名单丢弃，但需等待所有规则过完后统一判断，若有一个白名单通过则算通过
          execResult = RuleExecResult.success(
            params.toApplyResult(drop: true, isFinal: rule.regex.isFinal),
          );
        } else {
          //其他不在来源范围内的规则忽略
          continue;
        }
      }
      execResult ??= await _apply(rule, params);
      if (!execResult.success) {
        // 仅记录片段与长度，避免明文内容整体落盘
        final preview = content.substringMinLen(0, logContentPreviewLength);
        logger.warn(
          tag,
          'apply rule failed! rule = ${rule.name}, contentLen = ${content.length}, preview = $preview',
        );
        if (isRegexWhiteMode) {
          //白名单规则执行失败按未通过计入判定，避免坏规则导致内容被整体放行
          params.recordWhitelistResult(dropped: true);
        }
      } else {
        final result = execResult.result!;
        params.merge(rule, result);
        //如果当前是规则白名单模式，需要等到最终才知道是否丢弃结果
        if (isRegexWhiteMode) {
          continue;
        } else if (result.isDropped || result.isFinalRule) {
          return RuleExecResult.success(params.toApplyResult());
        }
      }
    }
    return RuleExecResult.success(params.toApplyResult());
  }

  Future<RuleExecResult> test(RuleItem rule, RuleExecParams params) async {
    if (rule.isUseScript) {
      final runResult = await _runLuaTestCode(
        rule.script.content,
        funcName: '${rule.name}-test',
        paramsJson: jsonEncode(params),
      );
      if (runResult.error != null) {
        final msg = 'compile failed: ${runResult.error}';
        logger.error(tag, msg);
        return RuleExecResult.error(msg);
      }
      try {
        final map = jsonDecode(runResult.result);
        final result = RuleExecResult.success(RuleApplyResult.fromJson(map));
        result.outputs = runResult.outputs;
        return result;
      } catch (err, stack) {
        final msg = '$err\n$stack';
        return RuleExecResult.error(msg);
      }
    } else {
      try {
        return await _apply(rule, params);
      } catch (err, stack) {
        final msg = '$err\n$stack';
        return RuleExecResult.error(msg);
      }
    }
  }

  ///迁移 1.5.0 以前的规则到现版本
  Future<void> _migrateRules() async {
    //内置规则不属于用户数据，统计时排除，避免挡住旧规则迁移
    final dbRulesCnt = ((await _ruleDao.count(excludeIds: [builtinSensitiveFilterRuleId])) ?? 0);
    if (dbRulesCnt != 0) {
      return;
    }
    final cfg = ref.configDao;
    var rules = <Rule>[];
    //迁移出的规则接在已有规则之后（如内置规则），避免 order 撞号
    int order = ((await _ruleDao.count()) ?? 0) + 1;
    final version = DateTime.now().yyyyMMddHHmmss;
    final allPlatforms = (SupportPlatForm.values.map((e) => e.name).toList()..sort()).join(',');

    final enableSmsSync = (await cfg.getConfigByKey(.enableSmsSync, false));
    final tagRulesStr = (await cfg.getConfigByKey<String?>(.tagRules, null));

    //region 老标签规则转换
    try {
      final tagRules = jsonDecode(tagRulesStr ?? defaultTagRules) as Map<String, dynamic>;
      for (var rule in (tagRules['data'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        try {
          final name = rule['name'];
          final regex = rule['rule'];
          final isDefaultTag = name == l10n.defaultLinkTagName;
          rules.add(
            Rule(
              id: isDefaultTag ? builtinDefaultTagRuleId : _idGenerator.nextId(),
              name: name,
              platforms: allPlatforms,
              sources: '',
              trigger: RuleTrigger.onCopy.name,
              type: RuleContentType.regex.name,
              regexTags: name,
              regexMain: regex,
              regexAllowExtractData: false,
              regexExtractedContent: '',
              regexAllowAddTag: true,
              regexIsSyncDisabled: false,
              regexIsFinalRule: false,
              version: version,
              order: order++,
              enabled: true,
              regexWhiteBlackMode: WhiteBlackMode.defaultMode.name,
              scriptContent: luaTemplateRule,
              scriptLanguage: RuleScriptLanguage.lua.name,
            ),
          );
        } catch (err, stack) {
          logger.error(tag, err, stack);
        }
      }
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
    //endregion

    //region 老短信规则转换
    final smsRulesStr = (await cfg.getConfigByKey<String?>(.smsRules, null));
    try {
      final smsRules = jsonDecode(smsRulesStr ?? defaultSmsRules) as Map<String, dynamic>;
      final allSmsRules = (smsRules['data'] as List<dynamic>).cast<Map<String, dynamic>>();
      for (var rule in allSmsRules) {
        try {
          final name = rule['name'];
          final regex = rule['rule'];
          rules.add(
            Rule(
              id: _idGenerator.nextId(),
              name: name,
              platforms: SupportPlatForm.android.name,
              sources: '',
              trigger: RuleTrigger.onSms.name,
              type: RuleContentType.regex.name,
              regexMain: regex,
              regexAllowExtractData: false,
              regexExtractedContent: '',
              regexAllowAddTag: false,
              regexTags: '',
              regexIsSyncDisabled: false,
              regexIsFinalRule: false,
              version: version,
              order: order++,
              enabled: enableSmsSync,
              regexWhiteBlackMode: WhiteBlackMode.defaultMode.name,
              scriptContent: luaTemplateRule,
              scriptLanguage: RuleScriptLanguage.lua.name,
            ),
          );
        } catch (err, stack) {
          logger.error(tag, err, stack);
        }
      }
      if (allSmsRules.isEmpty && enableSmsSync) {
        try {
          //若启用但是规则为空则代表所有短信都同步
          rules.add(
            Rule(
              id: _idGenerator.nextId(),
              name: l10n.all,
              platforms: SupportPlatForm.android.name,
              sources: '',
              trigger: RuleTrigger.onSms.name,
              type: RuleContentType.regex.name,
              regexMain: '.+',
              regexAllowExtractData: false,
              regexExtractedContent: '',
              regexAllowAddTag: false,
              regexTags: '',
              regexIsSyncDisabled: false,
              regexIsFinalRule: false,
              version: version,
              order: order++,
              enabled: enableSmsSync,
              regexWhiteBlackMode: WhiteBlackMode.defaultMode.name,
              scriptContent: luaTemplateRule,
              scriptLanguage: RuleScriptLanguage.lua.name,
            ),
          );
        } catch (err, stack) {
          logger.error(tag, err, stack);
        }
      }
    } catch (err, stack) {
      logger.error(tag, err, stack);
    }
    //endregion

    //region 老通知规则转换

    //region 老通知规则反序列化
    List<FilterRule> notificationWhiteList = [];
    List<FilterRule> notificationBlackList = [];
    WhiteBlackMode? currentNotificationWhiteBlackMode;
    final notificationBlackWhiteList = await cfg.getConfigByKey(.notificationBlackWhiteList, '');
    try {
      if (notificationBlackWhiteList.isNullOrEmpty) {
        notificationWhiteList = [];
        notificationBlackList = [];
      } else {
        final map = jsonDecode(notificationBlackWhiteList) as Map<String, dynamic>;
        currentNotificationWhiteBlackMode = WhiteBlackMode.values.byName(map['mode'].toString());
        notificationBlackList = (map['blacklist']! as List<dynamic>).map((item) => FilterRule.fromJson(item)).toList();
        notificationWhiteList = (map['whitelist']! as List<dynamic>).map((item) => FilterRule.fromJson(item)).toList();
      }
    } catch (err, stack) {
      debugPrint(err.toString());
      debugPrintStack(stackTrace: stack);
      notificationWhiteList = [];
      notificationBlackList = [];
    }
    //endregion

    var index = 1;

    //region 黑名单通知规则
    for (var rule in notificationBlackList) {
      try {
        var regex = rule.content;
        if (rule.isAllContent) {
          regex = '.+';
        }
        final sources = (rule.appIds.toList()..sort()).join(',');
        rules.add(
          Rule(
            id: _idGenerator.nextId(),
            name: '${l10n.notification}${index++}',
            platforms: SupportPlatForm.android.name,
            trigger: RuleTrigger.onNotification.name,
            type: RuleContentType.regex.name,
            sources: sources,
            regexMain: regex,
            regexAllowExtractData: false,
            regexExtractedContent: '',
            regexAllowAddTag: false,
            regexTags: '',
            regexIsSyncDisabled: false,
            version: version,
            order: order++,
            regexWhiteBlackMode: WhiteBlackMode.black.name,
            regexIsFinalRule: true,
            enabled: currentNotificationWhiteBlackMode == .black && rule.enable,
            scriptContent: luaTemplateRule,
            scriptLanguage: RuleScriptLanguage.lua.name,
          ),
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
    //endregion

    //region 白名单通知规则
    for (var rule in notificationWhiteList) {
      try {
        var regex = rule.content;
        if (rule.isAllContent) {
          regex = '.+';
        }
        final sources = (rule.appIds.toList()..sort()).join(',');
        rules.add(
          Rule(
            id: _idGenerator.nextId(),
            name: '${l10n.notification}${index++}',
            platforms: SupportPlatForm.android.name,
            trigger: RuleTrigger.onNotification.name,
            type: RuleContentType.regex.name,
            sources: sources,
            regexMain: regex,
            regexAllowExtractData: false,
            regexExtractedContent: '',
            regexAllowAddTag: false,
            regexTags: '',
            regexIsSyncDisabled: false,
            regexIsFinalRule: false,
            version: version,
            order: order++,
            regexWhiteBlackMode: WhiteBlackMode.white.name,
            enabled: currentNotificationWhiteBlackMode == .white && rule.enable,
            scriptContent: luaTemplateRule,
            scriptLanguage: RuleScriptLanguage.lua.name,
          ),
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }
    //endregion

    //endregion

    //region 老内容规则转换
    //是否黑名单模式

    final isContentBlackMode = (await cfg.getConfigByKey(.enableContentBlackList, false));
    final contentRules = (await cfg.getConfigByKey<List<FilterRule>>(
      .blacklist,
      <FilterRule>[],
      convert: (value) {
        try {
          List<Map<String, dynamic>> jsonList = (jsonDecode(value) as List<dynamic>).cast();
          return jsonList.map((item) => FilterRule.fromJson(item)).toList();
        } catch (err, stack) {
          debugPrint(err.toString());
          debugPrintStack(stackTrace: stack);
          return [];
        }
      },
    ));
    index = 1;
    for (var rule in contentRules) {
      try {
        rules.add(
          Rule(
            id: _idGenerator.nextId(),
            name: '${l10n.content}${index++}',
            platforms: allPlatforms,
            sources: '',
            trigger: RuleTrigger.onCopy.name,
            type: RuleContentType.regex.name,
            regexTags: '',
            regexMain: rule.content,
            regexAllowExtractData: false,
            regexExtractedContent: '',
            regexAllowAddTag: false,
            regexIsSyncDisabled: false,
            regexIsFinalRule: true,
            version: version,
            order: order++,
            enabled: isContentBlackMode,
            regexWhiteBlackMode: WhiteBlackMode.black.name,
            scriptContent: luaTemplateRule,
            scriptLanguage: RuleScriptLanguage.lua.name,
          ),
        );
      } catch (err, stack) {
        logger.error(tag, err, stack);
      }
    }

    //endregion

    if (rules.isNotEmpty) {
      await _ruleDao.addRules(rules);
      for (var newRule in rules) {
        final opRecord = newOperationRecord(
          _idGenerator,
          _localDevInfo.baseDeviceInfo,
          .rule,
          .add,
          newRule.id,
        );
        await _opRecordDao.add(opRecord);
        await _syncPushNotifier.pushRecord(opRecord);
      }
    }
  }
}
