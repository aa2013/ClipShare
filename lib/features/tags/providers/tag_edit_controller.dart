import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/database/tables/history_tag.dart';
import 'package:clipshare/core/database/views/v_history_tag_hold.dart';
import 'package:clipshare/core/runtime/snowflake/id_provider.dart';
import 'package:clipshare/core/services/history/history_event.dart';
import 'package:clipshare/core/services/tag/tag_provider.dart';
import 'package:clipshare/features/history/providers/history_provider.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tag_edit_controller.g.dart';

const _tag = 'TagEditController';

/// 标签编辑状态。
///
/// [tags] 为全量标签（携带加载时的原始标记），[selected] 为用户当前选中集合，
/// [originalSelected] 记录加载时的选中快照，保存时据此计算增删差集。
@immutable
class TagEditState {
  final List<VHistoryTagHold> tags;
  final Set<String> selected;
  final Set<String> originalSelected;
  final bool saving;

  const TagEditState({
    this.tags = const [],
    this.selected = const <String>{},
    this.originalSelected = const <String>{},
    this.saving = false,
  });

  TagEditState copyWith({
    List<VHistoryTagHold>? tags,
    Set<String>? selected,
    Set<String>? originalSelected,
    bool? saving,
  }) {
    return TagEditState(
      tags: tags ?? this.tags,
      selected: selected ?? this.selected,
      originalSelected: originalSelected ?? this.originalSelected,
      saving: saving ?? this.saving,
    );
  }

  /// 按“原始选中在前、组内名称升序”排序的标签列表。
  List<VHistoryTagHold> get visibleTags {
    return tags.toList(growable: false)
      ..sort((a, b) {
        final ao = originalSelected.contains(a.tagName);
        final bo = originalSelected.contains(b.tagName);
        if (ao != bo) return ao ? -1 : 1; // 原始选中在前
        return a.tagName.compareTo(b.tagName); // 组内按名称升序
      });
  }
}

/// 标签编辑控制器，按历史记录 id 独立维护编辑态。
///
/// 采用 autoDispose：弹窗关闭后自动销毁，下次打开天然重置。
@riverpod
class TagEditController extends _$TagEditController {
  /// 历史列表状态源，用于补发标签变更后的历史 update 增量。
  HistoriesNotifier get _histories => ref.read(historiesProvider.notifier);

  @override
  Future<TagEditState> build(int hisId) async {
    final dao = (await ref.read(appDbProvider.future)).historyTagDao;
    final holds = await dao.listWithHold(hisId);
    final selected = holds.where((h) => h.hasTag).map((h) => h.tagName).toSet();
    return TagEditState(
      tags: holds,
      selected: selected,
      originalSelected: Set.of(selected),
    );
  }

  /// 以指定选中集合保存：与加载快照取差集增删，失败时保持原快照并返回 false。
  ///
  /// 供标签选择弹窗直接提交使用。
  Future<bool> saveSelection(Set<String> selected) async {
    final current = state.value;
    if (current == null || current.saving) {
      return false;
    }
    final histories = _histories;
    state = AsyncData(current.copyWith(selected: Set.of(selected), saving: true));
    try {
      final db = await ref.read(appDbProvider.future);
      final dao = db.historyTagDao;
      final willRemove = current.originalSelected.difference(selected);
      final willAdd = selected.difference(current.originalSelected);

      final removeList = <HistoryTag>[];
      for (final tagName in willRemove) {
        final tag = await dao.get(hisId, tagName);
        if (tag != null) {
          removeList.add(tag);
        }
      }
      final idGenerator = ref.read(idProvider);
      final addList = [
        for (final tagName in willAdd) newHistoryTag(idGenerator.nextId(), tagName, hisId),
      ];

      final tagNotifier = ref.read(tagProvider.notifier);
      await tagNotifier.removeList(removeList);
      await tagNotifier.addList(addList);

      if (willRemove.isNotEmpty || willAdd.isNotEmpty) {
        // 标签变化会影响按标签筛选的搜索结果，补发历史 update 增量。
        final history = await db.historyDao.getById(hisId);
        if (history != null) {
          histories.addDelta(
            HistoryDeltaEvent(
              history: history,
              operation: .update,
            ),
          );
        }
      }

      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(saving: false, originalSelected: Set.of(selected)),
        );
      }
      return true;
    } catch (err, stack) {
      logger.error(_tag, err, stack);
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(latest.copyWith(saving: false));
      }
      return false;
    }
  }
}
