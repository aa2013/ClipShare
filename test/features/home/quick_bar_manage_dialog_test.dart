import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/home/widgets/sidebar/quick_bar_manage_dialog.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 固定标签候选，避免测试触库。
class _FakeTagNotifier extends TagNotifier {
  @override
  Future<TagState> build() async {
    return const TagState(
      tagsByHisId: {1: {'work'}},
      tagNameCount: {'work': 1},
    );
  }
}

void main() {
  Future<List<List<QuickBarItemConfig>>> pumpDialog(
    WidgetTester tester, {
    required List<QuickBarItemConfig> items,
  }) async {
    final saved = <List<QuickBarItemConfig>>[];
    final container = ProviderContainer(
      overrides: [tagProvider.overrideWith(() => _FakeTagNotifier())],
    );
    addTearDown(container.dispose);
    // 预取标签数据，使添加子弹窗的标签候选可用。
    await container.read(tagProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          home: Scaffold(
            body: QuickBarManageDialog(
              initialItems: items,
              onSave: (next) async => saved.add(next),
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return saved;
  }

  testWidgets('管理列表排除「全部」，移除后确定写回', (tester) async {
    final saved = await pumpDialog(tester, items: [
      const QuickBarItemConfig.all(),
      const QuickBarItemConfig.forType(HistoryContentType.text),
      const QuickBarItemConfig.forType(HistoryContentType.image),
    ]);

    expect(find.text(l10n.allHistoryContentType), findsNothing);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Image'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.confirm));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(
      saved.single.map((item) => item.key).toList(),
      ['type:${HistoryContentType.image.value}'],
    );
  });

  testWidgets('添加子弹窗可追加标签条目', (tester) async {
    final saved = await pumpDialog(tester, items: [
      const QuickBarItemConfig.all(),
      const QuickBarItemConfig.forType(HistoryContentType.text),
    ]);

    await tester.tap(find.text(l10n.sidebarQuickAccessAdd));
    await tester.pumpAndSettle();
    expect(find.text(l10n.sidebarQuickAccessAddTitle), findsOneWidget);
    // 两个分组头各自带图标，与缩进选项行区分。
    expect(find.byIcon(Icons.category), findsOneWidget);
    expect(find.byIcon(Icons.tag), findsOneWidget);

    // 选项行较高时标签行落在列表可视区之外，先滚入可视区再点击。
    await tester.ensureVisible(find.text('#work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#work'));
    await tester.pumpAndSettle();
    final picker = find.byType(CPickerDialog);
    await tester.tap(
      find.descendant(of: picker, matching: find.text(l10n.sidebarQuickAccessAdd)),
    );
    await tester.pumpAndSettle();
    expect(find.text('#work'), findsOneWidget);

    await tester.tap(find.text(l10n.confirm));
    await tester.pumpAndSettle();
    expect(
      saved.single.map((item) => item.key).toList(),
      ['type:${HistoryContentType.text.value}', 'tag:work'],
    );
  });

  testWidgets('拖拽代理使用透明 Material，不垫出白底', (tester) async {
    await pumpDialog(tester, items: [
      const QuickBarItemConfig.all(),
      const QuickBarItemConfig.forType(HistoryContentType.text),
      const QuickBarItemConfig.forType(HistoryContentType.image),
    ]);

    final handle = find.byIcon(Icons.drag_indicator).first;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();

    // 拖动中的条目被提升到 Overlay，列表内原位置只剩占位。
    final proxyLabel = find.text('Text');
    expect(proxyLabel, findsOneWidget);
    final proxyMaterial = tester.widget<Material>(
      find.ancestor(of: proxyLabel, matching: find.byType(Material)).first,
    );
    expect(proxyMaterial.type, MaterialType.transparency);
    expect(proxyMaterial.elevation, 0);

    await gesture.up();
    await tester.pumpAndSettle();
  });
}
