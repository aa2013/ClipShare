import 'package:clipshare/core/database/extensions/history_extension.dart';
import 'package:clipshare/features/history/enums/history_card_menu_action.dart';
import 'package:clipshare/features/history/widgets/history_menu.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/shared/enums/history_content_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/history_notifier_fakes.dart';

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
    test('文本记录：点击回传对应动作，顺序与卡片右键菜单一致', () {
      final actions = <HistoryCardMenuAction>[];
      final entries = buildHistoryMenuEntries(testHistory(), actions.add);
      for (final entry in entries) {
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
        l10nEn.resyncRecord,
        l10nEn.tagsManagement,
        l10nEn.modifyContent,
        l10nEn.delete,
      ]);
    });

    test('置顶记录：置顶项文案为取消置顶', () {
      final entries = buildHistoryMenuEntries(testHistory(top: true), (_) {});

      expect(entries.first.label, l10nEn.cancelTopUp);
    });

    test('未同步记录：同步项文案为同步记录', () {
      final entries = buildHistoryMenuEntries(testHistory(sync: false), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, contains(l10nEn.syncRecord));
      expect(labels, isNot(contains(l10nEn.resyncRecord)));
    });

    test('短信记录：不出分词与修改内容', () {
      final entries = buildHistoryMenuEntries(testHistory(type: .sms), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, isNot(contains(l10nEn.segmentWords)));
      expect(labels, isNot(contains(l10nEn.modifyContent)));
    });

    test('图片记录：出打开文件与所在文件夹，不出分词与修改内容', () {
      final entries = buildHistoryMenuEntries(testHistory(type: .image), (_) {});
      final labels = entries.map((entry) => entry.label);

      expect(labels, contains(l10nEn.openFile));
      expect(labels, contains(l10nEn.openFileFolder));
      expect(labels, isNot(contains(l10nEn.segmentWords)));
      expect(labels, isNot(contains(l10nEn.modifyContent)));
    });

    test('文件记录：出打开文件与所在文件夹，不出同步记录与修改内容', () {
      final entries = buildHistoryMenuEntries(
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

    test('仅删除项为危险项', () {
      final entries = buildHistoryMenuEntries(testHistory(), (_) {});
      final dangerEntries = entries.where((entry) => entry.danger);

      expect(dangerEntries.map((entry) => entry.label), [l10nEn.delete]);
    });
  });
}
