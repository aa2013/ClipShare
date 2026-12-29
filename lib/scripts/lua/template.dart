// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：template_rule.lua。
//language=lua
const String luaTemplateRule = r'''
-- 返回结果结构，字段含义见注释
-- Returned result structure, see comments for each field
local content = params.content
return {
  -- 通知标题，仅通知类型有效
  -- Notification title, only used by notification content
  title = params.title,
  -- 内容或通知内容
  -- Content or notification content
  content = content,
  -- 提取出的内容
  -- Extracted content
  extractedContent = params.extracted,
  -- 标签列表
  -- Tag list
  tags = params.tags or {},
  -- 是否阻止同步
  -- Whether syncing is blocked
  isSyncDisabled = params.preventSync or false,
  -- 是否丢弃本次内容
  -- Whether to drop this content
  isDropped = false,
  -- 是否作为最终规则终止后续处理
  -- Whether to stop processing further rules
  isFinalRule = false,
}
''';

