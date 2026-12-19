import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/history/widgets/history_list_view.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/src/widgets/masonry_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 超出小屏阈值的固定视口。
const _wideSize = Size(1000, 600);

/// 足够多的历史，使列表内容明显超出视口并能滚动到底部。
List<History> _manyHistories() {
  return [
    for (var id = 1; id <= 20; id++)
      testHistory(id: id, content: 'hello $id'),
  ];
}

/// 挂载直接使用 ClipListView 的最小宿主，返回加载更多触发次数记录。
Future<List<int>> _pumpList(
  WidgetTester tester, {
  bool interactionLocked = false,
}) async {
  setViewSize(tester, _wideSize);
  final loadMoreCalls = <int>[];
  var index = 0;
  final selection = HistoryMultiSelectionController();
  addTearDown(selection.dispose);
  final container = ProviderContainer(
    overrides: [
      deviceProvider.overrideWith(FakeDeviceNotifier.new),
      tagProvider.overrideWith(FakeTagNotifier.new),
      preferenceSettingsProvider.overrideWith((ref) async => const PreferenceSettings()),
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
            list: _manyHistories(),
            selectionController: selection,
            interactionLocked: interactionLocked,
            onLoadMoreData: () async {
              loadMoreCalls.add(index++);
            },
            onRefresh: () async {},
            padding: const EdgeInsets.only(right: 2),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return loadMoreCalls;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('触摸拖动滚动接近底部时触发加载更多', (tester) async {
    final loadMoreCalls = await _pumpList(tester);
    expect(loadMoreCalls, isEmpty);

    for (var i = 0; i < 10 && loadMoreCalls.isEmpty; i++) {
      await tester.drag(find.byType(MasonryGridView), const Offset(0, -400));
      await tester.pump();
    }

    expect(loadMoreCalls, isNotEmpty);
  });

  testWidgets('交互锁定期间滚动不触发加载更多', (tester) async {
    final loadMoreCalls = await _pumpList(
      tester,
      interactionLocked: true,
    );

    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(MasonryGridView), const Offset(0, -400));
      await tester.pump();
    }

    expect(loadMoreCalls, isEmpty);
  });
}
