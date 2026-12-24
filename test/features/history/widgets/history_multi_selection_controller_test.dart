import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/features/history/widgets/history_multi_selection_controller.dart';
import 'package:flutter_test/flutter_test.dart';

History _history(int id, {String content = 'text', bool top = false, bool sync = false}) {
  return History(
    id: id,
    uid: 0,
    time: '2026-12-25 10:00:00',
    content: content,
    type: 'Text',
    devId: 'self',
    top: top,
    sync: sync,
    size: content.length,
  );
}

void main() {
  test('同步/置顶/修改生成新对象后选中态按 id 保留并更新为最新记录', () {
    final controller = HistoryMultiSelectionController()..enable();
    final original = _history(1, content: 'old');
    controller.toggleItem(original);

    final updated = original.copyWith(content: 'new', top: true, sync: true);
    controller.removeMissingItems([updated]);

    expect(controller.contains(original), isTrue);
    expect(controller.contains(updated), isTrue);
    expect(controller.selectedCount, 1);
    final selected = controller.selectedItems.single;
    expect(selected.content, 'new');
    expect(selected.top, isTrue);
    expect(selected.sync, isTrue);
    controller.dispose();
  });

  test('列表确实不存在该记录时移除选中项并通知', () async {
    final controller = HistoryMultiSelectionController()..enable();
    final h1 = _history(1);
    final h2 = _history(2);
    controller.toggleItem(h1);
    controller.toggleItem(h2);

    var notified = 0;
    controller.addListener(() => notified++);
    controller.removeMissingItems([h1]);
    expect(controller.selectedCount, 1);
    expect(controller.contains(h1), isTrue);
    expect(controller.contains(h2), isFalse);

    await Future<void>.delayed(Duration.zero);
    expect(notified, 1);
    controller.dispose();
  });

  test('区间补选按 id 判断并保持选中顺序', () {
    final controller = HistoryMultiSelectionController()..enable();
    final h1 = _history(1);
    final h2 = _history(2);
    final h3 = _history(3);
    final list = [h3, h2, h1];

    controller.toggleItem(h3);
    controller.selectRange(list, h1);

    expect(controller.selectedItems.map((e) => e.id), [3, 2, 1]);
    expect(controller.contains(h2.copyWith(content: 'changed')), isTrue);

    // 列表刷新后仍全部选中，并更新为最新对象
    final latest = [h3.copyWith(top: true), h2.copyWith(content: 'changed'), h1];
    controller.removeMissingItems(latest);
    expect(controller.selectedCount, 3);
    expect(controller.selectedItems.map((e) => e.id).toSet(), {1, 2, 3});
    expect(controller.selectedItems.firstWhere((e) => e.id == 2).content, 'changed');
    controller.dispose();
  });
}
