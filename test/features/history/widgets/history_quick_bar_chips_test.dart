import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_config_provider.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_item_config.dart';
import 'package:clipshare/core/settings/quick_bar/quick_bar_tone.dart';
import 'package:clipshare/features/history/pages/history_page.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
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

/// 小屏固定视口，与原型的小屏容器同尺寸。
const _compactSize = Size(384, 679);

/// 自定义快捷栏：标签在前、文本类型在后，用于验证条目与顺序来自配置。
const _customConfig = QuickBarConfig(
  version: 20261212120000,
  items: [
    QuickBarItemConfig.forTag('work', tone: QuickBarTone.danger),
    QuickBarItemConfig.forType(HistoryContentType.text),
  ],
);

/// 以替身渲染小屏历史整页，返回可记录生效条件的搜索状态源。
Future<RecordingSearchNotifier> _pumpPage(WidgetTester tester) async {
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
  return container.read(searchProvider(null).notifier) as RecordingSearchNotifier;
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('小屏类别快捷区按快捷栏配置渲染条目与顺序', (tester) async {
    setViewSize(tester, _compactSize);
    await _pumpPage(tester);

    final row = tester.widget<CChipRow>(find.byType(CChipRow));
    expect(
      row.items.map((item) => item.key).toList(),
      ['all', 'tag:work', 'type:${HistoryContentType.text.value}'],
    );
    // 未设置类型与标签条件时「全部」为默认高亮项。
    expect(row.selectedKey, 'all');
    expect(find.text(l10n.allHistoryContentType), findsOneWidget);
    expect(find.text('#work'), findsOneWidget);
    expect(find.text(HistoryContentType.text.label), findsOneWidget);
  });

  testWidgets('点选标签快捷项只保留标签条件并清空内容类型', (tester) async {
    setViewSize(tester, _compactSize);
    final search = await _pumpPage(tester);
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

  testWidgets('快捷项高亮跟随当前标签条件', (tester) async {
    setViewSize(tester, _compactSize);
    final search = await _pumpPage(tester);
    search.seed(SearchFilter(tags: {'work'}));
    await tester.pump();

    final workChip = tester.widget<CChip>(find.widgetWithText(CChip, '#work'));
    expect(workChip.selected, isTrue);
    final allChip = tester.widget<CChip>(
      find.widgetWithText(CChip, l10n.allHistoryContentType),
    );
    expect(allChip.selected, isFalse);
  });
}
