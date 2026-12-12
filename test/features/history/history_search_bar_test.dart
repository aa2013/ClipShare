import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/search/history_search_bar.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/search_notifier_fakes.dart';

void main() {
  late RecordingSearchNotifier search;

  setUp(() {
    l10n = AppLocalizationsEn();
    search = RecordingSearchNotifier();
  });

  /// 构建搜索行宿主；搜索页状态需在挂载前由调用方打开。
  Widget buildApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
        home: const Scaffold(body: HistorySearchBar()),
      ),
    );
  }

  ProviderContainer buildContainer() {
    final container = ProviderContainer(overrides: [
      searchProvider.overrideWith(() => search),
    ]);
    addTearDown(container.dispose);
    container.read(searchProvider);
    // 保活搜索页状态，避免挂载前的 open 被 autoDispose 丢弃。
    final sub = container.listen(historySearchUiProvider, (_, __) {});
    addTearDown(sub.close);
    return container;
  }

  /// 输入框当前文本。
  String fieldText(WidgetTester tester) {
    return tester.widget<EditableText>(find.byType(EditableText)).controller.text;
  }

  testWidgets('回填生效关键词，点击搜索提交草稿并关闭', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'clip', tags: {'work'}));
    final ui = container.read(historySearchUiProvider.notifier);
    ui.open();

    await tester.pumpWidget(buildApp(container));
    expect(fieldText(tester), 'clip');

    await tester.enterText(find.byType(EditableText), 'clip2');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();

    final applied = search.applied;
    expect(applied, isNotNull);
    expect(applied!.content, 'clip2');
    expect(applied.tags, {'work'});
    expect(container.read(historySearchUiProvider).open, isFalse);
  });

  testWidgets('返回关闭搜索页并丢弃草稿', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'keep'));
    final ui = container.read(historySearchUiProvider.notifier);
    ui.open();

    await tester.pumpWidget(buildApp(container));
    await tester.enterText(find.byType(EditableText), 'draft');
    await tester.pump();
    // 返回语义不依赖平台使用的箭头图标。
    await tester.tap(find.byType(AppBarBackButton));
    await tester.pumpAndSettle();

    expect(container.read(historySearchUiProvider).open, isFalse);
    expect(search.applied, isNull);
    expect(container.read(searchProvider).filter.content, 'keep');
  });

  testWidgets('重置清空输入框，清除按钮同步清空关键词草稿', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'seed'));
    final ui = container.read(historySearchUiProvider.notifier);
    ui.open();

    await tester.pumpWidget(buildApp(container));
    expect(fieldText(tester), 'seed');

    await tester.enterText(find.byType(EditableText), 'abc');
    await tester.pump();
    expect(container.read(historySearchUiProvider).keyword, 'abc');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(container.read(historySearchUiProvider).keyword, isEmpty);

    await tester.enterText(find.byType(EditableText), 'again');
    await tester.pump();
    ui.reset();
    await tester.pump();
    expect(fieldText(tester), isEmpty);
    expect(container.read(historySearchUiProvider).keyword, isEmpty);
  });
}
