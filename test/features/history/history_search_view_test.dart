import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/search/history_search_view.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 带标签候选项与内容类型的固定搜索态，供搜索页筛选表单渲染。
class _TaggedSearchNotifier extends SearchNotifier {
  @override
  SearchState build() => SearchState(
    filter: SearchFilter(type: .image),
    tags: const ['work'],
  );
}

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  ProviderContainer buildContainer() {
    final container = ProviderContainer(overrides: [
      searchProvider.overrideWith(_TaggedSearchNotifier.new),
    ]);
    addTearDown(container.dispose);
    container.read(searchProvider);
    // 保活搜索页状态，避免挂载前的 open 被 autoDispose 丢弃。
    final sub = container.listen(historySearchUiProvider, (_, __) {});
    addTearDown(sub.close);
    container.read(historySearchUiProvider.notifier).open();
    return container;
  }

  Widget buildApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const Scaffold(
          body: SizedBox(
            width: 384,
            height: 679,
            child: HistorySearchView(),
          ),
        ),
      ),
    );
  }

  testWidgets('搜索页展示重置/导出与五维条件', (tester) async {
    final container = buildContainer();
    await tester.pumpWidget(buildApp(container));

    expect(find.text(l10n.reset), findsOneWidget);
    expect(find.text(l10n.output), findsOneWidget);
    for (final label in [
      l10n.dateRange,
      l10n.syncStatus,
      l10n.device,
      l10n.tags,
      l10n.source,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('#work'), findsOneWidget);
  });

  testWidgets('点选标签只写条件草稿，重置清空并保留内容类型', (tester) async {
    final container = buildContainer();
    await tester.pumpWidget(buildApp(container));

    await tester.tap(find.text('#work'));
    await tester.pump();
    final afterToggle = container.read(historySearchUiProvider);
    expect(afterToggle.filter.tags, {'work'});
    expect(afterToggle.keyword, isEmpty);
    // 未提交不改变已生效条件。
    expect(container.read(searchProvider).filter.tags, isEmpty);

    await tester.tap(find.text(l10n.reset));
    await tester.pump();
    final afterReset = container.read(historySearchUiProvider);
    expect(afterReset.filter.tags, isEmpty);
    expect(afterReset.filter.type, HistoryContentType.image);
    expect(container.read(searchProvider).filter.type, HistoryContentType.image);
  });
}
