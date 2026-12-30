part of 'rules_provider.dart';

typedef LuaFunction = Int32 Function(Pointer<lua_State>);

///只支持基础的类型
typedef LuaValue = Object?;

/// 主 Lua state。Dart C 回调里的 L 可能是 coroutine 的 lua_State，
/// 异步完成后要用主 state 重新进入 Lua，再由 task.lua 恢复等待中的协程。
late final Pointer<lua_State> _mainState;
late final ProviderContainer _refContainer;
final _luaCallbacks = <String, Completer<String>>{};
final _baseDioOptions = BaseOptions(
  connectTimeout: const Duration(seconds: 10),
  sendTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 30),
);
const _luaGlobalTag = 'luaGlobalFunction';
Dio _luaHttpDio = Dio(_baseDioOptions);

//region Lua 回调

///校验是否支持转为 lua 类型
void _validateLuaValue(LuaValue value) {
  if (value == null ||
      value is String ||
      value is int ||
      value is double ||
      value is bool) {
    return;
  }
  throw UnsupportedError(
    'Unsupported Lua callback argument: ${value.runtimeType}',
  );
}

///校验是否支持转为 lua 类型
void _validateLuaArgs(List<LuaValue> args) {
  for (final arg in args) {
    _validateLuaValue(arg);
  }
}

///注册 lua 回调方法引用，以供后续调用
int _registerLuaCallbackRef(Pointer<lua_State> L, int index) {
  final lua = LuaRuntime.lua;
  lua.lua_pushvalue(L, index);
  return lua.luaL_ref(L, LUA_REGISTRYINDEX);
}

///调用 lua 回调方法，并传入参数
void _callLuaCallbackRef(int callbackRef, List<LuaValue> args) {
  //校验类型
  _validateLuaArgs(args);
  final lua = LuaRuntime.lua;
  final L = _mainState;

  lua.lua_rawgeti(L, LUA_REGISTRYINDEX, callbackRef);

  for (final arg in args) {
    _pushValue2LuaCallback(L, arg);
  }

  final result = lua.lua_pcallk(L, args.length, 0, 0, 0, nullptr);

  if (result != LUA_OK) {
    final errorPtr = lua.lua_tolstring(L, -1, nullptr);
    final error = errorPtr.address == 0
        ? 'unknown lua error'
        : errorPtr.cast<Utf8>().toDartString();
    logger.error(_luaGlobalTag, 'Lua callback error: $error');
    lua.lua_settop(L, -2);
  }
  // 清理引用
  _cleanupLuaCallback(L, callbackRef);
}

///将参数入栈
int _raiseLuaCallbackError(
  Pointer<lua_State> L,
  Object error, [
  StackTrace? stack,
]) {
  logger.error(_luaGlobalTag, 'Lua native callback error: $error', stack);
  final errorPtr = error.toString().toNativeUtf8();
  LuaRuntime.lua.lua_pushstring(L, errorPtr.cast());
  calloc.free(errorPtr);
  return LuaRuntime.lua.lua_error(L);
}

void _pushValue2LuaCallback(Pointer<lua_State> L, LuaValue value) {
  final lua = LuaRuntime.lua;

  if (value == null) {
    lua.lua_pushnil(L);
  } else if (value is String) {
    final ptr = value.toNativeUtf8();
    lua.lua_pushstring(L, ptr.cast());
    calloc.free(ptr);
  } else if (value is int) {
    lua.lua_pushinteger(L, value);
  } else if (value is double) {
    lua.lua_pushnumber(L, value);
  } else if (value is bool) {
    lua.lua_pushboolean(L, value ? 1 : 0);
  } else {
    final ptr = value.toString().toNativeUtf8();
    lua.lua_pushstring(L, ptr.cast());
    calloc.free(ptr);
  }
}

/// 清理lua回调引用
void _cleanupLuaCallback(Pointer<lua_State> L, int callbackRef) {
  if (callbackRef != LUA_NOREF && callbackRef != LUA_REFNIL) {
    LuaRuntime.lua.luaL_unref(L, LUA_REGISTRYINDEX, callbackRef);
  }
}

//endregion

//region Lua 栈值读取

/// 读取字符串参数；数字按 Lua 语义转成字符串，其余类型与空指针一律报错。
String _readLuaString(Pointer<lua_State> L, int index) {
  final lua = LuaRuntime.lua;

  final type = lua.lua_type(L, index);
  if (type != LUA_TSTRING && type != LUA_TNUMBER) {
    throw ArgumentError('Expected string at argument $index');
  }

  final ptr = lua.lua_tolstring(L, index, nullptr);
  if (ptr.address == 0) {
    throw ArgumentError('Expected string at argument $index');
  }

  return ptr.cast<Utf8>().toDartString();
}

int _readLuaInt(Pointer<lua_State> L, int index) {
  final lua = LuaRuntime.lua;

  if (lua.lua_type(L, index) != LUA_TNUMBER) {
    throw ArgumentError('Expected number at argument $index');
  }

  return lua.lua_tointegerx(L, index, nullptr);
}

bool _isLuaNil(Pointer<lua_State> L, int index) {
  final lua = LuaRuntime.lua;
  return lua.lua_type(L, index) == LUA_TNIL;
}

//endregion

///lua 执行完成后回调结果
int _onLuaAsyncResult(Pointer<lua_State> L) {
  try {
    final callbackId = _readLuaString(L, 1);
    final result = _readLuaString(L, 2);
    final completer = _luaCallbacks[callbackId];
    if (completer == null) {
      logger.warn(_luaGlobalTag, 'not found Lua callbackId');
    } else {
      completer.complete(result);
      _luaCallbacks.remove(callbackId);
    }
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

///test
int _delay(Pointer<lua_State> L) {
  try {
    final seconds = _readLuaInt(L, 1);
    final callbackRef = _registerLuaCallbackRef(L, 2);
    Future.delayed(Duration(seconds: seconds), () {
      _callLuaCallbackRef(callbackRef, ['666']);
    });
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _log(Pointer<lua_State> L) {
  try {
    final runId = _readLuaString(L, 1);
    final level = _readLuaString(L, 2);
    final tagName = _readLuaString(L, 3);
    final msg = _readLuaString(L, 4);
    var logFunc = logger.debug;
    if (level == 'info') {
      logFunc = logger.info;
    } else if (level == 'warn') {
      logFunc = logger.warn;
    } else if (level == 'error') {
      logFunc = logger.error;
    }
    // 测试执行的输出按 runId 归集，避免并发测试互相串台
    if (runId.isNotEmpty) {
      final outputs = RulesExecutorNotifier._testOutputs.putIfAbsent(runId, () => <String>[]);
      outputs.add('[$level] | ${DateTime.now().format()} | [$tagName] | $msg');
    } else {
      logFunc('Lua', '$tagName | $msg');
    }
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _notify(Pointer<lua_State> L) {
  try {
    final title = _readLuaString(L, 1);
    final content = _readLuaString(L, 2);
    final notifier = _refContainer.read(notifyProvider.notifier);
    notifier.notify(
      title: title,
      content: content,
      key: 'lua_content_${content.hashCode}',
    );
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

//region 摘要

/// 以 UTF-8 字节长度压栈，避免非 ASCII 文本被截断；空串不分配零长度内存。
void _pushUtf8String(Pointer<lua_State> L, String value) {
  final lua = LuaRuntime.lua;
  final bytes = utf8.encode(value);
  if (bytes.isEmpty) {
    final empty = ''.toNativeUtf8();
    lua.lua_pushstring(L, empty.cast());
    calloc.free(empty);
    return;
  }
  final ptr = malloc<Uint8>(bytes.length);
  try {
    ptr.asTypedList(bytes.length).setAll(0, bytes);
    lua.lua_pushlstring(L, ptr.cast(), bytes.length);
  } finally {
    malloc.free(ptr);
  }
}

/// 读取首个字符串参数，把 [compute] 的结果压栈并返回 1，供单入参单出参的回调共用。
int _pushStringResult(Pointer<lua_State> L, String Function(String input) compute) {
  final content = _readLuaString(L, 1);
  _pushUtf8String(L, compute(content));
  return 1;
}

int _calcMd5(Pointer<lua_State> L) {
  try {
    return _pushStringResult(L, CryptoUtil.toMD5);
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _calcSHA1(Pointer<lua_State> L) {
  try {
    return _pushStringResult(L, CryptoUtil.toSHA1);
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _calcSHA256(Pointer<lua_State> L) {
  try {
    return _pushStringResult(L, CryptoUtil.toSHA256);
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _base64Encode(Pointer<lua_State> L) {
  try {
    return _pushStringResult(L, CryptoUtil.base64EncodeStr);
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

/// 解码 base64 文本并压栈。
int _base64Decode(Pointer<lua_State> L) {
  try {
    return _pushStringResult(L, CryptoUtil.base64DecodeStr);
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

//endregion

//region Android

int _androidSendHistoryChangedBroadcast(Pointer<lua_State> L) {
  try {
    final type = _readLuaString(L, 1);
    final content = _readLuaString(L, 2);
    final fromDevId = _readLuaString(L, 3);
    final fromDevName = _readLuaString(L, 4);
    final androidChannel = _refContainer.read(androidChannelProvider.notifier);
    final HistoryContentType contentType = .parse(type);
    if (contentType == .unknown) {
      return 0;
    }
    androidChannel.sendHistoryChangedBroadcast(
      contentType,
      content,
      fromDevId,
      fromDevName,
    );
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

int _androidToast(Pointer<lua_State> L) {
  try {
    final content = _readLuaString(L, 1);
    final androidChannel = _refContainer.read(androidChannelProvider.notifier);
    androidChannel.toast(content);
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

//endregion

//region 正则

/// 读取可选布尔参数；nil 等非布尔值按 false 处理，与 Lua 调用省略参数的习惯一致。
bool _readLuaBoolOrFalse(Pointer<lua_State> L, int index) {
  return LuaRuntime.lua.lua_toboolean(L, index) != 0;
}

/// 按参数构造正则；非法正则抛出的 FormatException 由调用方转换为沙箱错误。
RegExp _buildLuaRegExp(Pointer<lua_State> L, String pattern) {
  return RegExp(
    pattern,
    caseSensitive: _readLuaBoolOrFalse(L, 3),
    multiLine: _readLuaBoolOrFalse(L, 4),
    dotAll: _readLuaBoolOrFalse(L, 5),
  );
}

/// 匹配结果表：键为从 1 开始的序号，值为匹配文本或各捕获组。
void _pushMatchTables(Pointer<lua_State> L, Iterable<RegExpMatch> matches, {required bool groupsOnly}) {
  final lua = LuaRuntime.lua;
  lua.lua_createtable(L, 0, 0);
  var index = 1;
  for (final match in matches) {
    if (groupsOnly) {
      final groupCount = match.groupCount;
      if (groupCount == 0) {
        continue;
      }
      lua.lua_createtable(L, 0, 0);
      for (var i = 1; i <= groupCount; i++) {
        final groupStr = match.group(i);
        if (groupStr == null) {
          continue;
        }
        _pushLuaStringEntry(L, i, groupStr);
      }
      lua.lua_pushinteger(L, index);
      lua.lua_pushvalue(L, -2);
      lua.lua_settable(L, -4);
      lua.lua_settop(L, -2);
    } else {
      final groupStr = match.group(0);
      if (groupStr == null) {
        continue;
      }
      _pushLuaStringEntry(L, index, groupStr);
    }
    index++;
  }
}

/// 将字符串以 UTF-8 字节长度写入表 index=key 处，避免非 ASCII 文本被截断。
void _pushLuaStringEntry(Pointer<lua_State> L, int key, String value) {
  final lua = LuaRuntime.lua;
  lua.lua_pushinteger(L, key);
  _pushUtf8String(L, value);
  lua.lua_settable(L, -3);
}

/// 正则匹配，返回匹配文本列表。
int _regexMatch(Pointer<lua_State> L) {
  try {
    final content = _readLuaString(L, 1);
    final regExp = _buildLuaRegExp(L, _readLuaString(L, 2));
    _pushMatchTables(L, regExp.allMatches(content), groupsOnly: false);
    return 1;
  } catch (err, stack) {
    // 非法正则等错误交由 Lua 侧抛错，避免异常穿过 FFI 边界
    return _raiseLuaCallbackError(L, err, stack);
  }
}

/// 正则匹配获取捕获组，返回每次匹配的捕获组列表。
int _regexMatchGroups(Pointer<lua_State> L) {
  try {
    final content = _readLuaString(L, 1);
    final regExp = _buildLuaRegExp(L, _readLuaString(L, 2));
    _pushMatchTables(L, regExp.allMatches(content), groupsOnly: true);
    return 1;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

//endregion

//region HTTP

int _luaHttpRequest(Pointer<lua_State> L) {
  try {
    final url = _readLuaString(L, 1);
    final optionsMap = Map<String, dynamic>.from(
      jsonDecode(_readLuaString(L, 2)),
    );
    Object? data;
    if (!_isLuaNil(L, 3)) {
      data = _readLuaString(L, 3);
    }
    final callbackRef = _registerLuaCallbackRef(L, 4);
    _luaHttpDio
        .request(
      url,
      data: data,
      options: Options(
        method: optionsMap['method'],
        headers: optionsMap['headers'] as Map<String, dynamic>?,
        contentType: optionsMap['contentType'],
      ).copyWith(
        connectTimeout:
            optionsMap['connectTimeout'] ?? _baseDioOptions.connectTimeout,
        sendTimeout: optionsMap['sendTimeout'] ?? _baseDioOptions.sendTimeout,
        receiveTimeout:
            optionsMap['receiveTimeout'] ?? _baseDioOptions.receiveTimeout,
      ),
    )
        .then((response) {
      _callLuaCallbackRef(callbackRef, [
        jsonEncode(_response2Map(response)),
      ]);
    }).catchError((error) {
      logger.error(_luaGlobalTag, error);
      _callLuaCallbackRef.call(callbackRef, [
        jsonEncode(_error2Map(error)),
      ]);
    });
    return 0;
  } catch (err, stack) {
    return _raiseLuaCallbackError(L, err, stack);
  }
}

Map<String, Object?> _response2Map(Response response) {
  return {
    'ok': true,
    'statusCode': response.statusCode,
    'statusMessage': response.statusMessage,
    'headers': response.headers.map.map(
      (key, value) => MapEntry(key, value.join(',')),
    ),
    'body': response.data,
  };
}

Map<String, Object?> _error2Map(Object error) {
  if (error is DioException) {
    return {
      'ok': false,
      'statusCode': error.response?.statusCode,
      'statusMessage': error.response?.statusMessage,
      'message': error.message,
      'body': error.response?.data,
    };
  }

  return {
    'ok': false,
    'message': error.toString(),
  };
}

//endregion
