// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：global_function.lua。
//language=lua
const String luaGlobalFun = r'''
-- 沙箱全局访问异常
function sandboxGlobalAccessError(_, k)
  error("global '" .. k .. "' is readonly, try use 'local " .. k .. "' instead", 2)
end
-- 将 table 转为只读
function table_readonly(t)
  return setmetatable({}, {
          __index = t,
          __newindex = sandboxGlobalAccessError,
          __metatable = false
      })
end

-- 将表结构转为string形式
function table_struct_to_string(tb)
    local result = {}
    for k, v in pairs(tb) do
        local t = type(v)
        if t == "function" then
            result[k] = "[function]"
        elseif t == "table" then
            local innerTable = table_struct_to_string(v)
            result[k] = innerTable
        else
            result[k] = t
        end
    end
    return result
end

-- 用户脚本池：hash -> { fn = 函数, runId = 日志归集标识, name = 显示名 }
__userscripts_map = {}

-- 指令预算超限错误前缀，Dart 侧据此把超限与普通脚本错误区分开。
luaScriptBudgetError = 'ERR: script budget exceeded'

-- hook 粒度：每累计多少条指令回调一次守卫。越小越准，开销也越高。
luaGuardHookStep = 1000

-- 当前生效的守卫栈；run_guarded 进出时压栈/弹栈，供沙箱内新建协程时补挂 hook。
__guardStack = {}

-- 给当前线程挂上最新守卫的 hook。
--
-- debug.sethook 按线程生效，脚本新建的协程是独立线程，不会继承 hook，
-- 因此沙箱内的 coroutine.create/wrap 会在协程体内调用本函数补挂。
-- 守卫已超限时直接报错，避免新建协程成为绕过入口。
function __armCurrentGuard()
  local guard = __guardStack[#__guardStack]
  if not guard then
    return
  end
  if guard.exhausted then
    error(luaScriptBudgetError, 0)
  end
  debug.sethook(guard.hook, '', luaGuardHookStep)
end

-- 执行守卫：以指令预算包裹一次用户代码执行，返回是否成功与结果。
--
-- 计量单位是指令数而非墙钟时间：await 让出期间计数自然停止，度量的是 CPU 消耗。
-- budget <= 0 表示不设上限，此时仍计数并上报消耗，仅不中止。
-- 超限后置 exhausted 并把检查间隔压到每条指令，配合沙箱内不可吞错的
-- pcall/xpcall/coroutine 包装，用户无法用错误捕获把循环继续下去。
-- 无论正常结束还是中途报错都由 xpcall 收尾卸掉 hook，避免残留 hook 影响宿主代码。
local function run_guarded(runId, funcName, budget, fn, ...)
  local limit = (budget and budget > 0) and budget or math.huge
  local guard = { steps = 0, exhausted = false, limit = limit }
  guard.hook = function()
    if guard.exhausted then
      debug.sethook()
      error(luaScriptBudgetError, 0)
    end
    guard.steps = guard.steps + luaGuardHookStep
    if guard.steps >= guard.limit then
      guard.exhausted = true
      -- 先卸 hook 再报错：hook 内抛错后的收尾代码（含 __log 上报）仍在 hook 覆盖下，
      -- 若继续挂着会被再次打断，消耗量就永远报不出来；后续再进入会由上面的分支续报
      debug.sethook()
      error(luaScriptBudgetError, 0)
    end
  end
  __guardStack[#__guardStack + 1] = guard
  local args = table.pack(...)
  local ok, result = xpcall(function()
    debug.sethook(guard.hook, '', luaGuardHookStep)
    return fn(table.unpack(args, 1, args.n))
  end, function(err)
    return err
  end)
  debug.sethook()
  table.remove(__guardStack)
  -- 消耗量经统一日志通道上报：测试执行归集到测试面板，正式执行写入日志
  local limitText = (limit == math.huge) and 'unlimited' or tostring(limit)
  __log(runId, 'debug', funcName, 'instruction budget used: ' .. guard.steps .. '/' .. limitText
    .. (guard.exhausted and ' (exceeded)' or ''))
  if not ok then
    error(result, 0)
  end
  return true, result
end

-- 初始化 Lua 运行库：库路径经 base64 传入，随后加载 json/task 并导出 async/await。
function __init_runtime(luaLibPathB64)
  package.path = package.path..';'..__base64Decode(luaLibPathB64)
  json = require('dkjson')
  task = require('task')
  async = task.async
  await = task.await
  return 'OK'
end

-- 初始化全局变量与自定义模块；动态值经 base64 传入，避免引号或换行破坏 Lua 源码。
function __init_global_runtime(devIdB64, devNameB64, versionNumber, versionNameB64, platformIsAndroid, platformIsLinux, platformIsWindows, platformIsMacOS, platformIsIOS)
  __devId = __base64Decode(devIdB64)
  __devName = __base64Decode(devNameB64)
  __versionNumber = versionNumber
  __versionName = __base64Decode(versionNameB64)
  __platformIsAndroid = platformIsAndroid
  __platformIsLinux = platformIsLinux
  __platformIsWindows = platformIsWindows
  __platformIsMacOS = platformIsMacOS
  __platformIsIOS = platformIsIOS
  -- 自定义模块
  __customModules = {
  json = table_readonly({
    encode = function(...)
      return json.encode(...)
    end,
    decode = function(...)
      return json.decode(...)
    end,
  }),
  http = table_readonly({
    getAsync = async(function(url, options)
      local t = task.create()
      options = options or {}
      options.method = 'get'
      __httpRequest(url, json.encode(options), nil, function(result)
        local ok, value = pcall(json.decode, result)
        if ok then
          t.result = value
        else
          t.error = value
        end
        t:done()
      end)
      return await(t)
    end),
    postAsync = async(function(url, options, body)
      local t = task.create()
      options = options or {}
      options.method = 'post'
      local data = nil
      if body then
        -- todo pcall
        data = json.encode(body)
      end
      __httpRequest(url, json.encode(options), data, function(result)
        local ok, value = pcall(json.decode, result)
        if ok then
          t.result = value
        else
          t.error = value
        end
        t:done()
      end)
      return t
    end),
    putAsync = async(function(url, options, body)
      local t = task.create()
      options = options or {}
      options.method = 'put'
      local data = nil
      if body then
        data = json.encode(body)
      end
      __httpRequest(url, json.encode(options), data, function(result)
        local ok, value = pcall(json.decode, result)
        if ok then
          t.result = value
        else
          t.error = value
        end
        t:done()
      end)
      return t
    end),
    deleteAsync = async(function(url, options, body)
      local t = task.create()
      options = options or {}
      options.method = 'delete'
      local data = nil
      if body then
        data = json.encode(body)
      end
      __httpRequest(url, json.encode(options), data, function(result)
        local ok, value = pcall(json.decode, result)
        if ok then
          t.result = value
        else
          t.error = value
        end
        t:done()
      end)
      return t
    end)
  }),
  notify = __notify,
  ContentType = table_readonly({
    sms = 'sms',
    text = 'text',
    image = 'image',
    notification = 'notification',
  }),
  self = table_readonly({
    devId = __devId,
    devName = __devName,
  }),
  app = table_readonly({
    versionName = __versionName,
    versionNumber = __versionNumber,
  }),
  Platform = table_readonly({
    isAndroid = __platformIsAndroid,
    isIOS = __platformIsIOS,
    isWindows = __platformIsWindows,
    isMacOS = __platformIsMacOS,
    isLinux = __platformIsLinux,
  }),
  android = table_readonly({
    toast = __androidToast,
    sendHistoryChangedBroadcast = __androidSendHistoryChangedBroadcast,
  }),
  crypto = table_readonly({
    calcMD5 = __calcMD5,
    calcSHA1 = __calcSHA1,
    calcSHA256 = __calcSHA256,
  }),
  base64 = table_readonly({
    encode = __base64Encode,
    decode = __base64Decode,
  }),
  regex = table_readonly({
     match = __regexMatch,
     matchGroups = __regexMatchGroups,
  }),
  async = async,
  await = await,
  task = table_readonly({
    async = async,
    await = await,
    create = task.create,
  })
}

  return 'OK'
end

-- 构造用户沙箱作用域；日志标记由此闭包固定。
-- runId 非空表示测试执行，宿主按该 id 归集输出；为空表示生产执行，直接写日志。
local function create_user_sandbox_scope(runId, funcName)
  local function to_string(...)
  local result = {}
  for _, v in ipairs({...}) do
    result[#result + 1] = tostring(v)
  end
  return table.concat(result, ", ")
end
local log = {
  debug = function(...) __log(runId, 'debug', funcName, to_string(...)) end,
  warn = function(...) __log(runId, 'warn', funcName, to_string(...)) end,
  info = function(...) __log(runId, 'info', funcName, to_string(...)) end,
  error = function(...) __log(runId, 'error', funcName, to_string(...)) end,
}

-- 是否为预算超限错误。这类错误不允许被用户代码捕获，否则循环可以绕过守卫。
local function is_budget_error(err)
  return type(err) == 'string' and err:sub(1, #luaScriptBudgetError) == luaScriptBudgetError
end

-- 可捕获错误的包装：命中预算超限时重新抛出，让守卫继续向上终止执行。
local sandbox_pcall = function(fn, ...)
  local result = table.pack(pcall(fn, ...))
  if not result[1] and is_budget_error(result[2]) then
    error(result[2], 0)
  end
  return table.unpack(result, 1, result.n)
end

-- 同上；预算超限不交给用户 handler，而是原样返回后再抛出，避免 handler 把它吞掉。
local sandbox_xpcall = function(fn, handler, ...)
  local args = table.pack(...)
  local result = table.pack(xpcall(fn, function(err)
    if is_budget_error(err) then
      return err
    end
    return handler(err)
  end, table.unpack(args, 1, args.n)))
  if not result[1] and is_budget_error(result[2]) then
    error(result[2], 0)
  end
  return table.unpack(result, 1, result.n)
end

-- 新建的协程是独立线程，不继承当前 hook；在协程体内先补挂守卫再执行。
-- resume 命中预算超限时直接抛出：按 Lua 语义它会把错误当返回值交回（false, err），
-- 若用户在外层循环里反复 resume，返回值被忽略就绕过了守卫。
local sandbox_coroutine = {
  status = coroutine.status,
  running = coroutine.running,
  isyieldable = coroutine.isyieldable,
  yield = coroutine.yield,
  close = coroutine.close,
  resume = function(co, ...)
    local result = table.pack(coroutine.resume(co, ...))
    if not result[1] and is_budget_error(result[2]) then
      error(result[2], 0)
    end
    return table.unpack(result, 1, result.n)
  end,
  create = function(fn)
    return coroutine.create(function(...)
      __armCurrentGuard()
      return fn(...)
    end)
  end,
  wrap = function(fn)
    return coroutine.wrap(function(...)
      __armCurrentGuard()
      return fn(...)
    end)
  end,
}

local scope = {
  assert = assert,
  error = error,
  pcall = sandbox_pcall,
  xpcall = sandbox_xpcall,
  tonumber = tonumber,
  tostring = tostring,
  type = type,
  ipairs = ipairs,
  pairs = pairs,
  next = next,
  select = select,
  math = math,
  table = table,
  string = string,
  coroutine = sandbox_coroutine,
  unpack = table.unpack or unpack,
  utf8 = utf8,
  os = {
    clock = os.clock,
    date = os.date,
    time = os.time,
    difftime = os.difftime,
  },
  _VERSION = _VERSION,
  log = log,
  print = log.debug,
  warn = log.warn,
}
for name, module in pairs(__customModules) do
  scope[name] = module
end

  return scope
end

function remove_user_sandbox_method(script_hash)
  __userscripts_map[script_hash] = nil
end

-- 执行用户脚本；预算按调用方传入，<=0 不设上限。结果经 __onLuaAsyncResult 回传。
function _run_user_sandbox_method(taskId, script_hash, paramsJson, budget)
  if not script_hash then
    script_hash = ''
  end
  local entry = __userscripts_map[script_hash]
  if not entry then
    error('ERR: not found user script: ' .. script_hash, 0)
  end
  local params = json.decode(paramsJson)
  local ok, scriptResult = run_guarded(entry.runId, entry.name, budget, entry.fn, params)
  local returnResult = ''
  if type(scriptResult) == "table" then
    returnResult = json.encode(scriptResult)
  else
    returnResult = tostring(scriptResult)
  end
  __onLuaAsyncResult(taskId, returnResult)
end
function run_user_sandbox_method(taskId, script_hash, paramsJson, budget)
  local awaiter = async(_run_user_sandbox_method)(taskId, script_hash, paramsJson, budget)
  awaiter:onCompleted(function()
    if awaiter.error ~= nil then
      __onLuaAsyncResult(taskId, tostring(awaiter.error))
    end
  end)
  return awaiter
end

-- 加载用户沙箱函数；名称、hash、代码与运行标识经 base64 传入，避免拼接破坏 Lua 源码。
-- 构造函数本身的 chunk 也要走守卫：chunk 在 load 后被立即执行，顶层若写死循环同样能卡死。
function __load_user_sandbox_method(funcNameB64, funcHashB64, codeB64, runIdB64, budget)
  local funcName = __base64Decode(funcNameB64)
  local funcHash = __base64Decode(funcHashB64)
  local code = __base64Decode(codeB64)
  local runId = __base64Decode(runIdB64)
  local scope = create_user_sandbox_scope(runId, funcName)
  local env = setmetatable({}, {
      __index = scope,
      __newindex = sandboxGlobalAccessError
  })
  local func, err = load('return function(params) ' .. code .. '\nend', 'sandbox', 't', env)
  if not func then
      return err
  end

  local ok, fn = run_guarded(runId, funcName, budget, func)
  if not ok then
      return fn
  end

  __userscripts_map[funcHash] = { fn = fn, runId = runId, name = funcName }
  __log(runId, 'debug', funcName, 'loaded fun: ' .. funcHash)
  return 'OK'
end

-- 加载自定义 Lua 模块；模块名与代码经 base64 传入，预算由调用方给出。
function __load_lua_module(moduleNameB64, codeB64, budget)
  local moduleName = __base64Decode(moduleNameB64)
  local code = __base64Decode(codeB64)
  local scope = create_user_sandbox_scope('', 'module: ' .. moduleName)
  local env = setmetatable({}, {
      __index = scope,
      __newindex = sandboxGlobalAccessError
  })
  local chunk, err = load(code, 'sandbox', 't', env)
  if not chunk then
      return err
  end
  local ok, result = run_guarded('', 'module: ' .. moduleName, budget, chunk)
  if not ok then
      return result
  end
  __customModules[moduleName] = table_readonly(result)
  __log('', 'debug', 'module: ' .. moduleName, 'loaded module')
  return 'OK'
end

-- 编译自定义 Lua 模块；代码与类型错误文案经 base64 传入，预算由调用方给出。
function __compile_lua_module(codeB64, typeErrorMsgB64, budget)
  local code = __base64Decode(codeB64)
  local typeErrorMsg = __base64Decode(typeErrorMsgB64)
  local scope = create_user_sandbox_scope('', 'compile module')
  local env = setmetatable({}, {
      __index = scope,
      __newindex = sandboxGlobalAccessError
  })
  local chunk, err = load(code, 'sandbox', 't', env)
  if not chunk then
      return err
  end
  local ok, result = run_guarded('', 'compile module', budget, chunk)
  if not ok then
      return result
  end
  if type(result) ~= 'table' then
      return typeErrorMsg
  end
  local struct = table_struct_to_string(result)
  return 'table:' .. json.encode(struct)
end
''';

