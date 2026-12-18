import 'package:clipshare/core/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_script_override_provider.g.dart';

/// 临时脚本结果映射，按历史 id 保存覆盖记录。
typedef HistoryScriptOverrideMap = Map<int, History>;

/// 将临时脚本结果叠加到最新历史快照，保留最新元数据并替换被脚本修改的字段。
History applyHistoryScriptOverride(History origin, History? override) {
  if (override == null) {
    return origin;
  }
  return origin.copyWith(
    content: override.content,
    size: override.size,
    extracted: Value<String?>(override.extracted),
  );
}

/// 脚本临时结果覆盖存储。
///
/// 只存在内存中，不修改历史列表的数据库快照；列表刷新导致记录离开内存时由
/// 对应列表数据源清理对应 id。
@Riverpod(keepAlive: true)
class HistoryScriptOverridesNotifier extends _$HistoryScriptOverridesNotifier {
  @override
  HistoryScriptOverrideMap build() => const <int, History>{};

  /// 写入或替换某条历史的临时结果。
  void setOverride(History history) {
    state = Map<int, History>.unmodifiable({
      ...state,
      history.id: history,
    });
  }

  /// 移除单条临时结果。
  void removeOverride(int id) {
    if (!state.containsKey(id)) {
      return;
    }
    final next = Map<int, History>.from(state)..remove(id);
    state = Map<int, History>.unmodifiable(next);
  }

  /// 批量移除临时结果，用于列表刷新后清理已不在内存中的记录。
  void removeOverrides(Iterable<int> ids) {
    final removeIds = ids.toSet();
    if (removeIds.isEmpty) {
      return;
    }
    final next = Map<int, History>.from(state);
    var changed = false;
    for (final id in removeIds) {
      if (next.remove(id) != null) {
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    state = Map<int, History>.unmodifiable(next);
  }

  /// 清空全部临时结果。
  void clear() {
    if (state.isEmpty) {
      return;
    }
    state = const <int, History>{};
  }
}
