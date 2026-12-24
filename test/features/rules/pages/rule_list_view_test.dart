import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/core/services/script/models/scripts_state.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/rules/enums/rules_page_tab.dart';
import 'package:clipshare/features/rules/pages/rule_list_view.dart';
import 'package:clipshare/features/rules/providers/rules_page_tab_provider.dart';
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

/// 构建一个最小脚本模块用于默认选中测试。
ScriptModule _module() {
  return const ScriptModule(
    moduleName: 'mod1',
    displayName: 'Module1',
    language: .lua,
    source: '',
    version: 0,
  );
}

/// 隔离 Lua 运行时与数据库，仅提供固定规则与模块列表。
class _FakeRulesExecutor extends RulesExecutorNotifier {
  final List<RuleItem> rules;
  final List<ScriptModule> scriptModules;

  _FakeRulesExecutor({List<RuleItem>? rules, List<ScriptModule>? scriptModules})
    : rules = rules ?? const [],
      scriptModules = scriptModules ?? const [];

  @override
  Future<RuleState> build() async {
    return RuleState(rules: rules, scriptModules: scriptModules);
  }
}

/// 隔离脚本数据库与 Lua 注册，提供空的脚本列表。
class _FakeScriptsNotifier extends ScriptsNotifier {
  @override
  Future<ScriptsState> build() async => const ScriptsState(scripts: []);
}

/// 固定规则页初始页签，用于验证默认选中随页签生效。
class _FakeRulesPageTabNotifier extends RulesPageTabNotifier {
  _FakeRulesPageTabNotifier(this.initialTab);

  final RulesPageTab initialTab;

  @override
  RulesPageTab build() => initialTab;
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

  /// 以桌面尺寸渲染规则列表，并注入规则/模块/初始页签，返回容器供断言选中态。
  Future<ProviderContainer> pumpDesktop(
    WidgetTester tester, {
    List<RuleItem> rules = const [],
    List<ScriptModule> scriptModules = const [],
    RulesPageTab tab = .rules,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 700);
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        rulesExecutorProvider.overrideWith(
          () => _FakeRulesExecutor(rules: rules, scriptModules: scriptModules),
        ),
        scriptsProvider.overrideWith(_FakeScriptsNotifier.new),
        rulesPageTabProvider.overrideWith(() => _FakeRulesPageTabNotifier(tab)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);
    await container.read(scriptsProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: RuleListView(
            rules: rules,
            scriptModules: scriptModules,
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
      ),
    );
    await tester.pump();
    await tester.pump();
    return container;
  }

  testWidgets('桌面端默认选中规则使用副本，切换页签不改写当前选中项', (tester) async {
    final rule = _rule();
    final container = await pumpDesktop(tester, rules: [rule]);

    final selected = container.read(rulesExecutorProvider).requireValue.selectedRuleItem;
    expect(selected, isNotNull);
    expect(identical(selected, rule), isFalse);
    // 编辑选中副本的集合字段不应污染列表中的原始规则。
    selected!.platforms.clear();
    expect(rule.platforms, isNotEmpty);

    await tester.tap(find.text('Scripts'));
    await tester.pumpAndSettle();

    final afterTabSwitch = container.read(rulesExecutorProvider).requireValue.selectedRuleItem;
    expect(afterTabSwitch?.id, rule.id);
    expect(container.read(scriptsProvider).value?.selectedScript, isNull);
  });

  testWidgets('桌面端位于模块页签时默认选中首个模块副本', (tester) async {
    final rule = _rule();
    final module = _module();
    final container = await pumpDesktop(
      tester,
      rules: [rule],
      scriptModules: [module],
      tab: .modules,
    );

    final state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem, isNull);
    expect(state.selectedLuaModuleItem?.moduleName, module.moduleName);
    expect(identical(state.selectedLuaModuleItem, module), isFalse);
  });

  testWidgets('桌面端规则页签下规则为空时默认回退选中首个模块', (tester) async {
    final module = _module();
    final container = await pumpDesktop(tester, scriptModules: [module]);

    final state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem, isNull);
    expect(state.selectedLuaModuleItem?.moduleName, module.moduleName);
    expect(identical(state.selectedLuaModuleItem, module), isFalse);
  });

  testWidgets('桌面端模块页签下模块为空时默认回退选中首个规则', (tester) async {
    final rule = _rule();
    final container = await pumpDesktop(tester, rules: [rule], tab: .modules);

    final state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem?.id, rule.id);
    expect(state.selectedLuaModuleItem, isNull);
  });
}
