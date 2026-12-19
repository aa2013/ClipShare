import 'dart:async';

import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/features/history/constants/history_locator_constants.dart';
import 'package:clipshare/features/history/models/history_locator_state.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:nativeapi_flutter/nativeapi_flutter.dart' show WindowId;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:synchronized/synchronized.dart';

part 'history_locator_provider.g.dart';

/// 定位列表的分页方向：更新记录接在列表顶部，更早记录接在列表尾部。
enum _LoadDirection { newer, older }

/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。
@Riverpod(keepAlive: true)
class HistoryLocatorNotifier extends _$HistoryLocatorNotifier {
  static const _tag = 'HistoryLocatorNotifier';

  /// 定位态列表按原始时间线去重与追加的互斥锁。
  final _lock = Lock();

  /// 当前定位会话版本；异步结果返回时据此丢弃过期写入。
  var _generation = 0;

  /// 正在加载的分页方向，避免同一方向被重复触发。
  final Set<_LoadDirection> _loading = {};
  StreamSubscription<HistoryDeltaEvent>? _events;
  VoidCallback? _exitHandler;

  Future<AppDatabase> get _db => ref.read(appDbProvider.future);

  HistoriesNotifier get _histories => ref.read(historiesProvider.notifier);

  /// 绑定当前窗口历史页的「返回搜索结果」处理入口。
  void bindExitHandler(VoidCallback? handler) {
    _exitHandler = handler;
  }

  /// 由外壳（如小屏 AppBar 返回键）请求历史页返回搜索结果。
  void requestExit() {
    _exitHandler?.call();
  }

  @override
  HistoryLocatorState build(WindowId? windowId) {
    ref.onDispose(() {
      _generation++;
      _events?.cancel();
    });
    _events = _histories.events.listen(_onHistoryEvent);
    return const HistoryLocatorState();
  }

  /// 激活定位态并按指定数量加载目标两侧记录；等待首批窗口加载完成后返回。
  ///
  /// 目标不存在或加载期间定位会话被重置时返回 false 且不保留激活态。
  Future<bool> activate(
    History target, {
    required int newerCount,
    required int olderCount,
  }) async {
    final token = ++_generation;
    final db = await _db;
    final exists = await db.historyDao.getById(target.id);
    if (exists == null || token != _generation) {
      return false;
    }
    _loading.clear();
    state = HistoryLocatorState(
      active: true,
      loading: true,
      targetId: exists.id,
      list: [exists],
      hasNewer: true,
      hasOlder: true,
    );
    await _loadInitialWindow(exists.id, token, newerCount, olderCount);
    return token == _generation;
  }

  /// 结束当前定位会话并清空状态。
  void reset() {
    _generation++;
    _loading.clear();
    state = const HistoryLocatorState();
  }

  /// 标记定位层是否已提交到页面展示。
  void setPresented(bool value) {
    if (!state.active || state.presented == value) {
      return;
    }
    state = state.copyWith(presented: value);
  }

  /// 向列表顶部加载更新（id 更大）的一页记录。
  Future<void> loadNewer() => _loadPage(.newer);

  /// 向列表底部加载更早（id 更小）的一页记录。
  Future<void> loadOlder() => _loadPage(.older);

  /// 按方向取一页记录，去重后接到列表对应一端；取到空页时关闭该方向的分页。
  Future<void> _loadPage(_LoadDirection direction) async {
    await _lock.synchronized(() async {
      final current = state;
      final hasMore = direction == .newer ? current.hasNewer : current.hasOlder;
      if (_loading.contains(direction) || !current.active || !hasMore || current.list.isEmpty) {
        return;
      }
      _loading.add(direction);
      final token = _generation;
      final cursor = direction == .newer ? current.list.first.id : current.list.last.id;
      try {
        final db = await _db;
        final page = switch (direction) {
          .newer => await db.historyDao.getHistoriesNewerThan(cursor, historyLocatorPageSize),
          .older => await db.historyDao.getHistoriesOlderThan(cursor, historyLocatorPageSize),
        };
        if (token != _generation) {
          return;
        }
        if (page.isEmpty) {
          state = direction == .newer ? state.copyWith(hasNewer: false) : state.copyWith(hasOlder: false);
          return;
        }
        final existingIds = state.list.map((item) => item.id).toSet();
        final fresh = page.where((item) => !existingIds.contains(item.id));
        final hasMorePages = page.length >= historyLocatorPageSize;
        state = switch (direction) {
          .newer => state.copyWith(list: [...fresh, ...state.list], hasNewer: hasMorePages),
          .older => state.copyWith(list: [...state.list, ...fresh], hasOlder: hasMorePages),
        };
      } catch (err, stack) {
        logger.error(_tag, err, stack);
      } finally {
        _loading.remove(direction);
      }
    });
  }

  /// 按指定数量加载目标两侧记录，并合并为 id 降序的原始时间线。
  Future<void> _loadInitialWindow(int targetId, int token, int newerCount, int olderCount) async {
    try {
      final db = await _db;
      final pages = await Future.wait([
        db.historyDao.getHistoriesNewerThan(targetId, newerCount),
        db.historyDao.getHistoriesOlderThan(targetId, olderCount),
      ]);
      if (token != _generation) {
        return;
      }
      final current = state;
      final currentTarget = current.target;
      final merged = <int, History>{
        for (final item in pages[0]) item.id: item,
        if (currentTarget != null) currentTarget.id: currentTarget,
        for (final item in pages[1]) item.id: item,
      }.values.toList()
        ..sort((a, b) => b.id.compareTo(a.id));
      state = current.copyWith(
        list: merged,
        loading: false,
        hasNewer: newerCount > 0 && pages[0].length >= newerCount,
        hasOlder: olderCount > 0 && pages[1].length >= olderCount,
      );
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      if (token == _generation) {
        state = state.copyWith(loading: false);
      }
    }
  }

  /// 将实时历史变更合并进定位列表：更新原位替换，删除直接移除，新增等待分页加载。
  void _onHistoryEvent(HistoryDeltaEvent event) {
    final current = state;
    if (!current.active) {
      return;
    }
    final history = event.history;
    final index = current.list.indexWhere((item) => item.id == history.id);
    if (event.isDelete) {
      if (index < 0) {
        return;
      }
      final next = List<History>.of(current.list)..removeAt(index);
      state = current.copyWith(list: next);
      return;
    }
    if (event.isUpdate && index >= 0) {
      final next = List<History>.of(current.list);
      next[index] = history;
      state = current.copyWith(list: next);
    }
  }
}
