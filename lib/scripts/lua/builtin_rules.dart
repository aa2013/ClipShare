// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：builtin_sensitive_filter.lua。
//language=lua
const String luaBuiltinSensitiveFilterRule = r'''
-- 内置「敏感内容过滤」规则。
-- 新增来源应用或匹配模式只需修改下方 CONFIG：
--   appKeywords 应用名或包名关键字，小写子串
--   patterns    内容正则，Dart RegExp 语法，反斜杠需写成 \\
--
-- Built-in sensitive content filter rule.
-- Adjust CONFIG only to add apps or patterns:
--   appKeywords app name or package keyword, lowercase substring
--   patterns    content regex in Dart RegExp syntax, escape backslash as \\
local CONFIG = {
  -- 命中动作：drop 丢弃不入库，sync-only 仅阻止同步
  -- Action on match: drop, or sync-only to keep local history
  action = 'drop',

  -- 密码管理器来源关键字，命中任一即视为敏感来源
  -- Password manager keywords, any hit is a sensitive source
  appKeywords = {
    '1password',
    'bitwarden',
    'keepass',
    'keepassxc',
    'enpass',
    'lastpass',
    'dashlane',
    'roboform',
    'passbolt',
    'protonpass',
    'nordpass',
    'keeper',
  },

  -- 内容特征，singleLine 为 true 时仅匹配单行文本，caseSensitive 默认 true
  -- Content patterns, singleLine limits matching to single-line text, caseSensitive defaults to true
  patterns = {
    {
      name = 'privateKey',
      pattern = '-----BEGIN (?:[A-Z0-9 ]+ )?(?:PRIVATE KEY|PGP PRIVATE KEY BLOCK)-----',
    },
    {
      name = 'jwt',
      pattern = '^eyJ[A-Za-z0-9_-]{8,}\\.eyJ[A-Za-z0-9_-]{8,}\\.[A-Za-z0-9_-]{8,}$',
      singleLine = true,
    },
    {
      name = 'githubToken',
      pattern = '\\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\\b|\\bgithub_pat_[A-Za-z0-9_]{22,}\\b',
    },
    {
      name = 'skToken',
      pattern = '\\bsk-(?:proj-|ant-|live_|test_)?[A-Za-z0-9_-]{20,}\\b',
    },
    {
      name = 'awsKey',
      pattern = '\\b(?:AKIA|ASIA)[0-9A-Z]{16}\\b',
    },
    {
      name = 'slackToken',
      pattern = '\\bxox[baprs]-[A-Za-z0-9-]{16,}\\b',
    },
    {
      name = 'bearerToken',
      pattern = '^Bearer[ \\t]+[A-Za-z0-9\\-._~+/]{20,}=*$',
      caseSensitive = false,
      singleLine = true,
    },
  },
}

local content = params.content or ''
local trimmed = content:gsub('^%s+', ''):gsub('%s+$', '')

-- 来源关键字匹配，source 为程序路径或包名，sourceName 为展示名
-- Match source id or display name against app keywords
local function matchSource()
  local source = string.lower(params.source or '')
  local sourceName = string.lower(params.sourceName or '')
  if source == '' and sourceName == '' then
    return nil
  end
  for _, keyword in ipairs(CONFIG.appKeywords) do
    if source:find(keyword, 1, true) or sourceName:find(keyword, 1, true) then
      return 'source:' .. keyword
    end
  end
  return nil
end

-- 内容特征匹配，命中返回特征名
-- Match content patterns and return the matched name
local function matchContent()
  if trimmed == '' then
    return nil
  end
  local multiline = trimmed:find('\n', 1, true) or trimmed:find('\r', 1, true)
  for _, item in ipairs(CONFIG.patterns) do
    local text = content
    if item.singleLine then
      if multiline then
        text = nil
      else
        text = trimmed
      end
    end
    if text then
      local caseSensitive = true
      if item.caseSensitive ~= nil then
        caseSensitive = item.caseSensitive
      end
      local matches = regex.match(text, item.pattern, caseSensitive, false, false)
      if #matches > 0 then
        return item.name
      end
    end
  end
  return nil
end

local reason = matchSource() or matchContent()
local isSensitive = reason ~= nil
-- 命中时按 action 决定是否丢弃，否则仅阻止同步
-- Drop on match unless action is sync-only, otherwise only block syncing
local isDropped = isSensitive and CONFIG.action ~= 'sync-only'

if isSensitive then
  log.debug('sensitive content filtered, reason = ' .. reason)
end

return {
  title = params.title,
  content = content,
  extractedContent = params.extracted,
  tags = params.tags or {},
  isSyncDisabled = params.preventSync or (isSensitive and not isDropped),
  isDropped = isDropped,
  isFinalRule = false,
}
''';

