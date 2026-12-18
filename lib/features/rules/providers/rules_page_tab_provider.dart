import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../enums/rules_page_tab.dart';

part 'rules_page_tab_provider.g.dart';

/// 规则页当前页签，供历史脚本管理等入口跨页面切换到指定页签。
@Riverpod(keepAlive: true)
class RulesPageTabNotifier extends _$RulesPageTabNotifier {
  @override
  RulesPageTab build() => .rules;

  /// 切换规则页页签。
  void set(RulesPageTab tab) {
    if (state == tab) {
      return;
    }
    state = tab;
  }
}
