import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/models/history_script_run_state.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 构造测试用脚本条目。
ScriptItem _script({
  required int id,
  required String name,
  required Set<HistoryContentType> types,
  bool enabled = true,
}) {
  return ScriptItem(
    id: id,
    name: name,
    description: '',
    supportedTypes: types,
    scriptContent: 'return { content = params.content }',
    enabled: enabled,
    order: id,
    version: 1,
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  /// 解析需要在菜单构建中使用主题与间距扩展的上下文。
  Future<BuildContext> pumpContext(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return captured;
  }

  testWidgets('脚本子菜单只列出启用且匹配历史类型的脚本', (tester) async {
    final context = await pumpContext(tester);
    const history = History(
      id: 1,
      uid: 1,
      time: '2026-01-01 00:00:00',
      content: 'hello',
      type: 'Text',
      devId: 'self',
      top: false,
      sync: true,
      size: 5,
    );
    final trim = _script(
      id: 1,
      name: 'trim',
      types: {HistoryContentType.text},
    );
    final disabled = _script(
      id: 2,
      name: 'disabled',
      types: {HistoryContentType.text},
      enabled: false,
    );
    final imageOnly = _script(
      id: 3,
      name: 'image',
      types: {HistoryContentType.image},
    );

    final entries = buildHistoryMenuEntries(
      context,
      history,
      (_) {},
      scripts: [trim, disabled, imageOnly],
      onScriptSelected: (_) {},
      onManageScripts: () {},
    );

    final scriptEntry = entries.firstWhere((e) => e.label == l10n.customScripts);
    expect(scriptEntry.children, isNotNull);
    final children = scriptEntry.children!;
    expect(children.where((e) => e.label == 'trim'), hasLength(1));
    expect(children.where((e) => e.label == 'disabled'), isEmpty);
    expect(children.where((e) => e.label == 'image'), isEmpty);
    expect(
      children.where((e) => e.label == l10n.manageScripts).single.enabled,
      isTrue,
    );
  });

  testWidgets('脚本执行中脚本子菜单全部禁用并展示进度提示', (tester) async {
    final context = await pumpContext(tester);
    const history = History(
      id: 1,
      uid: 1,
      time: '2026-01-01 00:00:00',
      content: 'hello',
      type: 'Text',
      devId: 'self',
      top: false,
      sync: true,
      size: 5,
    );
    final trim = _script(
      id: 1,
      name: 'trim',
      types: {HistoryContentType.text},
    );

    final entries = buildHistoryMenuEntries(
      context,
      history,
      (_) {},
      scripts: [trim],
      runningScript: HistoryScriptRunInfo(scriptId: trim.id, scriptName: trim.name),
      hasTemporaryOverride: true,
      onScriptSelected: (_) {},
      onManageScripts: () {},
      onRevertTemporary: () {},
    );

    final scriptEntry = entries.firstWhere((e) => e.label == l10n.customScripts);
    final children = scriptEntry.children!;
    final status = children.singleWhere(
      (e) => e.label == l10n.scriptRunningIndicator(trim.name),
    );
    expect(status.enabled, isFalse);
    expect(children.where((e) => e.label == 'trim').single.enabled, isFalse);
    expect(
      children.where((e) => e.label == l10n.scriptRevertTemporary).single.enabled,
      isFalse,
    );
    expect(
      children.where((e) => e.label == l10n.manageScripts).single.enabled,
      isFalse,
    );
  });

  testWidgets('无可用脚本时展示空状态且还原项可用', (tester) async {
    final context = await pumpContext(tester);
    const history = History(
      id: 1,
      uid: 1,
      time: '2026-01-01 00:00:00',
      content: 'hello',
      type: 'Text',
      devId: 'self',
      top: false,
      sync: true,
      size: 5,
    );

    final entries = buildHistoryMenuEntries(
      context,
      history,
      (_) {},
      hasTemporaryOverride: true,
      onScriptSelected: (_) {},
      onRevertTemporary: () {},
    );

    final scriptEntry = entries.firstWhere((e) => e.label == l10n.customScripts);
    final children = scriptEntry.children!;
    expect(children.where((e) => e.label == l10n.scriptNoAvailable).single.enabled, isFalse);
    expect(
      children.where((e) => e.label == l10n.scriptRevertTemporary).single.enabled,
      isTrue,
    );
    // 未提供管理回调时不展示管理入口。
    expect(children.where((e) => e.label == l10n.manageScripts), isEmpty);
  });
}
