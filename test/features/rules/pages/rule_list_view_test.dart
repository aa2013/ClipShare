import 'package:clipshare/features/rules/pages/rule_list_view.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/rule/rule_regex_content.dart';
import 'package:clipshare/shared/models/rule/rule_script_content.dart';
import 'package:clipshare/shared/widgets/card_select_mark.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 构建一条最小可用的正则规则。
RuleItem _rule() {
  return RuleItem(
    id: 1,
    version: 0,
    name: 'Rule1',
    platforms: SupportPlatForm.values.toSet(),
    sources: {},
    trigger: .onCopy,
    type: .regex,
    regex: RuleRegexContent(
      mainRegex: '.*',
      allowExtractData: false,
      extractRegex: '',
      allowAddTag: false,
      tags: {},
      preventSync: false,
      isFinal: false,
      mode: .defaultMode,
    ),
    script: RuleScriptContent(language: .lua, content: ''),
    enabled: true,
    order: 1,
  );
}

/// 构建规则列表测试壳；小屏下不触发桌面端默认规则选中逻辑，避免读取规则执行器与 Lua 运行时。
Widget _buildApp(List<RuleItem> rules) {
  return ProviderScope(
    child: MaterialApp(
      theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
      home: RuleListView(
        rules: rules,
        scriptModules: const [],
        scripts: const [],
        onRuleDragged: () {},
        onRuleItemChanged: (_) {},
        onRuleItemTap: (_) async => true,
        onRuleItemAdd: (_) {},
        onRuleItemRemove: (_) {},
        onScriptModuleItemTap: (_) async => true,
        onScriptModuleItemAdd: (_) {},
        onScriptModuleItemRemove: (_) {},
        onScriptItemTap: (_) async => true,
        onScriptItemAdd: (_) {},
        onScriptItemRemove: (_) {},
        onScriptItemEnabledChanged: (_, _) async => true,
      ),
    ),
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('多选态点击卡片切换选中，勾选标记为纯视觉且不出现 CCheckbox', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 700);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildApp([_rule()]));
    await tester.pumpAndSettle();

    expect(find.byType(CardSelectMark), findsNothing);
    expect(find.byType(CCheckbox), findsNothing);

    await tester.longPress(find.text('Rule1'));
    await tester.pumpAndSettle();

    expect(find.byType(CardSelectMark), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byType(CCheckbox), findsNothing);

    await tester.tap(find.text('Rule1'));
    await tester.pumpAndSettle();

    expect(find.byType(CardSelectMark), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);

    await tester.tap(find.text('Rule1'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('搜索框按名称过滤规则列表', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 700);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildApp([_rule()]));
    await tester.pumpAndSettle();

    expect(find.text('Rule1'), findsOneWidget);

    await tester.enterText(find.byType(CInput), 'no-match');
    await tester.pumpAndSettle();

    expect(find.text('Rule1'), findsNothing);

    await tester.enterText(find.byType(CInput), 'Rule');
    await tester.pumpAndSettle();

    expect(find.text('Rule1'), findsOneWidget);
  });
}
