-- @output script_template.dart
-- @const scriptTemplateLua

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
