import 'dart:typed_data';

import 'package:clipshare/core/database/tables/app_info.dart';
import 'package:clipshare/core/database/tables/rule.dart';
import 'package:clipshare/core/database/tables/script_module.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/rules/models/rule_state.dart';
import 'package:clipshare/core/services/rules/rules_provider.dart';
import 'package:clipshare/features/rules/pages/rule_detail.dart';
import 'package:clipshare/features/rules/pages/script_module_detail.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/rule/rule_content_type.dart';
import 'package:clipshare/shared/enums/rule/rule_script_language.dart';
import 'package:clipshare/shared/enums/rule/rule_trigger.dart';
import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare/shared/models/rule/rule_regex_content.dart';
import 'package:clipshare/shared/models/rule/rule_script_content.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/history_notifier_fakes.dart';

/// 隔离 Lua 运行时与短信权限准备的规则服务替身，可注入当前选中规则/模块。
class _DetailRulesExecutor extends RulesExecutorNotifier {
  RuleItem? selectedRule;
  ScriptModule? selectedModule;
  final compiledCodes = <String>[];

  _DetailRulesExecutor({this.selectedRule, this.selectedModule});

  @override
  Future<RuleState> build() async {
    return RuleState(
      rules: [if (selectedRule != null) selectedRule!],
      scriptModules: [if (selectedModule != null) selectedModule!],
      selectedRuleItem: selectedRule,
      selectedLuaModuleItem: selectedModule,
    );
  }

  @override
  void updateActiveItemChanged(bool changed) {}

  @override
  Future<bool> ensureSmsSyncReady({
    bool requestPermission = false,
    bool showDialog = false,
  }) async {
    return true;
  }

  @override
  (bool success, String hash, String? error) loadLuaUserFunc(
    String funcName,
    String code, {
    String? hash,
    bool isTest = false,
  }) {
    return (true, hash ?? funcName, null);
  }

  @override
  String loadLuaModules(ScriptModule lib, {bool reloadAllUserFn = false}) => '';

  @override
  void removeLuaUserFun(String hash) {}

  @override
  String compileModule(String code) {
    compiledCodes.add(code);
    return 'table:{}';
  }

  /// 模拟远端同步更新选中的规则并刷新状态。
  void pushSelectedRule(RuleItem rule) {
    selectedRule = rule;
    state = AsyncData(
      RuleState(
        rules: [rule],
        scriptModules: [if (selectedModule != null) selectedModule!],
        selectedRuleItem: rule,
        selectedLuaModuleItem: selectedModule,
      ),
    );
  }

  /// 模拟远端同步更新选中的脚本模块并刷新状态。
  void pushSelectedModule(ScriptModule module) {
    selectedModule = module;
    state = AsyncData(
      RuleState(
        rules: [if (selectedRule != null) selectedRule!],
        scriptModules: [module],
        selectedRuleItem: selectedRule,
        selectedLuaModuleItem: module,
      ),
    );
  }
}

Rule _ruleTable({int id = 1, String name = 'rule', int version = 1}) {
  return emptyRule().copyWith(
    id: id,
    name: name,
    platforms: SupportPlatForm.android.name,
    trigger: RuleTrigger.onSms.name,
    type: RuleContentType.regex.name,
    regexMain: '.*',
    version: version,
    order: 1,
    enabled: true,
  );
}

/// 可注入来源更新并广播状态的来源服务替身。
class _MutableSourceNotifier extends ClipboardSourceNotifier {
  List<AppInfo> appInfos;

  _MutableSourceNotifier(this.appInfos);

  @override
  Future<ClipboardSourceState> build() async {
    return ClipboardSourceState(
      appInfos: {for (final app in appInfos) app.appId: app},
      installedApps: const {},
    );
  }

  /// 模拟来源库新增或同步更新来源信息并刷新状态。
  void publish(List<AppInfo> next) {
    appInfos = next;
    state = AsyncData(
      ClipboardSourceState(
        appInfos: {for (final app in next) app.appId: app},
        installedApps: const {},
      ),
    );
  }

  @override
  Future<Uint8List?> ensureAppIcon(String appId) async => null;
}

RuleItem _ruleItem({
  int id = 1,
  String name = 'Old Rule',
  String regex = '.*',
  Set<String> sources = const {},
}) {
  return RuleItem(
    id: id,
    version: 1,
    name: name,
    platforms: {SupportPlatForm.android},
    sources: sources,
    trigger: RuleTrigger.onCopy,
    type: RuleContentType.regex,
    regex: RuleRegexContent(
      mainRegex: regex,
      allowExtractData: false,
      extractRegex: '',
      allowAddTag: false,
      tags: const {},
      preventSync: false,
      isFinal: false,
      mode: .defaultMode,
    ),
    script: RuleScriptContent(language: .lua, content: ''),
    enabled: true,
    order: 1,
  );
}

ScriptModule _module({String displayName = 'Old Lib', String source = 'return {}', int version = 1}) {
  return ScriptModule(
    moduleName: 'utils',
    displayName: displayName,
    language: RuleScriptLanguage.lua,
    source: source,
    version: version,
  );
}

void _setViewSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

bool _hasTextField(WidgetTester tester, String text) {
  return tester.widgetList<CInput>(find.byType(CInput)).any((e) => e.controller?.text == text);
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  test('远端同步更新选中规则/模块时同步刷新选中对象', () async {
    final executor = _DetailRulesExecutor();
    final container = ProviderContainer(
      overrides: [rulesExecutorProvider.overrideWith(() => executor)],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);

    executor.updateSelectedRuleItem(_ruleTable(name: 'old', version: 1).toModel());
    executor.addOrUpdateRule(_ruleTable(name: 'new', version: 2));
    var state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem?.name, 'new');
    expect(state.selectedRuleItem?.version, 2);
    // 选中对象是副本，不与运行列表共享同一可变实例
    expect(identical(state.selectedRuleItem, state.rules.first), isFalse);
    // 更新非选中规则不影响当前选中项
    executor.addOrUpdateRule(_ruleTable(id: 2, name: 'other', version: 3));
    state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem?.id, 1);
    expect(state.selectedRuleItem?.name, 'new');

    final oldModule = _module(version: 1);
    executor.updateSelectedScriptModule(oldModule);
    executor.addOrUpdateRuleLib(_module(displayName: 'New Lib', source: 'return { x = 1 }', version: 2));
    state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedLuaModuleItem?.displayName, 'New Lib');
    expect(state.selectedLuaModuleItem?.source, 'return { x = 1 }');
    expect(identical(state.selectedLuaModuleItem, state.scriptModules.first), isFalse);
  });

  test('远端同步删除选中规则/模块时清空选中', () async {
    final executor = _DetailRulesExecutor();
    final container = ProviderContainer(
      overrides: [rulesExecutorProvider.overrideWith(() => executor)],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);

    executor.addOrUpdateRule(_ruleTable(id: 1, name: 'selected', version: 1));
    executor.updateSelectedRuleItem(_ruleTable(id: 1, name: 'selected', version: 1).toModel());
    // 删除未选中的规则不影响当前选中项
    executor.addOrUpdateRule(_ruleTable(id: 2, name: 'other', version: 1));
    executor.removeRule(2);
    var state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem?.id, 1);

    executor.removeRule(1);
    state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedRuleItem, isNull);

    executor.addOrUpdateRuleLib(_module(version: 1));
    executor.updateSelectedScriptModule(_module(version: 1));
    executor.removeScriptModule(_module().moduleName);
    state = container.read(rulesExecutorProvider).requireValue;
    expect(state.selectedLuaModuleItem, isNull);
  });

  testWidgets('规则详情收到远端更新后刷新表单内容', (tester) async {
    _setViewSize(tester, const Size(1000, 900));
    final executor = _DetailRulesExecutor(selectedRule: _ruleItem(name: 'Old Rule', regex: 'old.*'));
    final container = ProviderContainer(
      overrides: [
        rulesExecutorProvider.overrideWith(() => executor),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);
    await container.read(clipboardSourceProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: const Scaffold(body: RuleDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_hasTextField(tester, 'Old Rule'), isTrue);

    executor.pushSelectedRule(_ruleItem(name: 'New Rule', regex: 'new.*'));
    await tester.pumpAndSettle();

    expect(_hasTextField(tester, 'New Rule'), isTrue);
    expect(_hasTextField(tester, 'Old Rule'), isFalse);
    expect(_hasTextField(tester, 'new.*'), isTrue);
  });

  testWidgets('脚本模块详情收到远端更新后刷新表单并重新编译', (tester) async {
    _setViewSize(tester, const Size(1000, 900));
    final executor = _DetailRulesExecutor(selectedModule: _module());
    final container = ProviderContainer(
      overrides: [
        rulesExecutorProvider.overrideWith(() => executor),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);
    await container.read(clipboardSourceProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: const Scaffold(body: ScriptModuleDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_hasTextField(tester, 'Old Lib'), isTrue);
    executor.compiledCodes.clear();

    executor.pushSelectedModule(
      _module(displayName: 'New Lib', source: 'return { x = 1 }', version: 2),
    );
    await tester.pumpAndSettle();

    expect(_hasTextField(tester, 'New Lib'), isTrue);
    expect(executor.compiledCodes, contains('return { x = 1 }'));
  });

  testWidgets('规则详情来源信息晚到后自动刷新来源名称', (tester) async {
    _setViewSize(tester, const Size(1000, 900));
    final executor = _DetailRulesExecutor(selectedRule: _ruleItem(sources: {'app-1'}));
    final sources = _MutableSourceNotifier([]);
    final container = ProviderContainer(
      overrides: [
        rulesExecutorProvider.overrideWith(() => executor),
        clipboardSourceProvider.overrideWith(() => sources),
      ],
    );
    addTearDown(container.dispose);
    await container.read(rulesExecutorProvider.future);
    await container.read(clipboardSourceProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: const Scaffold(body: RuleDetail()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 来源未缓存时显示 appId 占位
    expect(find.text('app-1'), findsOneWidget);

    sources.publish([
      AppInfo(id: 1, appId: 'app-1', devId: 'self', name: 'Demo App', iconB64: 'aW1n'),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Demo App'), findsOneWidget);
    expect(find.text('app-1'), findsNothing);
  });
}
