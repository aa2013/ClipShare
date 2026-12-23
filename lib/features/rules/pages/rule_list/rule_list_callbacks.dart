import 'dart:async';

import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/script/script_item.dart';

/// 规则点击回调；返回 true 表示选中已生效。
typedef OnRuleItemTap = FutureOr<bool> Function(RuleItem item);

/// 脚本模块点击回调；返回 true 表示选中已生效。
typedef OnScriptModuleItemTap = FutureOr<bool> Function(ScriptModule item);

/// 脚本点击回调；返回 true 表示选中已生效。
typedef OnScriptItemTap = FutureOr<bool> Function(ScriptItem item);

/// 脚本启用状态切换回调；返回 true 表示保存成功。
typedef OnScriptItemEnabledChanged = FutureOr<bool> Function(ScriptItem script, bool enabled);
