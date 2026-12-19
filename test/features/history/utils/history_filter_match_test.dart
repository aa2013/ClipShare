import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/utils/history_filter_match.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:flutter_test/flutter_test.dart';

/// 构造匹配判定用的历史记录，可按需覆盖各筛选字段。
History _history({
  String content = 'hello world',
  HistoryContentType type = .text,
  String time = '2026-12-06 12:00:00',
  String devId = 'dev',
  String? source,
  bool sync = false,
}) {
  return History(
    id: 1,
    uid: 0,
    time: time,
    content: content,
    type: type.value,
    devId: devId,
    source: source,
    top: false,
    sync: sync,
    size: content.length,
  );
}

void main() {
  test('空条件匹配任意记录', () {
    expect(historyMatchesFilter(_history(), SearchFilter()), isTrue);
  });

  test('内容按 ASCII 大小写不敏感包含匹配', () {
    final history = _history(content: 'Hello World');
    expect(historyMatchesFilter(history, SearchFilter(content: 'HELLO')), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(content: 'world')), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(content: 'missing')), isFalse);

    // SQLite LIKE 默认不对非 ASCII 字母做大小写折叠。
    final unicode = _history(content: 'Äpfel');
    expect(historyMatchesFilter(unicode, SearchFilter(content: 'äpfel')), isFalse);
  });

  test('内容类型条件只在非 all 时生效', () {
    final history = _history(type: .image);
    expect(historyMatchesFilter(history, SearchFilter(type: .all)), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(type: .image)), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(type: .text)), isFalse);
  });

  test('起止日期条件同时存在时按闭区间过滤', () {
    final history = _history(time: '2026-12-06 12:00:00');
    final hit = SearchFilter(startDate: '2026-12-06', endDate: '2026-12-06');
    final miss = SearchFilter(startDate: '2026-12-07', endDate: '2026-12-08');
    expect(historyMatchesFilter(history, hit), isTrue);
    expect(historyMatchesFilter(history, miss), isFalse);
    // 只填一端时与数据库查询一致，不应用日期过滤。
    expect(historyMatchesFilter(history, SearchFilter(startDate: '2026-12-07')), isTrue);
  });

  test('设备 id 与来源 id 条件按集合包含判定', () {
    final history = _history(devId: 'dev-1', source: 'app-1');
    expect(historyMatchesFilter(history, SearchFilter(devIds: {'dev-1'})), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(devIds: {'dev-2'})), isFalse);
    expect(historyMatchesFilter(history, SearchFilter(appIds: {'app-1'})), isTrue);
    expect(historyMatchesFilter(history, SearchFilter(appIds: {'app-2'})), isFalse);
    // 来源为空的记录不匹配任何来源条件。
    expect(
      historyMatchesFilter(_history(source: null), SearchFilter(appIds: {'app-1'})),
      isFalse,
    );
  });

  test('标签条件要求记录标签集合与筛选标签有交集', () {
    final history = _history();
    final filter = SearchFilter(tags: {'工作', '生活'});
    expect(historyMatchesFilter(history, filter, tags: {'工作'}), isTrue);
    expect(historyMatchesFilter(history, filter, tags: {'其他'}), isFalse);
    expect(historyMatchesFilter(history, filter), isFalse);
  });

  test('同步状态条件互斥筛选', () {
    final synced = _history(sync: true);
    final unsynced = _history(sync: false);
    final onlyNoSync = SearchFilter(onlyNoSync: true);
    final onlySynced = SearchFilter(onlySynced: true);
    expect(historyMatchesFilter(unsynced, onlyNoSync), isTrue);
    expect(historyMatchesFilter(synced, onlyNoSync), isFalse);
    expect(historyMatchesFilter(synced, onlySynced), isTrue);
    expect(historyMatchesFilter(unsynced, onlySynced), isFalse);
  });
}
