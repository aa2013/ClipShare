import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/clipboard/clipboard_source_provider.dart';
import 'package:clipshare/core/services/device/device_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/history/history_recorder_provider.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_locator_provider.dart';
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

/// 轮询等待异步事件流与防抖重查完成。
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
    for (var id = 1; id <= 5; id++) {
      await db.historyDao.add(
        testHistory(id: id, content: 'record $id', top: id == 1),
      );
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
  });

  tearDown(() async {
    container.dispose();
    recorder.close();
    await db.close();
  });

  test('定位态内删除与置顶后搜索结果反映最新变更且定位顺序不变', () async {
    container.listen(historiesProvider, (_, __) {}, fireImmediately: true);
    await _waitFor(
      () => container.read(historiesProvider).length == 5,
      '实时历史首载超时',
    );

    final searchNotifier = container.read(searchProvider(null).notifier);
    searchNotifier.updateFilter(SearchFilter(content: 'record'));
    await _waitFor(
      () {
        final state = container.read(searchProvider(null));
        return state.searching && !state.loading && state.list.length == 5;
      },
      '搜索结果首载超时',
    );

    final target = (await db.historyDao.getById(3))!;
    final locatorNotifier = container.read(historyLocatorProvider(null).notifier);
    expect(
      await locatorNotifier.activate(
        target,
        newerCount: 50,
        olderCount: 50,
      ),
      isTrue,
    );
    await _waitFor(
      () => container.read(historyLocatorProvider(null)).initialLoadCompleted,
      '定位态首载超时',
    );
    final locatorIdsBefore = container
        .read(historyLocatorProvider(null))
        .list
        .map((item) => item.id)
        .toList();

    await db.historyDao.deleteHistory(3);
    recorder.emit(
      HistoryDeltaEvent(history: target, operation: OpMethod.delete),
    );
    await _waitFor(
      () {
        final realtime = container.read(historiesProvider);
        final search = container.read(searchProvider(null));
        final locator = container.read(historyLocatorProvider(null));
        return realtime.every((item) => item.id != 3) &&
            search.list.length == 4 &&
            search.list.every((item) => item.id != 3) &&
            locator.list.every((item) => item.id != 3);
      },
      '删除后搜索/定位状态未刷新',
    );
    final locatorIdsAfterDelete = container
        .read(historyLocatorProvider(null))
        .list
        .map((item) => item.id)
        .toList();
    expect(
      locatorIdsAfterDelete,
      locatorIdsBefore.where((id) => id != 3).toList(),
    );

    await db.historyDao.setTop(4, true);
    final pinned = (await db.historyDao.getById(4))!;
    recorder.emit(
      HistoryDeltaEvent(history: pinned, operation: OpMethod.update),
    );
    await _waitFor(
      () {
        final search = container.read(searchProvider(null));
        final updated = search.list.where((item) => item.id == 4);
        return updated.isNotEmpty && updated.first.top;
      },
      '置顶后搜索结果未刷新',
    );

    final locatorState = container.read(historyLocatorProvider(null));
    expect(
      locatorState.list.map((item) => item.id).toList(),
      locatorIdsAfterDelete,
    );
    expect(
      locatorState.list.firstWhere((item) => item.id == 4).top,
      isTrue,
    );
    final searchState = container.read(searchProvider(null));
    expect(searchState.list.length, 4);
    expect(searchState.list.any((item) => item.id == 3), isFalse);
  });
}
