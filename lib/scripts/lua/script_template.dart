// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：template_script.lua。
//language=lua
const String scriptTemplateLua = r'''
-- 输入快照只读：params.id、params.type、params.content、params.extracted、params.source
-- 返回 content 必填，extracted 可选，persist 为 true 时写回历史记录，否则仅临时显示
-- type 为历史记录的固定元数据，不能修改
--
-- Input snapshot is read-only: params.id, params.type, params.content, params.extracted, params.source
-- Return content (required), extracted (optional); persist true writes back to history, otherwise temporary
-- type is fixed history metadata and cannot be changed
local content = params.content
return {
  content = content,
  extracted = params.extracted,
  persist = false,
}
''';

