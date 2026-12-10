import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/search_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/search_notifier_fakes.dart';

void main() {
  late ProviderContainer container;
  late RecordingSearchNotifier search;
  late ProviderSubscription<HistorySearchUiState> searchUiSub;

  setUp(() {
    search = RecordingSearchNotifier();
    container = ProviderContainer(overrides: [
      searchProvider.overrideWith(() => search),
    ]);
    addTearDown(container.dispose);
    // 触发假 Notifier 的 build，并让搜索页状态源在测试期间保活。
    container.read(searchProvider);
    searchUiSub = container.listen(historySearchUiProvider, (_, __) {});
    addTearDown(searchUiSub.close);
  });

  /// 当前搜索页状态。
  HistorySearchUiState ui() => container.read(historySearchUiProvider);

  test('打开搜索页把生效条件回填为草稿', () {
    search.seed(
      SearchFilter(content: 'clip', tags: {'work'}, type: .image),
    );

    container.read(historySearchUiProvider.notifier).open();

    expect(ui().open, isTrue);
    // 关键词单独回填，条件草稿不含关键词。
    expect(ui().keyword, 'clip');
    expect(ui().filter.content, isEmpty);
    expect(ui().filter.tags, {'work'});
    expect(ui().filter.type, HistoryContentType.image);
  });

  test('编辑关键词与条件只改草稿，不触发搜索', () {
    search.seed(SearchFilter(tags: {'work'}));
    final notifier = container.read(historySearchUiProvider.notifier);
    notifier.open();

    notifier.setKeyword('abc');
    notifier.setFilter(ui().filter.copyWith(devIds: {'device-a'}));

    expect(ui().keyword, 'abc');
    expect(ui().filter.devIds, {'device-a'});
    expect(search.applied, isNull);
  });

  test('提交把关键词与条件一并生效并关闭搜索页', () {
    search.seed(SearchFilter(tags: {'work'}));
    final notifier = container.read(historySearchUiProvider.notifier);
    notifier.open();

    notifier.setKeyword('abc');
    notifier.setFilter(ui().filter.copyWith(devIds: {'device-a'}));
    notifier.submit();

    final applied = search.applied;
    expect(applied, isNotNull);
    expect(applied!.content, 'abc');
    expect(applied.tags, {'work'});
    expect(applied.devIds, {'device-a'});
    expect(ui().open, isFalse);
  });

  test('重置清空关键词与五维条件，保留内容类型', () {
    search.seed(
      SearchFilter(
        content: 'clip',
        startDate: '2026-01-01',
        tags: {'work'},
        appIds: {'app-a'},
        onlySynced: true,
        type: .image,
      ),
    );
    final notifier = container.read(historySearchUiProvider.notifier);
    notifier.open();

    notifier.reset();

    expect(ui().open, isTrue);
    expect(ui().keyword, isEmpty);
    expect(ui().filter.content, isEmpty);
    expect(ui().filter.startDate, isEmpty);
    expect(ui().filter.tags, isEmpty);
    expect(ui().filter.appIds, isEmpty);
    expect(ui().filter.onlySynced, isFalse);
    expect(ui().filter.type, HistoryContentType.image);
    expect(search.applied, isNull);
  });

  test('关闭丢弃草稿且不影响已生效条件', () {
    search.seed(SearchFilter(content: 'keep'));
    final notifier = container.read(historySearchUiProvider.notifier);
    notifier.open();
    notifier.setKeyword('draft');

    notifier.close();

    expect(ui().open, isFalse);
    expect(search.applied, isNull);
    expect(container.read(searchProvider).filter.content, 'keep');
  });

  test('未打开时编辑与提交均不生效', () {
    final notifier = container.read(historySearchUiProvider.notifier);

    notifier.setKeyword('abc');
    notifier.setFilter(SearchFilter(tags: {'work'}));
    notifier.submit();

    expect(ui().open, isFalse);
    expect(ui().keyword, isEmpty);
    expect(ui().filter.tags, isEmpty);
    expect(search.applied, isNull);
  });
}
