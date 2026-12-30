import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:clipshare/core/services/script/script_executor.dart';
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
  ///
  /// [budget] 为指令预算，<=0 表示不设上限。
  String runScript(String code, {required String runId, required String hash, int budget = 100000}) {
    final loaded = lua.run(
      "return __load_user_sandbox_method('${CryptoUtil.base64EncodeStr('script')}', "
      "'${CryptoUtil.base64EncodeStr(hash)}', "
      "'${CryptoUtil.base64EncodeStr(code)}', "
      "'${CryptoUtil.base64EncodeStr(runId)}', 100000)",
    );
    expect(loaded, 'OK');
    lua.run(
      "return run_user_sandbox_method('task-$hash', '$hash', '${CryptoUtil.base64EncodeStr('{}')}', $budget)",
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

  group('指令预算守卫', () {
    /// 取指定运行最后一次（执行阶段）的预算上报。
    ///
    /// 加载构造函数与执行函数各上报一次，这里只关心执行阶段那条。
    ({String runId, String level, String name, String message})? lastBudgetLog(String runId) {
      final matched = _logs.where((item) => item.runId == runId && item.message.startsWith('instruction budget used:'));
      return matched.isEmpty ? null : matched.last;
    }

    test('Dart 侧错误前缀与 Lua 侧一致', () {
      // 前缀是跨语言的字符串契约，改动任一侧都会让超限识别失效
      expect(lua.run('return luaScriptBudgetError'), luaScriptBudgetError);
    });

    test('死循环被预算中止', () {
      final result = runScript('while true do end', runId: 'run-loop', hash: 'loop', budget: 20000);

      expect(result, contains(luaScriptBudgetError));
      final exceeded = _logs.where((item) => item.message.contains('(exceeded)'));
      expect(exceeded, isNotEmpty);
      expect(exceeded.every((item) => item.runId == 'run-loop'), isTrue);
    });

    test('pcall 无法吞掉预算错误绕过守卫', () {
      const code = '''
while true do
  pcall(function()
    local n = 0
    for i = 1, 100000 do n = n + i end
  end)
end
''';
      final result = runScript(code, runId: '', hash: 'pcall-loop', budget: 20000);

      expect(result, contains(luaScriptBudgetError));
    });

    test('xpcall 无法吞掉预算错误绕过守卫', () {
      const code = '''
while true do
  xpcall(function()
    local n = 0
    for i = 1, 100000 do n = n + i end
  end, function(e) return e end)
end
''';
      final result = runScript(code, runId: '', hash: 'xpcall-loop', budget: 20000);

      expect(result, contains(luaScriptBudgetError));
    });

    test('协程内死循环同样受预算约束', () {
      const code = '''
local co = coroutine.create(function() while true do end end)
while true do coroutine.resume(co) end
''';
      final result = runScript(code, runId: '', hash: 'co-loop', budget: 20000);

      expect(result, contains(luaScriptBudgetError));
    });

    test('正常代码不受预算影响并上报消耗', () {
      final result = runScript(
        'local s = 0\nfor i = 1, 100 do s = s + i end\nreturn { content = tostring(s) }',
        runId: 'run-ok',
        hash: 'ok',
        budget: 20000,
      );

      expect(result, contains('5050'));
      final reported = lastBudgetLog('run-ok');
      expect(reported, isNotNull);
      expect(reported!.message, contains('/20000'));
      expect(reported.message, isNot(contains('exceeded')));
    });

    test('不设上限时仍上报消耗', () {
      runScript('local s = 0\nfor i = 1, 10 do s = s + i end\nreturn { content = tostring(s) }',
          runId: 'run-nolimit', hash: 'nolimit', budget: 0);

      final reported = lastBudgetLog('run-nolimit');
      expect(reported, isNotNull);
      expect(reported!.message, contains('/unlimited'));
      expect(reported.message, isNot(contains('exceeded')));
    });

    test('测试执行的预算上报归集到该运行', () {
      runScript('return { content = "t" }', runId: 'run-budget', hash: 'hb', budget: 20000);

      final entries = _logs.where((item) => item.message.startsWith('instruction budget used:')).toList();
      expect(entries, isNotEmpty);
      expect(entries.every((item) => item.runId == 'run-budget'), isTrue);
    });
  });
}
