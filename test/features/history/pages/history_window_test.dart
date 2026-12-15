import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/features/history/pages/history_window.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/filter/history_filter.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';
import '../../../helpers/search_notifier_fakes.dart';

/// 弹窗默认内容尺寸。
const _windowSize = Size(370, 630);

/// 自定义快捷栏：标签在前、文本类型在后，用于验证条目与顺序来自配置。
const _customConfig = QuickBarConfig(
  version: 1,
  items: [
    QuickBarItemConfig.forTag('work'),
    QuickBarItemConfig.forType(HistoryContentType.text),
  ],
);

Finder _findTooltip(String message) {
  return find.byWidgetPredicate(
    (widget) => widget is CTooltip && widget.message == message,
  );
}

/// 以替身渲染弹窗内容，返回可记录生效条件的搜索状态源。
Future<RecordingSearchNotifier> _pumpWindow(
  WidgetTester tester, {
  HistoryMultiSelectionController? selectionController,
  ScrollController? scrollController,
}) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
      historiesProvider.overrideWith(() => FakeHistoriesNotifier(const [])),
      searchProvider(null).overrideWith(RecordingSearchNotifier.new),
      quickBarConfigProvider.overrideWith((ref) async => _customConfig),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  final selection = selectionController ?? HistoryMultiSelectionController();
  addTearDown(selection.dispose);
  final scroll = scrollController ?? ScrollController();
  addTearDown(scroll.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: Scaffold(
          body: HistoryWindow(
            selectionController: selection,
            scrollController: scroll,
            onResetLocator: () {},
            child: HistoryPopupSearchContent(
              listView: const SizedBox.expand(key: Key('history-window-list')),
              selectionController: selection,
              onToggleSelection: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return container.read(searchProvider(null).notifier) as RecordingSearchNotifier;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('弹窗内容：工具行只保留搜索/筛选/多选，快捷栏内联在内容流中', (tester) async {
    setViewSize(tester, _windowSize);
    await _pumpWindow(tester);

    expect(find.byType(HistoryFilter), findsOneWidget);
    // 弹窗不展示导出与列布局切换，多选按钮保留。
    expect(_findTooltip(l10n.export2Excel), findsNothing);
    expect(_findTooltip(l10n.historySwitchToGrid), findsNothing);
    expect(_findTooltip(l10n.historySwitchToList), findsNothing);
    expect(_findTooltip(l10n.multiSelect), findsOneWidget);
    expect(find.byKey(const Key('history-window-list')), findsOneWidget);

    // 类别快捷栏为内联 CChipRow，条目与顺序来自快捷栏配置。
    final row = tester.widget<CChipRow>(find.byType(CChipRow));
    expect(
      row.items.map((item) => item.key).toList(),
      ['all', 'tag:work', 'type:${HistoryContentType.text.value}'],
    );
  });

  testWidgets('点选快捷项只保留标签条件并清空内容类型', (tester) async {
    setViewSize(tester, _windowSize);
    final search = await _pumpWindow(tester);
    // 预置类型条件，验证快捷项切换会清空另一维度。
    search.seed(SearchFilter(type: .text));
    await tester.pump();

    await tester.tap(find.text('#work'));
    await tester.pump();

    final applied = search.applied;
    expect(applied, isNotNull);
    expect(applied!.tags, {'work'});
    expect(applied.type, HistoryContentType.all);
  });

  testWidgets('多选数量条跟随多选状态展示', (tester) async {
    setViewSize(tester, _windowSize);
    final selection = HistoryMultiSelectionController();
    await _pumpWindow(tester, selectionController: selection);

    expect(find.text(l10n.historySelectedOf(0, 0)), findsNothing);

    selection.enable();
    await tester.pump();

    expect(find.text(l10n.historySelectedOf(0, 0)), findsOneWidget);
  });
}
