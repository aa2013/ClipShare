import 'dart:io';

import 'package:clipshare/features/update_log/enums/update_log_entry_kind.dart';
import 'package:clipshare/features/update_log/models/update_log_entry.dart';
import 'package:clipshare/features/update_log/models/update_log_release.dart';
import 'package:clipshare/features/update_log/pages/update_log_page.dart';
import 'package:clipshare/features/update_log/utils/update_log_parser.dart';
import 'package:clipshare/features/update_log/widgets/update_log_release_list.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => l10n = AppLocalizationsEn());

  test('解析版本分组、兼容提示与新增修复优化分类', () {
    const source = '# 🏷️v1.5.5\n'
        '> 注意，此版本不兼容旧版本\n'
        '+ ✨ 新增功能  \n'
        '+ 🛠️ 修复问题  \n'
        '+ ⚡ 优化体验  \n'
        '\n'
        '# 🏷️1.0.0-beta 7\n'
        '+ ✨ 初始版本\n';
    final releases = UpdateLogParser.parse(source);
    expect(releases.length, 2);
    expect(releases.first.version, 'v1.5.5');
    expect(releases.first.entries.map((e) => e.kind).toList(), <UpdateLogEntryKind>[
      .note,
      .added,
      .fixed,
      .improved,
    ]);
    expect(releases.first.entries.map((e) => e.text), ['注意，此版本不兼容旧版本', '新增功能', '修复问题', '优化体验']);
    expect(releases.last.version, '1.0.0-beta 7');
    expect(releases.last.entries.single.kind, UpdateLogEntryKind.added);
  });

  test('无法识别的分类归入其他', () {
    final releases = UpdateLogParser.parse('# 🏷️v1.0.0\n+ MacOS 初始版本\n');
    expect(releases.single.entries.single.kind, UpdateLogEntryKind.other);
    expect(releases.single.entries.single.text, 'MacOS 初始版本');
  });

  test('各平台中英资产版本与官网文档一致', () {
    const platforms = ['Windows', 'Android', 'Linux', 'MacOS', 'IOS'];
    for (final platform in platforms) {
      final zh = UpdateLogParser.parse(_readAsset('assets/releaseLogs/zh/$platform.md'));
      final en = UpdateLogParser.parse(_readAsset('assets/releaseLogs/en/$platform.md'));
      expect(en.length, zh.length, reason: '$platform 版本数不一致');
      expect(en.length, greaterThanOrEqualTo(25), reason: '$platform 版本数应与官网文档一致');
      for (var i = 0; i < zh.length; i++) {
        expect(en[i].version, zh[i].version, reason: '$platform 第 $i 个版本不一致');
        expect(zh[i].entries, isNotEmpty, reason: '$platform ${zh[i].version} 中文条目为空');
        expect(en[i].entries, isNotEmpty, reason: '$platform ${en[i].version} 英文条目为空');
      }
    }
  });

  test('按界面语言选择中英资产路径', () {
    const zh = Locale('zh', 'CN');
    const en = Locale('en', 'US');
    expect(UpdateLogPage.assetPath(zh), 'assets/releaseLogs/zh/${UpdateLogPage.platformName}.md');
    expect(UpdateLogPage.assetPath(en), 'assets/releaseLogs/en/${UpdateLogPage.platformName}.md');
  });

  testWidgets('版本卡片可折叠且版本提示按警示样式展示', (tester) async {
    const releases = [
      UpdateLogRelease(
        version: 'v1.5.5',
        entries: [
          UpdateLogEntry(kind: .note, text: '不兼容旧版本'),
          UpdateLogEntry(kind: .added, text: '新增功能'),
          UpdateLogEntry(kind: .fixed, text: '修复问题'),
        ],
      ),
    ];
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: UpdateLogReleaseList(releases: releases)),
    ));
    expect(find.text('v1.5.5'), findsOneWidget);
    expect(find.text('不兼容旧版本'), findsOneWidget);
    expect(find.text('新增功能'), findsOneWidget);
    expect(find.text('修复问题'), findsOneWidget);
    // 分类图标不参与语义树，避免读取更新日志时逐条重复播报。
    expect(find.bySemanticsLabel('Added'), findsNothing);

    await tester.tap(find.text('v1.5.5'));
    await tester.pump();
    expect(find.text('新增功能'), findsNothing);
    expect(find.text('v1.5.5'), findsOneWidget);
  });
}

/// 读取随包分发的更新日志资产，供测试校验中英一致性。
String _readAsset(String path) {
  // 资产在测试中以文件形式存在，直接读取源码树以避免依赖 rootBundle 初始化。
  return File(path).readAsStringSync().replaceAll('\r\n', '\n');
}
