// GENERATED CODE - DO NOT MODIFY BY HAND.
// 修改 lib/scripts 内源文件后运行 dart run tools/scripts/generate_lua_templates.dart。

/// 内置 Lua 模板，来源：template_script.lua。
//language=lua
const String scriptTemplateLua = r'''
-- 输入快照（只读）：params.id / params.type / params.content / params.extracted / params.source
-- 返回 content（必填，字符串）、extracted（可选）、persist（true 写回历史记录，false/省略仅临时显示）
-- type 为固定历史元数据，不能修改
local content = params.content
return {
  content = content,
  extracted = params.extracted,
  persist = false,
}
''';

