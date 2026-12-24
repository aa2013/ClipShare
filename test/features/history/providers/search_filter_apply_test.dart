import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 可广播历史变更事件的最小记录器替身。
class _FakeRecorderNotifier extends HistoryRecorderNotifier {
  final _eventsController = StreamController<HistoryDeltaEvent>.broadcast();

  @override
  Future<void> build() async {}

  @override
  Stream<HistoryDeltaEvent> get events => _eventsController.stream;

  @override
  void emitDelta(HistoryDeltaEvent event) {
    _eventsController.add(event);
  }
}

Future<void> _waitFor(bool Function() condition, String reason) async {
  for (var i = 0; i < 300; i++) {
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
    for (var id = 1; id <= 5; id++) {
      await db.historyDao.add(testHistory(id: id, content: 'record $id'));
    }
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
    await recorder._eventsController.close();
    await db.close();
  });

  test('清空全部筛选条件回到实时列表且不发起空条件搜索', () async {
    await _waitFor(
      () => container.read(historiesProvider).length == 5,
      '实时历史首载超时',
    );
    final notifier = container.read(searchProvider(null).notifier);
    notifier.updateFilter(SearchFilter(content: 'record'));
    await _waitFor(
      () {
        final state = container.read(searchProvider(null));
        return state.searching && !state.loading && state.list.length == 5;
      },
      '搜索结果首载超时',
    );

    notifier.updateFilter(SearchFilter());
    var state = container.read(searchProvider(null));
    expect(state.searching, isFalse);
    expect(state.list, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 450));
    state = container.read(searchProvider(null));
    expect(state.searching, isFalse);
    expect(state.loading, isFalse);
    expect(state.list, isEmpty);
    expect(container.read(historiesProvider).length, 5);
  });

  test('搜索框按键防抖合并为一次查询，提交立即应用并取消防抖', () async {
    await _waitFor(
      () => container.read(historiesProvider).length == 5,
      '实时历史首载超时',
    );
    final notifier = container.read(searchProvider(null).notifier);
    var queryCount = 0;
    container.listen(
      searchProvider(null).select((s) => s.loading),
      (previous, next) {
        if (next) {
          queryCount++;
        }
      },
    );

    notifier.setContent('rec');
    notifier.setContent('record');
    expect(container.read(searchProvider(null)).filter.content, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(container.read(searchProvider(null)).searching, isFalse);

    await _waitFor(
      () {
        final state = container.read(searchProvider(null));
        return state.searching && !state.loading && state.list.length == 5;
      },
      '防抖搜索超时',
    );
    expect(queryCount, 1);

    notifier.setContent('record 1');
    notifier.setContent('record', immediate: true);
    expect(container.read(searchProvider(null)).filter.content, 'record');
    await _waitFor(
      () {
        final state = container.read(searchProvider(null));
        return !state.loading && state.list.length == 5;
      },
      '提交搜索超时',
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(queryCount, 2);
    expect(container.read(searchProvider(null)).list, hasLength(5));
  });

  test('显式更新筛选条件会取消待执行的关键词防抖', () async {
    await _waitFor(
      () => container.read(historiesProvider).length == 5,
      '实时历史首载超时',
    );
    final notifier = container.read(searchProvider(null).notifier);
    notifier.setContent('record');
    notifier.updateFilter(SearchFilter());
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final state = container.read(searchProvider(null));
    expect(state.filter.content, isEmpty);
    expect(state.searching, isFalse);
    expect(state.list, isEmpty);
  });

  test('显式筛选未改关键词时保留防抖窗口内的待应用关键词', () async {
    await _waitFor(
      () => container.read(historiesProvider).length == 5,
      '实时历史首载超时',
    );
    final notifier = container.read(searchProvider(null).notifier);
    notifier.setContent('record');
    // 模拟快捷栏等显式筛选：非清空条件且未携带关键词
    notifier.updateFilter(SearchFilter()..tags.add('tag1'));
    final state = container.read(searchProvider(null));
    expect(state.filter.content, 'record');
    expect(state.filter.tags, {'tag1'});
    expect(state.searching, isTrue);
    // 等合并后的查询落定，避免容器销毁时异步链仍持有 ref
    await _waitFor(
      () {
        final settled = container.read(searchProvider(null));
        return settled.searching && !settled.loading;
      },
      '合并关键词搜索超时',
    );
  });
}
