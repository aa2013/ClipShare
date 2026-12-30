// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：sandbox_env.lua。
//language=lua
const String luaSandboxEnv = r'''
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
''';

