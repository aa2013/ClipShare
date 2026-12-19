import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/history_tag.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 可主动广播历史变更事件的最小记录器替身。
class _FakeRecorderNotifier extends HistoryRecorderNotifier {
  final _eventsController = StreamController<HistoryDeltaEvent>.broadcast();

  @override
  Future<void> build() async {}

  @override
  Stream<HistoryDeltaEvent> get events => _eventsController.stream;

  void emit(HistoryDeltaEvent event) {
    _eventsController.add(event);
  }

  void close() {
    _eventsController.close();
  }
}

/// 轮询等待异步事件与查询完成。
Future<void> _waitFor(
  bool Function() condition,
  String reason, {
  int tries = 300,
}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail(reason);
}

void main() {
  late AppDatabase db;
  late _FakeRecorderNotifier recorder;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    recorder = _FakeRecorderNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        deviceProvider.overrideWith(FakeDeviceNotifier.new),
        tagProvider.overrideWith(FakeTagNotifier.new),
        clipboardSourceProvider.overrideWith(FakeClipboardSourceNotifier.new),
        historyRecorderProvider.overrideWith(() => recorder),
      ],
    );
    await container.read(deviceProvider.future);
    await container.read(tagProvider.future);
    await container.read(clipboardSourceProvider.future);
    container.listen(historiesProvider, (_, __) {}, fireImmediately: true);
  });

  tearDown(() async {
    container.dispose();
    recorder.close();
    await db.close();
  });

  /// 写入指定数量的匹配记录，id 从 1 递增。
  Future<void> seedMatching(int count) async {
    for (var id = 1; id <= count; id++) {
      await db.historyDao.add(testHistory(id: id, content: 'record $id'));
    }
  }

  /// 应用搜索条件并等待首屏结果就绪。
  Future<SearchNotifier> startSearch(SearchFilter filter, int expectedCount) async {
    final notifier = container.read(searchProvider(null).notifier);
    notifier.updateFilter(filter);
    await _waitFor(() {
      final state = container.read(searchProvider(null));
      return state.searching && !state.loading && state.list.length == expectedCount;
    }, '搜索结果首载超时');
    return notifier;
  }

  test('搜索已加载第二页后新增匹配记录保留分页并插入顶部', () async {
    await seedMatching(150);
    final notifier = await startSearch(SearchFilter(content: 'record'), 100);
    expect(container.read(searchProvider(null)).hasMore, isTrue);

    await notifier.loadMore();
    expect(container.read(searchProvider(null)).list.length, 150);
    expect(container.read(searchProvider(null)).hasMore, isFalse);

    final added = testHistory(id: 200, content: 'record 200');
    await db.historyDao.add(added);
    recorder.emit(HistoryDeltaEvent(history: added, operation: OpMethod.add));

    await _waitFor(() {
      final list = container.read(searchProvider(null)).list;
      return list.length == 151 && list.first.id == 200 && list.last.id == 1;
    }, '新增记录未增量插入搜索结果');
    expect(container.read(searchProvider(null)).hasMore, isFalse);
  });

  test('搜索态增量处理置顶重排、不再匹配的更新与删除', () async {
    for (var id = 1; id <= 5; id++) {
      await db.historyDao.add(testHistory(id: id, content: 'record $id'));
    }
    await startSearch(SearchFilter(content: 'record'), 5);

    final pinned = testHistory(id: 2, content: 'record 2', top: true);
    await db.historyDao.updateHistory(pinned);
    recorder.emit(HistoryDeltaEvent(history: pinned, operation: OpMethod.update));
    await _waitFor(() {
      final list = container.read(searchProvider(null)).list;
      return list.first.id == 2 && list.first.top;
    }, '置顶记录未重排到搜索结果顶部');

    final changed = testHistory(id: 4, content: 'other');
    await db.historyDao.updateHistory(changed);
    recorder.emit(HistoryDeltaEvent(history: changed, operation: OpMethod.update));
    await _waitFor(() {
      return container.read(searchProvider(null)).list.every((item) => item.id != 4);
    }, '改为不匹配的记录未从搜索结果移除');

    await db.historyDao.deleteHistory(3);
    recorder.emit(
      HistoryDeltaEvent(
        history: testHistory(id: 3, content: 'record 3'),
        operation: OpMethod.delete,
      ),
    );
    await _waitFor(() {
      return container.read(searchProvider(null)).list.every((item) => item.id != 3);
    }, '删除记录未从搜索结果移除');

    final ids = container.read(searchProvider(null)).list.map((item) => item.id).toList();
    expect(ids, [2, 5, 1]);
  });

  test('不匹配的新增与游标外的早期更新不会进入首屏结果', () async {
    await seedMatching(120);
    await startSearch(SearchFilter(content: 'record'), 100);

    final other = testHistory(id: 300, content: 'other');
    await db.historyDao.add(other);
    recorder.emit(HistoryDeltaEvent(history: other, operation: OpMethod.add));

    final old = testHistory(id: 5, content: 'record 5 updated');
    await db.historyDao.updateHistory(old);
    recorder.emit(HistoryDeltaEvent(history: old, operation: OpMethod.update));

    // 用一条已加载记录的删除作为事件顺序栅栏，确保前面的忽略事件已处理。
    final target = container.read(searchProvider(null)).list.last;
    await db.historyDao.deleteHistory(target.id);
    recorder.emit(
      HistoryDeltaEvent(
        history: target,
        operation: OpMethod.delete,
      ),
    );
    await _waitFor(() {
      final list = container.read(searchProvider(null)).list;
      return list.length == 99 && list.every((item) => item.id != target.id);
    }, '栅栏删除事件未处理');

    final ids = container.read(searchProvider(null)).list.map((item) => item.id).toSet();
    expect(ids.contains(300), isFalse);
    expect(ids.contains(5), isFalse);
  });

  test('按标签筛选时增量更新查询记录标签决定去留', () async {
    await db.historyDao.add(testHistory(id: 1, content: 'record 1'));
    await db.historyDao.add(testHistory(id: 2, content: 'record 2'));
    await startSearch(
      SearchFilter(content: 'record', tags: {'工作'}),
      0,
    );
    expect(container.read(searchProvider(null)).hasMore, isFalse);

    await db.historyTagDao.add(newHistoryTag(100, '工作', 2));
    final updated = testHistory(id: 2, content: 'record 2');
    recorder.emit(HistoryDeltaEvent(history: updated, operation: OpMethod.update));
    await _waitFor(() {
      final list = container.read(searchProvider(null)).list;
      return list.length == 1 && list.first.id == 2;
    }, '补打标签后的更新未进入搜索结果');

    await db.historyTagDao.remove(2, '工作');
    recorder.emit(HistoryDeltaEvent(history: updated, operation: OpMethod.update));
    await _waitFor(() {
      return container.read(searchProvider(null)).list.isEmpty;
    }, '移除标签后的更新未从搜索结果移除');
  });

  test('删除列表尾部记录后仍能继续加载更早分页', () async {
    await seedMatching(130);
    final notifier = await startSearch(SearchFilter(content: 'record'), 100);
    final tail = container.read(searchProvider(null)).list.last;

    await db.historyDao.deleteHistory(tail.id);
    recorder.emit(
      HistoryDeltaEvent(
        history: tail,
        operation: OpMethod.delete,
      ),
    );
    await _waitFor(() {
      final list = container.read(searchProvider(null)).list;
      return list.length == 99 && list.every((item) => item.id != tail.id);
    }, '尾部删除未从搜索结果移除');

    await notifier.loadMore();
    final list = container.read(searchProvider(null)).list;
    expect(list.length, 129);
    expect(list.last.id, 1);
    expect(container.read(searchProvider(null)).hasMore, isFalse);
  });
}
