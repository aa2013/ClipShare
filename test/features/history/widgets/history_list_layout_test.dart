import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/device/device_registry.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/card/history_card.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/constants/ui_constants.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/utils/sorted_list.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/search_notifier_fakes.dart';

/// 设备状态固定为单台本机设备，避免卡片头部触库。
class _FakeDeviceNotifier extends DeviceNotifier {
  @override
  Future<DeviceState> build() async {
    return DeviceState(
      storedDevices: const {},
      discoveryDevices: const {},
      registry: DeviceRegistry(),
      self: const Device(
        guid: 'self',
        devName: 'Self',
        uid: 0,
        type: 'Windows',
        isPaired: true,
      ),
      selfId: 'self',
    );
  }
}

/// 标签状态固定为空，卡片不渲染标签内容。
class _FakeTagNotifier extends TagNotifier {
  @override
  Future<TagState> build() async {
    return const TagState(
      tagsByHisId: <int, Set<String>>{},
      tagNameCount: <String, int>{},
    );
  }
}

/// 来源状态固定为空，避免读取来源库。
class _FakeClipboardSourceNotifier extends ClipboardSourceNotifier {
  @override
  Future<ClipboardSourceState> build() async {
    return const ClipboardSourceState(
      appInfos: <String, AppInfo>{},
      installedApps: <String, AppInfo>{},
    );
  }
}

/// 实时列表固定为给定记录，不启动数据库监听。
class _FakeHistoriesNotifier extends HistoriesNotifier {
  _FakeHistoriesNotifier(this.items);

  final List<History> items;

  @override
  HistoryList build() {
    return SortedList<History>(
      comparator: historyComparator,
      capacity: historyPageSize,
      deduplicate: true,
      keyOf: historyKeyOf,
    )..addAll(items);
  }
}

/// 小屏固定视口，与原型的小屏容器同尺寸。
const _compactSize = Size(384, 679);

/// 超出小屏阈值的固定视口。
const _wideSize = Size(1000, 600);

/// 两条文本历史，id 降序即展示顺序。
List<History> _histories() {
  return [
    for (final id in [1, 2])
      History(
        id: id,
        uid: 0,
        time: '2026-12-06 12:00:00',
        content: 'hello $id',
        type: HistoryContentType.text.value,
        devId: 'dev',
        top: false,
        sync: true,
        size: 5,
      ),
  ];
}

/// 固定测试视口尺寸，用例结束后恢复默认。
void _setViewSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// 以替身渲染整页，预取数据态后再挂载，避免首帧读到加载态。
Future<void> _pumpPage(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(_FakeDeviceNotifier.new),
      tagProvider.overrideWith(_FakeTagNotifier.new),
      clipboardSourceProvider.overrideWith(_FakeClipboardSourceNotifier.new),
      historiesProvider.overrideWith(
        () => _FakeHistoriesNotifier(_histories()),
      ),
      searchProvider.overrideWith(FakeSearchNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  await container.read(deviceProvider.future);
  await container.read(tagProvider.future);
  await container.read(clipboardSourceProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const Scaffold(body: HistoryPage()),
      ),
    ),
  );
  await tester.pump();
}

/// 相邻两张卡片的垂直间距。
double _cardGap(WidgetTester tester) {
  final cards = find.byType(HistoryCard);
  final first = tester.getRect(cards.at(0));
  final second = tester.getRect(cards.at(1));
  return second.top - first.bottom;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  group('历史列表留白', () {
    testWidgets('小屏：卡片与类别 chip 行同宽对齐，卡片间距收紧', (tester) async {
      _setViewSize(tester, _compactSize);
      await _pumpPage(tester);

      final grid = tester.widget<MasonryGridView>(find.byType(MasonryGridView));
      expect(
        grid.padding,
        const EdgeInsets.fromLTRB(16, 8, 16, compactBottomNavInset),
      );

      final firstCard = tester.getRect(find.byType(HistoryCard).first);
      final firstChip = tester.getRect(find.byType(CChip).first);
      expect(firstCard.left, 16);
      expect(firstCard.right, _compactSize.width - 16);
      expect(firstChip.left, firstCard.left);
      expect(_cardGap(tester), 8);
    });

    testWidgets('小屏多选：数量条与卡片左对齐', (tester) async {
      _setViewSize(tester, _compactSize);
      await _pumpPage(tester);

      // 测试宿主下卡片的长按不会进入多选，这里直接触发卡片的长按回调。
      tester.widget<CCard>(find.byType(CCard).first).onLongPress!();
      await tester.pump();

      final countText = find.text(l10n.historySelectedOf(1, _histories().length));
      expect(countText, findsOneWidget);
      expect(tester.getRect(countText).left, 16);
    });

    testWidgets('大屏：卡片保留列间距与原卡片间距', (tester) async {
      _setViewSize(tester, _wideSize);
      final container = ProviderContainer(
        overrides: [
          deviceProvider.overrideWith(_FakeDeviceNotifier.new),
          tagProvider.overrideWith(_FakeTagNotifier.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(deviceProvider.future);
      await container.read(tagProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
            home: Scaffold(
              body: ClipListView(
                list: _histories(),
                selectionController: HistoryMultiSelectionController(),
                onLoadMoreData: () async {},
                onRefresh: () async {},
                padding: const EdgeInsets.only(right: 2),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final firstCard = tester.getRect(find.byType(HistoryCard).first);
      expect(firstCard.left, 2);
      expect(_cardGap(tester), 12);
    });
  });
}
