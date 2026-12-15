import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/app_tables.dart';
import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/shared/models/history/op_method.dart';
import 'package:clipshare/shared/utils/sorted_list.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 可主动注入变更事件的实时历史 fake，供定位态增量更新测试使用。
class _EventHistoriesNotifier extends HistoriesNotifier {
  @override
  HistoryList build() {
    return SortedList<History>(
      comparator: historyComparator,
      capacity: historyPageSize,
      deduplicate: true,
      keyOf: historyKeyOf,
    );
  }

  /// 模拟页面对实时列表的增量广播。
  void emit(HistoryDeltaEvent event) {
    super.addDelta(event);
  }
}

/// 写入指定范围的历史记录。
Future<void> _insertHistories(AppDatabase db, int from, int to) async {
  for (var id = from; id <= to; id++) {
    await db.historyDao.add(
      testHistory(id: id, content: 'content $id', top: id == 110 || id == 5),
    );
  }
}

/// 等待定位态首批加载完成。
Future<void> _waitInitialLoad(ProviderContainer container) async {
  for (var i = 0; i < 200; i++) {
    final state = container.read(historyLocatorProvider(null));
    if (state.initialLoadCompleted) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('定位态首批数据加载超时');
}

void main() {
  late AppDatabase db;
  late _EventHistoriesNotifier histories;
  late ProviderContainer container;
  late HistoryLocatorNotifier notifier;

  setUp(() async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await _insertHistories(db, 1, 120);
    histories = _EventHistoriesNotifier();
    container = ProviderContainer(
      overrides: [
        appDbProvider.overrideWith((ref) async => db),
        historiesProvider.overrideWith(() => histories),
      ],
    );
    notifier = container.read(historyLocatorProvider(null).notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('目标记录不存在时不激活定位态', () async {
    final found = await notifier.activate(
      testHistory(id: 999),
      newerCount: 50,
      olderCount: 50,
    );

    expect(found, isFalse);
    expect(container.read(historyLocatorProvider(null)).active, isFalse);
  });

  test('按指定数量加载目标两侧记录并按 id 降序排列', () async {
    final found = await notifier.activate(
      testHistory(id: 60),
      newerCount: 49,
      olderCount: 50,
    );
    await _waitInitialLoad(container);

    final state = container.read(historyLocatorProvider(null));
    expect(found, isTrue);
    expect(state.list.length, 100);
    expect(state.list.first.id, 109);
    expect(state.list.last.id, 10);
    expect(state.list[49].id, 60);
    expect(state.hasNewer, isTrue);
    expect(state.hasOlder, isTrue);
    expect(state.loading, isFalse);
    for (var i = 1; i < state.list.length; i++) {
      expect(state.list[i - 1].id, greaterThan(state.list[i].id));
    }
  });

  test('目标靠近历史边界时按实际条数加载并关闭对应方向分页', () async {
    await notifier.activate(
      testHistory(id: 5),
      newerCount: 50,
      olderCount: 50,
    );
    await _waitInitialLoad(container);

    final state = container.read(historyLocatorProvider(null));
    expect(state.list.length, 55);
    expect(state.list.first.id, 55);
    expect(state.list.last.id, 1);
    expect(state.hasNewer, isTrue);
    expect(state.hasOlder, isFalse);
  });

  test('两端分页继续加载更新与更早记录', () async {
    await notifier.activate(
      testHistory(id: 60),
      newerCount: 50,
      olderCount: 50,
    );
    await _waitInitialLoad(container);

    await notifier.loadNewer();
    var list = container.read(historyLocatorProvider(null)).list;
    expect(list.first.id, 120);
    expect(list[10].id, 110);
    expect(container.read(historyLocatorProvider(null)).hasNewer, isFalse);

    await notifier.loadOlder();
    final state = container.read(historyLocatorProvider(null));
    list = state.list;
    expect(list.last.id, 1);
    expect(list.length, 120);
    expect(state.hasOlder, isFalse);
  });

  test('置顶更新原位替换，不改变原始时间线顺序', () async {
    await notifier.activate(
      testHistory(id: 60),
      newerCount: 50,
      olderCount: 50,
    );
    await _waitInitialLoad(container);
    final before = container.read(historyLocatorProvider(null)).list;
    final target = before.firstWhere((item) => item.id == 60);

    histories.emit(
      HistoryDeltaEvent(
        history: target.copyWith(top: true),
        operation: OpMethod.update,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    final after = container.read(historyLocatorProvider(null)).list;
    expect(after.map((item) => item.id), before.map((item) => item.id));
    expect(after.firstWhere((item) => item.id == 60).top, isTrue);
  });

  test('删除事件从列表移除对应记录', () async {
    await notifier.activate(
      testHistory(id: 60),
      newerCount: 50,
      olderCount: 50,
    );
    await _waitInitialLoad(container);

    histories.emit(
      HistoryDeltaEvent(
        history: testHistory(id: 60),
        operation: OpMethod.delete,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    final list = container.read(historyLocatorProvider(null)).list;
    expect(list.any((item) => item.id == 60), isFalse);
    expect(list.length, 100);
  });

  test('reset 清空定位态并丢弃未完成的加载结果', () async {
    await notifier.activate(
      testHistory(id: 60),
      newerCount: 50,
      olderCount: 50,
    );
    notifier.reset();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final state = container.read(historyLocatorProvider(null));
    expect(state.active, isFalse);
    expect(state.list, isEmpty);
  });
}
