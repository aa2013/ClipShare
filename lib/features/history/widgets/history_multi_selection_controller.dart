import 'dart:async';
import 'dart:collection';

import 'package:clipshare/core/database/tables/history.dart';
import 'package:flutter/foundation.dart';

/// 统一维护多选模式、选中集合与区间补选逻辑。
///
/// 选中集合按记录 id 索引并保留加入顺序；记录字段变化生成新对象时选中态仍按 id 延续。
class HistoryMultiSelectionController extends ChangeNotifier {
  bool _enabled = false;
  bool _disposed = false;
  final LinkedHashMap<int, History> _selectedItems = LinkedHashMap<int, History>();

  bool get enabled => _enabled;

  /// 已选中的记录，按选中顺序返回。
  List<History> get selectedItems => _selectedItems.values.toList(growable: false);

  int get selectedCount => _selectedItems.length;

  bool get canMergeCopy => _enabled && _selectedItems.length > 1;

  String get mergedContent => _selectedItems.values.map((item) => item.content).join('\n');

  bool contains(History item) => _selectedItems.containsKey(item.id);

  void enable() {
    if (_enabled) {
      return;
    }
    _enabled = true;
    notifyListeners();
  }

  void clearAndExit() {
    if (!_enabled && _selectedItems.isEmpty) {
      return;
    }
    _selectedItems.clear();
    _enabled = false;
    notifyListeners();
  }

  void toggleItem(History item) {
    if (!_enabled) {
      return;
    }
    if (_selectedItems.remove(item.id) != null) {
      notifyListeners();
      return;
    }
    _selectedItems[item.id] = item;
    notifyListeners();
  }

  /// 在目标项与最近选中项之间补齐整段区间。
  void selectRange(List<History> items, History item) {
    if (!_enabled) {
      return;
    }
    if (_selectedItems.isEmpty || contains(item)) {
      toggleItem(item);
      return;
    }
    var reverse = false;
    var start = -1;
    var end = -1;
    for (var i = 0; i < items.length; i++) {
      final current = items[i];
      if (!reverse && current.id == item.id && start == -1) {
        reverse = true;
      }
      if (reverse) {
        if (current.id == item.id) {
          start = i;
        } else if (_selectedItems.containsKey(current.id)) {
          end = i;
        }
      } else {
        if (_selectedItems.containsKey(current.id) && start == -1) {
          start = i;
        }
        if (current.id == item.id && start != -1) {
          end = i;
          break;
        }
      }
    }
    if (start < 0 || end < 0) {
      _selectedItems[item.id] = item;
      notifyListeners();
      return;
    }
    for (var i = start; i <= end; i++) {
      final current = items[i];
      _selectedItems[current.id] = current;
    }
    notifyListeners();
  }

  /// 移除列表中已不存在的选中项，并用列表中的最新对象替换仍存在的选中项。
  void removeMissingItems(Iterable<History> availableItems) {
    final availableById = {for (final item in availableItems) item.id: item};
    final before = _selectedItems.length;
    _selectedItems.removeWhere((id, _) => !availableById.containsKey(id));
    for (final id in _selectedItems.keys) {
      _selectedItems[id] = availableById[id]!;
    }
    if (_selectedItems.length != before) {
      // 本方法在列表 didUpdateWidget 中调用，同步通知会触发父级构建期 setState。
      scheduleMicrotask(() {
        if (!_disposed) {
          notifyListeners();
        }
      });
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
