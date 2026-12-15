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

/// 历史定位态状态源：按窗口隔离，负责目标校验、原始时间线窗口加载与增量更新。
@Riverpod(keepAlive: true)
class HistoryLocatorNotifier extends _$HistoryLocatorNotifier {
  static const _tag = 'HistoryLocatorNotifier';

  /// 定位态列表按原始时间线去重与追加的互斥锁。
  final _lock = Lock();

  /// 当前定位会话版本；异步结果返回时据此丢弃过期写入。
  var _generation = 0;
  var _loadingNewer = false;
  var _loadingOlder = false;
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

  /// 激活定位态并按指定数量加载目标两侧记录；目标不存在时返回 false 且不改变状态。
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
    _loadingNewer = false;
    _loadingOlder = false;
    state = HistoryLocatorState(
      active: true,
      loading: true,
      targetId: exists.id,
      list: [exists],
      hasNewer: true,
      hasOlder: true,
    );
    unawaited(_loadInitialWindow(exists, token, newerCount, olderCount));
    return true;
  }

  /// 结束当前定位会话并清空状态。
  void reset() {
    _generation++;
    _loadingNewer = false;
    _loadingOlder = false;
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
  Future<void> loadNewer() async {
    await _lock.synchronized(() async {
      if (_loadingNewer) {
        return;
      }
      final current = state;
      if (!current.active || !current.hasNewer || current.list.isEmpty) {
        return;
      }
      _loadingNewer = true;
      final token = _generation;
      final cursor = current.list.first.id;
      try {
        final db = await _db;
        final page = await db.historyDao.getHistoriesNewerThan(
          cursor,
          historyLocatorPageSize,
        );
        if (token != _generation) {
          return;
        }
        if (page.isEmpty) {
          state = state.copyWith(hasNewer: false);
          return;
        }
        final existingIds = state.list.map((item) => item.id).toSet();
        final newer = page.where((item) => !existingIds.contains(item.id));
        state = state.copyWith(
          list: [...newer, ...state.list],
          hasNewer: page.length >= historyLocatorPageSize,
        );
      } catch (err, stack) {
        logger.error(_tag, err, stack);
      } finally {
        _loadingNewer = false;
      }
    });
  }

  /// 向列表底部加载更早（id 更小）的一页记录。
  Future<void> loadOlder() async {
    await _lock.synchronized(() async {
      if (_loadingOlder) {
        return;
      }
      final current = state;
      if (!current.active || !current.hasOlder || current.list.isEmpty) {
        return;
      }
      _loadingOlder = true;
      final token = _generation;
      final cursor = current.list.last.id;
      try {
        final db = await _db;
        final page = await db.historyDao.getHistoriesOlderThan(
          cursor,
          historyLocatorPageSize,
        );
        if (token != _generation) {
          return;
        }
        if (page.isEmpty) {
          state = state.copyWith(hasOlder: false);
          return;
        }
        final existingIds = state.list.map((item) => item.id).toSet();
        final older = page.where((item) => !existingIds.contains(item.id));
        state = state.copyWith(
          list: [...state.list, ...older],
          hasOlder: page.length >= historyLocatorPageSize,
        );
      } catch (err, stack) {
        logger.error(_tag, err, stack);
      } finally {
        _loadingOlder = false;
      }
    });
  }

  /// 按指定数量加载目标两侧记录，并合并为 id 降序的原始时间线。
  Future<void> _loadInitialWindow(
    History target,
    int token,
    int newerCount,
    int olderCount,
  ) async {
    try {
      final db = await _db;
      final pages = await Future.wait([
        db.historyDao.getHistoriesNewerThan(target.id, newerCount),
        db.historyDao.getHistoriesOlderThan(target.id, olderCount),
      ]);
      if (token != _generation) {
        return;
      }
      final current = state;
      final targetIndex = current.list.indexWhere(
        (item) => item.id == target.id,
      );
      final currentTarget = targetIndex < 0 ? null : current.list[targetIndex];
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
        failed: false,
      );
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      if (token == _generation) {
        state = state.copyWith(loading: false, failed: true);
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
