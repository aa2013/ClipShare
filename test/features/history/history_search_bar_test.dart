import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/search/history_search_bar.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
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

  /// 构建搜索行宿主；草稿由搜索行挂载时按已生效条件创建。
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
      searchProvider(null).overrideWith(() => search),
    ]);
    addTearDown(container.dispose);
    // 触发假 Notifier 的 build，便于用例先预置生效条件再挂载搜索行。
    container.read(searchProvider(null));
    return container;
  }

  /// 输入框当前文本。
  String fieldText(WidgetTester tester) {
    return tester.widget<EditableText>(find.byType(EditableText)).controller.text;
  }

  testWidgets('回填生效关键词，点击搜索提交草稿', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'clip', tags: {'work'}));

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
  });

  testWidgets('返回不提交草稿', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'keep'));

    await tester.pumpWidget(buildApp(container));
    await tester.enterText(find.byType(EditableText), 'draft');
    await tester.pump();
    // 返回语义不依赖平台使用的箭头图标。
    await tester.tap(find.byType(AppBarBackButton));
    await tester.pumpAndSettle();

    expect(search.applied, isNull);
    expect(container.read(searchProvider(null)).filter.content, 'keep');
  });

  testWidgets('重置清空输入框，清除按钮同步清空关键词草稿', (tester) async {
    final container = buildContainer();
    search.seed(SearchFilter(content: 'seed'));

    await tester.pumpWidget(buildApp(container));
    expect(fieldText(tester), 'seed');

    await tester.enterText(find.byType(EditableText), 'abc');
    await tester.pump();
    expect(container.read(historySearchUiProvider(null)).keyword, 'abc');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(container.read(historySearchUiProvider(null)).keyword, isEmpty);

    await tester.enterText(find.byType(EditableText), 'again');
    await tester.pump();
    final ui = container.read(historySearchUiProvider(null).notifier);
    ui.reset();
    await tester.pump();
    expect(fieldText(tester), isEmpty);
    expect(container.read(historySearchUiProvider(null)).keyword, isEmpty);
  });
}
