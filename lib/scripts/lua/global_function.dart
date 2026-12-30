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

-- 用户脚本池
__userscripts_map = {}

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
local scope = {
  assert = assert,
  error = error,
  pcall = pcall,
  xpcall = xpcall,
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
  coroutine = coroutine,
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
function _run_user_sandbox_method(taskId, script_hash, paramsJson)
  if not script_hash then
    script_hash = ''
  end
  local script = __userscripts_map[script_hash]
  if not script then
    error('ERR: not found user script: ' .. script_hash, 0)
  end
  local scriptResult = script(json.decode(paramsJson))
  local returnResult = ''
  if type(scriptResult) == "table" then
    returnResult = json.encode(scriptResult)
  else
    returnResult = tostring(scriptResult)
  end
  __onLuaAsyncResult(taskId, returnResult)
end
function run_user_sandbox_method(taskId, script_hash, paramsJson)
  local awaiter = async(_run_user_sandbox_method)(taskId, script_hash, paramsJson)
  awaiter:onCompleted(function()
    if awaiter.error ~= nil then
      __onLuaAsyncResult(taskId, tostring(awaiter.error))
    end
  end)
  return awaiter
end

-- 加载用户沙箱函数；名称、hash、代码与运行标识经 base64 传入，避免拼接破坏 Lua 源码。
function __load_user_sandbox_method(funcNameB64, funcHashB64, codeB64, runIdB64)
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

  __userscripts_map[funcHash] = func()
  __log(runId, 'debug', funcName, 'loaded fun: ' .. funcHash)
  return 'OK'
end

-- 加载自定义 Lua 模块；模块名与代码经 base64 传入。
function __load_lua_module(moduleNameB64, codeB64)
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
  local ok, result = pcall(chunk)
  if not ok then
      return result
  end
  __customModules[moduleName] = table_readonly(result)
  __log('', 'debug', 'module: ' .. moduleName, 'loaded module')
  return 'OK'
end

-- 编译自定义 Lua 模块；代码与类型错误文案经 base64 传入。
function __compile_lua_module(codeB64, typeErrorMsgB64)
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
  local ok, result = pcall(chunk)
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

