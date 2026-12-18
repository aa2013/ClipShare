import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/history_notifier_fakes.dart';

/// 取一个主窗口语义的 BuildContext；测试未启用 windowing，isMainWindow 为 true。
Future<BuildContext> _mainWindowContext(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(
        builder: (ctx) {
          context = ctx;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return context;
}

void main() {
  final l10nEn = AppLocalizationsEn();

  setUp(() {
    l10n = l10nEn;
  });

  group('修改内容的适用范围', () {
    test('仅文本记录可修改', () {
      for (final type in HistoryContentType.values) {
        final history = testHistory(type: type);
        expect(history.canModifyContent, type == .text, reason: type.name);
      }
    });
  });

  group('菜单项', () {
    testWidgets('文本记录：点击回传对应动作，顺序与卡片右键菜单一致', (tester) async {
      final context = await _mainWindowContext(tester);
      final actions = <HistoryCardMenuAction>[];
      final entries = buildHistoryMenuEntries(context, testHistory(), actions.add);
      for (final entry in entries) {
        if (entry.onTap == null) {
          continue;
        }
        entry.onTap!();
      }
      final labels = entries.map((entry) => entry.label).toList();

      expect(actions, const <HistoryCardMenuAction>[
        .top,
        .segment,
        .copy,
        .resync,
        .tagManager,
        .modify,
        .delete,
      ]);
      expect(labels, [
        l10nEn.topUp,
        l10nEn.segmentWords,
        l10nEn.copyContent,
        l10nEn.customScripts,
        l10nEn.resyncRecord,
        l10nEn.tagsManagement,
        l10nEn.modifyContent,
        l10nEn.delete,
      ]);
    });

    testWidgets('置顶记录：置顶项文案为取消置顶', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(context, testHistory(top: true), (_) {});

      expect(entries.first.label, l10nEn.cancelTopUp);
    });

    testWidgets('未同步记录：同步项文案为同步记录', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(context, testHistory(sync: false), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, contains(l10nEn.syncRecord));
      expect(labels, isNot(contains(l10nEn.resyncRecord)));
    });

    testWidgets('短信记录：不出分词与修改内容', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(context, testHistory(type: .sms), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, isNot(contains(l10nEn.segmentWords)));
      expect(labels, isNot(contains(l10nEn.modifyContent)));
    });

    testWidgets('图片记录：出打开文件与所在文件夹，不出分词与修改内容', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(context, testHistory(type: .image), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, contains(l10nEn.openFile));
      expect(labels, contains(l10nEn.openFileFolder));
      expect(labels, isNot(contains(l10nEn.segmentWords)));
      expect(labels, isNot(contains(l10nEn.modifyContent)));
    });

    testWidgets('文件记录：出打开文件与所在文件夹，不出同步记录与修改内容', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(
        context,
        testHistory(type: .file, content: r'C:\tmp\a.txt'),
        (_) {},
      );
      final labels = entries.map((entry) => entry.label);

      expect(labels, contains(l10nEn.openFile));
      expect(labels, contains(l10nEn.openFileFolder));
      expect(labels, isNot(contains(l10nEn.resyncRecord)));
      expect(labels, isNot(contains(l10nEn.syncRecord)));
      expect(labels, isNot(contains(l10nEn.modifyContent)));
    });

    testWidgets('仅删除项为危险项', (tester) async {
      final context = await _mainWindowContext(tester);
      final entries = buildHistoryMenuEntries(context, testHistory(), (_) {});
      final dangerEntries = entries.where((entry) => entry.danger);

      expect(dangerEntries.map((entry) => entry.label), [l10nEn.delete]);
    });
  });

  group('定位菜单项', () {
    testWidgets('搜索态在最前面展示定位入口并回传定位动作', (tester) async {
      final context = await _mainWindowContext(tester);
      final actions = <HistoryCardMenuAction>[];
      final entries = buildHistoryMenuEntries(
        context,
        testHistory(),
        actions.add,
        options: const HistoryMenuOptions(showLocate: true),
      );

      entries.first.onTap!();
      expect(entries.first.label, l10nEn.historyLocateAction);
      expect(actions, [HistoryCardMenuAction.locate]);
      expect(
        entries.map((entry) => entry.label),
        isNot(contains(l10nEn.historyReturnToSearch)),
      );
    });

    testWidgets('定位态在最前面展示返回搜索结果且不展示定位入口', (tester) async {
      final context = await _mainWindowContext(tester);
      final actions = <HistoryCardMenuAction>[];
      final entries = buildHistoryMenuEntries(
        context,
        testHistory(),
        actions.add,
        options: const HistoryMenuOptions(showReturnToSearch: true),
      );

      entries.first.onTap!();
      expect(entries.first.label, l10nEn.historyReturnToSearch);
      expect(actions, [HistoryCardMenuAction.returnToSearch]);
      expect(
        entries.map((entry) => entry.label),
        isNot(contains(l10nEn.historyLocateAction)),
      );
    });
  });
}
