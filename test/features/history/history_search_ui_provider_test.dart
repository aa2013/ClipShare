import 'package:clipshare/features/history/providers/history_search_ui_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/search_notifier_fakes.dart';

void main() {
  late ProviderContainer container;
  late RecordingSearchNotifier search;

  setUp(() {
    search = RecordingSearchNotifier();
    container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(() => search),
    ]);
    addTearDown(container.dispose);
    // 触发假 Notifier 的 build。
    container.read(searchProvider(null));
  });

  /// 按当前生效条件创建草稿并保活，返回草稿状态源。
  HistorySearchUi createDraft() {
    final sub = container.listen(historySearchUiProvider(null), (_, __) {});
    addTearDown(sub.close);
    return container.read(historySearchUiProvider(null).notifier);
  }

  /// 当前草稿。
  HistorySearchUiState ui() => container.read(historySearchUiProvider(null));

  test('创建草稿时把生效条件回填为草稿', () {
    search.seed(
      SearchFilter(content: 'clip', tags: {'work'}, type: .image),
    );

    createDraft();

    // 关键词单独回填，条件草稿不含关键词。
    expect(ui().keyword, 'clip');
    expect(ui().filter.content, isEmpty);
    expect(ui().filter.tags, {'work'});
    expect(ui().filter.type, HistoryContentType.image);
  });

  test('编辑关键词与条件只改草稿，不触发搜索', () {
    search.seed(SearchFilter(tags: {'work'}));
    final notifier = createDraft();

    notifier.setKeyword('abc');
    notifier.setFilter(ui().filter.copyWith(devIds: {'device-a'}));

    expect(ui().keyword, 'abc');
    expect(ui().filter.devIds, {'device-a'});
    expect(search.applied, isNull);
  });

  test('提交把关键词与条件一并生效', () {
    search.seed(SearchFilter(tags: {'work'}));
    final notifier = createDraft();

    notifier.setKeyword('abc');
    notifier.setFilter(ui().filter.copyWith(devIds: {'device-a'}));
    notifier.submit();

    final applied = search.applied;
    expect(applied, isNotNull);
    expect(applied!.content, 'abc');
    expect(applied.tags, {'work'});
    expect(applied.devIds, {'device-a'});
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
    final notifier = createDraft();

    notifier.reset();

    expect(ui().keyword, isEmpty);
    expect(ui().filter.content, isEmpty);
    expect(ui().filter.startDate, isEmpty);
    expect(ui().filter.tags, isEmpty);
    expect(ui().filter.appIds, isEmpty);
    expect(ui().filter.onlySynced, isFalse);
    expect(ui().filter.type, HistoryContentType.image);
    expect(search.applied, isNull);
  });
}
