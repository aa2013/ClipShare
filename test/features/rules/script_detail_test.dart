import 'package:clipshare/core/services/script/models/scripts_state.dart';
import 'package:clipshare/core/services/script/script_provider.dart';
import 'package:clipshare/features/rules/pages/script_detail.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 记录保存入参并在状态中同步保存结果的假脚本服务。
class _ScriptDetailNotifier extends ScriptsNotifier {
  _ScriptDetailNotifier(this.script);

  ScriptItem script;
  ScriptItem? savedOrigin;
  ScriptItem? savedValue;
  final activeChanges = <bool>[];

  @override
  Future<ScriptsState> build() async {
    return ScriptsState(
      scripts: [script.copy()],
      selectedScript: script.copy(),
    );
  }

  @override
  String? compileScript(String code) => null;

  @override
  void updateActiveItemChanged(bool changed) {
    activeChanges.add(changed);
    final current = state.value;
    if (current == null) {
      return;
    }
    state = AsyncData(
      ScriptsState(
        scripts: current.scripts,
        selectedScript: current.selectedScript,
        activeItemChanged: changed,
      ),
    );
  }

  @override
  Future<bool> saveScript(ScriptItem origin, ScriptItem newValue) async {
    savedOrigin = origin.copy();
    final saved = newValue.copy()
      ..version = 123
      ..isNewData = false;
    savedValue = saved.copy();
    script = saved;
    state = AsyncData(
      ScriptsState(
        scripts: [saved.copy()],
        selectedScript: saved.copy(),
      ),
    );
    return true;
  }
}

/// 固定测试视口尺寸，用例结束后恢复默认。
void _setViewSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('脚本详情支持编辑保存与不可用类型禁用', (tester) async {
    _setViewSize(tester, const Size(1000, 1100));
    final script = ScriptItem(
      id: 7,
      name: 'trim',
      description: '',
      supportedTypes: {HistoryContentType.text},
      scriptContent: 'return { content = params.content }',
      enabled: false,
      order: 1,
      version: 1,
    );
    final fake = _ScriptDetailNotifier(script);
    final container = ProviderContainer(
      overrides: [scriptsProvider.overrideWith(() => fake)],
    );
    addTearDown(container.dispose);
    await container.read(scriptsProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: const Scaffold(body: ScriptDetail()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final nameInput = find.byType(CInput).at(0);
    expect(tester.widget<CInput>(nameInput).controller!.text, 'trim');

    /// 取指定历史类型对应的 chip。
    CChip chipOf(HistoryContentType type) {
      return tester.widget<CChip>(
        find.ancestor(
          of: find.text(type.label),
          matching: find.byType(CChip),
        ),
      );
    }

    // 图片与文件类型仅展示，不响应点击。
    expect(chipOf(HistoryContentType.image).onTap, isNull);
    expect(chipOf(HistoryContentType.file).onTap, isNull);
    expect(chipOf(HistoryContentType.text).onTap, isNotNull);

    final saveFinder = find.byWidgetPredicate(
      (widget) => widget is CIconButton && widget.tooltip == l10n.save,
    );
    expect(tester.widget<CIconButton>(saveFinder).onPressed, isNull);

    await tester.enterText(
      find.descendant(of: nameInput, matching: find.byType(EditableText)),
      'trim2',
    );
    await tester.pump();
    await tester.pump();
    expect(tester.widget<CIconButton>(saveFinder).onPressed, isNotNull);

    await tester.tap(find.text(HistoryContentType.sms.label));
    await tester.pump();
    await tester.ensureVisible(saveFinder);
    await tester.tap(saveFinder);
    await tester.pump();
    await tester.pump();

    expect(fake.savedOrigin?.id, 7);
    expect(fake.savedValue?.name, 'trim2');
    expect(fake.savedValue?.supportedTypes, {
      HistoryContentType.text,
      HistoryContentType.sms,
    });

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
  });
}
