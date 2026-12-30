import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:clipshare/scripts/lua/global_function.dart';
import 'package:clipshare/shared/utils/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter_embed_lua/lua_bindings.dart';
import 'package:flutter_embed_lua/lua_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

/// 测试中收到的单条沙箱日志。
typedef ReceivedLog = ({String runId, String level, String name, String message});

/// FFI 回调只能引用顶层函数，因此收集器放在顶层，由用例在 setUp 中清空。
final _logs = <ReceivedLog>[];
final _results = <String, String>{};

String _readLuaString(Pointer<lua_State> L, int index) {
  return LuaRuntime.lua.lua_tolstring(L, index, nullptr).cast<Utf8>().toDartString();
}

/// 以 UTF-8 字节长度压栈，避免非 ASCII 文本被截断。
void _pushLuaString(Pointer<lua_State> L, String value) {
  final bytes = utf8.encode(value);
  final ptr = malloc<Uint8>(bytes.length);
  try {
    ptr.asTypedList(bytes.length).setAll(0, bytes);
    LuaRuntime.lua.lua_pushlstring(L, ptr.cast(), bytes.length);
  } finally {
    malloc.free(ptr);
  }
}

/// 接收沙箱日志，记录 runId 与内容。
int _onLog(Pointer<lua_State> L) {
  _logs.add((
    runId: _readLuaString(L, 1),
    level: _readLuaString(L, 2),
    name: _readLuaString(L, 3),
    message: _readLuaString(L, 4),
  ));
  return 0;
}

/// 接收脚本执行结果。
int _onResult(Pointer<lua_State> L) {
  _results[_readLuaString(L, 1)] = _readLuaString(L, 2);
  return 0;
}

/// 宿主侧 base64 解码，供 Lua 侧还原经 base64 传入的动态参数。
int _base64Decode(Pointer<lua_State> L) {
  _pushLuaString(L, CryptoUtil.base64DecodeStr(_readLuaString(L, 1)));
  return 1;
}

/// 打开随仓库提供的 Lua 动态库；缺失时返回 false，由用例自身跳过。
bool _canOpenLua() {
  for (final path in <String>['lua54.dll', 'windows/lib/lua54.dll']) {
    try {
      DynamicLibrary.open(path);
      return true;
    } catch (_) {
      continue;
    }
  }
  return false;
}

void main() {
  if (!_canOpenLua()) {
    test('沙箱日志按 runId 归集', () {}, skip: '未找到 lua54.dll，无法加载 Lua 运行时');
    return;
  }

  late LuaRuntime lua;

  /// 加载用户脚本并同步执行，返回执行结果字符串。
  String runScript(String code, {required String runId, required String hash}) {
    final loaded = lua.run(
      "return __load_user_sandbox_method('${CryptoUtil.base64EncodeStr('script')}', "
      "'${CryptoUtil.base64EncodeStr(hash)}', "
      "'${CryptoUtil.base64EncodeStr(code)}', "
      "'${CryptoUtil.base64EncodeStr(runId)}')",
    );
    expect(loaded, 'OK');
    lua.run(
      "return run_user_sandbox_method('task-$hash', '$hash', '${CryptoUtil.base64EncodeStr('{}')}')",
    );
    return _results['task-$hash'] ?? '';
  }

  setUpAll(() {
    lua = LuaRuntime();
    lua.registerFunction('__log', Pointer.fromFunction<Int32 Function(Pointer<lua_State>)>(_onLog, 0));
    lua.registerFunction(
      '__onLuaAsyncResult',
      Pointer.fromFunction<Int32 Function(Pointer<lua_State>)>(_onResult, 0),
    );
    lua.registerFunction(
      '__base64Decode',
      Pointer.fromFunction<Int32 Function(Pointer<lua_State>)>(_base64Decode, 0),
    );

    lua.run(luaGlobalFun);
    final libPath = '${Directory.current.path}/assets/lua/?.lua'.replaceAll('\\', '/');
    expect(lua.run("return __init_runtime('${CryptoUtil.base64EncodeStr(libPath)}')"), 'OK');
    expect(
      lua.run(
        "return __init_global_runtime('${CryptoUtil.base64EncodeStr('dev-id')}', "
        "'${CryptoUtil.base64EncodeStr('dev-name')}', 1, "
        "'${CryptoUtil.base64EncodeStr('1.0.0')}', false, false, true, false, false)",
      ),
      'OK',
    );
  });

  setUp(() {
    _logs.clear();
    _results.clear();
  });

  test('测试执行的日志携带所属运行标识', () {
    runScript("log.info('hello')\nreturn { content = 'ok' }", runId: 'run-a', hash: 'h1');

    final infos = _logs.where((item) => item.message == 'hello').toList();
    expect(infos, hasLength(1));
    expect(infos.single.runId, 'run-a');
    expect(infos.single.level, 'info');
  });

  test('不同运行之间的日志互不串台', () {
    runScript("log.warn('from-a')\nreturn { content = 'a' }", runId: 'run-a', hash: 'ha');
    runScript("log.warn('from-b')\nreturn { content = 'b' }", runId: 'run-b', hash: 'hb');

    final fromA = _logs.where((item) => item.runId == 'run-a').map((item) => item.message);
    final fromB = _logs.where((item) => item.runId == 'run-b').map((item) => item.message);
    expect(fromA, contains('from-a'));
    expect(fromA, isNot(contains('from-b')));
    expect(fromB, contains('from-b'));
    expect(fromB, isNot(contains('from-a')));
  });

  test('空运行标识代表正式执行，走正式日志分支', () {
    runScript("log.error('prod')\nreturn { content = 'x' }", runId: '', hash: 'hp');

    final entries = _logs.where((item) => item.message == 'prod').toList();
    expect(entries, hasLength(1));
    expect(entries.single.runId, isEmpty);
  });

  test('print 与 log 共用同一运行标识', () {
    runScript("print('via-print')\nreturn { content = 'p' }", runId: 'run-p', hash: 'hpp');

    final entries = _logs.where((item) => item.message == 'via-print').toList();
    expect(entries, hasLength(1));
    expect(entries.single.runId, 'run-p');
  });
}
