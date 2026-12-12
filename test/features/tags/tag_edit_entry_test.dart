import 'package:clipshare/core/database/views/v_history_tag_hold.dart';
import 'package:clipshare/features/tags/providers/tag_edit_controller.dart';
import 'package:clipshare/features/tags/tag_edit_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定标签状态并记录保存结果的控制器替身，避免测试触库。
class _FakeTagEditController extends TagEditController {
  _FakeTagEditController(this._initialState, this._savedSelections);

  final TagEditState _initialState;
  final List<Set<String>> _savedSelections;

  @override
  Future<TagEditState> build(int hisId) async => _initialState;

  @override
  Future<bool> saveSelection(Set<String> selected) async {
    _savedSelections.add(selected);
    return true;
  }
}

/// 挂载带标签弹窗入口的宿主页面。
Future<void> _pumpHost(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, child) {
              return TextButton(
                onPressed: () => showTagEdit(context, ref, 1),
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('标签弹窗复用通用选择器并保留全宽创建按钮', (tester) async {
    final savedSelections = <Set<String>>[];
    final initialState = TagEditState(
      tags: [
        VHistoryTagHold(1, '工作', true),
        VHistoryTagHold(1, '生活', false),
      ],
      selected: const {'工作'},
      originalSelected: const {'工作'},
    );
    final container = ProviderContainer(
      overrides: [
        tagEditControllerProvider.overrideWith2(
          (_) => _FakeTagEditController(initialState, savedSelections),
        ),
      ],
    );
    addTearDown(container.dispose);
    await _pumpHost(tester, container);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(CPickerDialog), findsOneWidget);
    expect(find.text(l10n.addTag), findsOneWidget);
    expect(find.text('#工作'), findsOneWidget);
    expect(find.text('#生活'), findsOneWidget);

    // 搜索不存在的标签后展示当前全宽创建按钮，点击即选入。
    // Searching a missing tag shows the existing full-width create button.
    final createLabel = l10n.tagEditPageCrateTagItem('新标签');
    await tester.enterText(find.byType(CTextField), '新标签');
    await tester.pump();
    expect(find.text(createLabel), findsOneWidget);

    await tester.tap(find.text(createLabel));
    await tester.pump();
    expect(find.text('#新标签'), findsOneWidget);

    await tester.tap(find.text(l10n.confirm));
    await tester.pumpAndSettle();

    expect(savedSelections, hasLength(1));
    expect(savedSelections.single, {'工作', '新标签'});
    expect(find.byType(CPickerDialog), findsNothing);
  });

  testWidgets('小屏视口下标签管理同样以弹窗打开', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final initialState = TagEditState(
      tags: [VHistoryTagHold(1, '工作', true)],
      selected: const {'工作'},
      originalSelected: const {'工作'},
    );
    final container = ProviderContainer(
      overrides: [
        tagEditControllerProvider.overrideWith2(
          (_) => _FakeTagEditController(initialState, []),
        ),
      ],
    );
    addTearDown(container.dispose);
    await _pumpHost(tester, container);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(CPickerDialog), findsOneWidget);
    expect(find.text(l10n.addTag), findsOneWidget);
    expect(find.text('#工作'), findsOneWidget);

    // 用例结束前关闭弹窗，避免残留控制器影响后续用例。
    await tester.tap(find.text(l10n.dialogCancelText));
    await tester.pumpAndSettle();
    expect(find.byType(CPickerDialog), findsNothing);
  });
}
